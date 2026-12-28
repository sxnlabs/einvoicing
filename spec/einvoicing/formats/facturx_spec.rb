# frozen_string_literal: true

require "spec_helper"
require "hexapdf"
require "prawn"
require_relative "../../support/facturx_metadata"
require_relative "../../support/schema_validation"

RSpec.describe Einvoicing::Formats::FacturX do
  include FacturXMetadata
  include SchemaValidation

  # Generate a minimal valid PDF using HexaPDF directly.
  let(:minimal_pdf) do
    io = StringIO.new("".b)
    doc = HexaPDF::Document.new
    doc.pages.add
    doc.write(io)
    io.string
  end

  let(:xml_string) { "<Invoice><ID>TEST-001</ID></Invoice>" }

  describe ".embed" do
    it "raises ArgumentError when given non-PDF data (magic byte guard)" do
      expect {
        described_class.embed("not a pdf at all", xml_string)
      }.to raise_error(ArgumentError, /missing %PDF- magic bytes/)
    end

    it "returns a binary string starting with %PDF" do
      result = described_class.embed(minimal_pdf, xml_string)
      expect(result).to be_a(String)
      expect(result.b[0, 5]).to eq("%PDF-")
    end

    it "contains the string 'factur-x.xml' (filename embedded)" do
      result = described_class.embed(minimal_pdf, xml_string)
      expect(result).to include("factur-x.xml")
    end

    it "contains the XML content in the embedded file" do
      result = described_class.embed(minimal_pdf, xml_string)
      doc = HexaPDF::Document.new(io: StringIO.new(result))
      names_arr = doc.catalog[:Names][:EmbeddedFiles][:Names]
      # HexaPDF Names array layout: [name, filespec, name, filespec, ...]
      idx = nil
      names_arr.each_with_index { |v, i| idx = i if v == "factur-x.xml" }
      expect(idx).not_to be_nil
      filespec = names_arr[idx + 1]
      ef_stream = filespec[:EF][:F]
      content = ef_stream.stream
      expect(content.force_encoding("UTF-8")).to include("<Invoice>")
    end

    it "replaces the invoice of a PDF that already is a Factur-X" do
      first  = described_class.embed(minimal_pdf, "<old/>")
      result = described_class.embed(first, "<new/>")
      doc    = HexaPDF::Document.new(io: StringIO.new(result))

      expect(doc.catalog.names[:EmbeddedFiles].each_entry.count).to eq(1)
      expect(doc.catalog[:AF].map { |filespec| filespec[:EF][:F].stream }).to eq([ "<new/>" ])
      expect(doc.each.count { |object| object.type == :EmbeddedFile }).to eq(1)
    end

    describe "with attachments in the source PDF" do
      def filespec(doc, name, content = name, **entries)
        stream = doc.add({ Type: :EmbeddedFile }, stream: content)
        doc.add({ Type: :Filespec, F: name, UF: name, EF: { F: stream }, **entries })
      end

      # Yields the document to build the EmbeddedFiles root node: published
      # versions of this gem and other producers write trees HexaPDF would not.
      def pdf_with_tree
        doc = HexaPDF::Document.new
        doc.pages.add
        doc.catalog[:Names] = doc.add({ EmbeddedFiles: doc.add(yield(doc)) })
        doc.write_to_string
      end

      def pdf_with_attachments(*names)
        pdf_with_tree { |doc| { Names: names.flat_map { |name| [ name, filespec(doc, name) ] } } }
      end

      def entries(pdf)
        tree = HexaPDF::Document.new(io: StringIO.new(pdf)).catalog.names[:EmbeddedFiles]
        tree.each_entry.map { |name, spec| [ name, spec[:EF][:F].stream ] }
      end

      it "sorts the attachments, which readers look up by binary search" do
        result = described_class.embed(pdf_with_attachments("zone.txt", "annexe.txt"), "<new/>")

        expect(entries(result))
          .to eq([ [ "annexe.txt", "annexe.txt" ], [ "factur-x.xml", "<new/>" ], [ "zone.txt", "zone.txt" ] ])
      end

      it "replaces every earlier invoice of an unsorted tree" do
        pdf = pdf_with_attachments("zone.txt", "zz.txt", "factur-x.xml", "factur-x.xml")

        expect(entries(described_class.embed(pdf, "<new/>")))
          .to eq([ [ "factur-x.xml", "<new/>" ], [ "zone.txt", "zone.txt" ], [ "zz.txt", "zz.txt" ] ])
      end

      it "replaces an earlier invoice registered under another key" do
        pdf = pdf_with_tree { |doc| { Names: [ "invoice", filespec(doc, "factur-x.xml") ] } }

        expect(entries(described_class.embed(pdf, "<new/>"))).to eq([ [ "factur-x.xml", "<new/>" ] ])
      end

      it "keeps every attachment of a large unsorted tree" do
        names = Array.new(200) { |i| format("f%03d", i) }
        result = described_class.embed(pdf_with_attachments(*names.reverse), "<new/>")

        expect(entries(result).map(&:first)).to eq((names + [ "factur-x.xml" ]).sort)
      end

      it "keeps both attachments that share a name" do
        pdf = pdf_with_tree do |doc|
          { Names: [ "a.txt", filespec(doc, "a.txt", "one"), "a.txt", filespec(doc, "a.txt", "two") ] }
        end

        expect(entries(described_class.embed(pdf, "<new/>")))
          .to eq([ [ "a.txt", "one" ], [ "a.txt", "two" ], [ "factur-x.xml", "<new/>" ] ])
      end

      it "keeps UTF-16 names, sorted on their bytes" do
        utf16 = "\uFEFFé".encode("UTF-16BE").b
        pdf = pdf_with_tree { |doc| { Names: [ utf16, filespec(doc, "é"), "zone.txt", filespec(doc, "zone.txt") ] } }

        expect(entries(described_class.embed(pdf, "<new/>")).map { |name, _| name.b })
          .to eq([ "factur-x.xml", "zone.txt", utf16 ])
      end

      it "keeps the attachments of nested nodes, and of a node with both names and kids" do
        pdf = pdf_with_tree do |doc|
          leaf   = doc.add({ Names: [ "m", filespec(doc, "m"), "old", filespec(doc, "factur-x.xml") ] })
          middle = doc.add({ Kids: [ leaf ], Limits: [ "m", "old" ] })
          { Kids: [ middle ], Names: [ "z", filespec(doc, "z") ] }
        end

        expect(entries(described_class.embed(pdf, "<new/>")).map(&:first)).to eq([ "factur-x.xml", "m", "z" ])
      end

      it "replaces the earlier invoices in /AF and keeps the other associated files" do
        pdf = pdf_with_tree do |doc|
          annexe = filespec(doc, "annexe.txt", AFRelationship: :Supplement)
          doc.catalog[:AF] = [ filespec(doc, "factur-x.xml"), annexe, filespec(doc, "factur-x.xml") ]
          { Names: [ "annexe.txt", annexe ] }
        end
        result = HexaPDF::Document.new(io: StringIO.new(described_class.embed(pdf, "<new/>")))

        expect(result.catalog[:AF].map { |spec| [ spec[:AFRelationship], spec[:EF][:F].stream ] })
          .to eq([ [ :Data, "<new/>" ], [ :Supplement, "annexe.txt" ] ])
      end
    end

    it "embeds an XSD-valid CII invoice carrying a rounding amount (BT-114)" do
      invoice = Fixtures.invoice.with(
        lines:           [ Einvoicing::LineItem.new(description: "Texto", quantity: 1,
                                                    unit_price: BigDecimal("0.02"), vat_rate: BigDecimal("0.20")) ],
        prepaid_amount:  BigDecimal("0.03"),
        rounding_amount: BigDecimal("0.01")
      )
      result = described_class.embed(minimal_pdf, Einvoicing::Formats::CII.generate(invoice))

      doc = HexaPDF::Document.new(io: StringIO.new(result))
      names = doc.catalog[:Names][:EmbeddedFiles][:Names]
      embedded = names[names.index("factur-x.xml") + 1][:EF][:F].stream.force_encoding("UTF-8")
      expect(embedded).to include("<ram:RoundingAmount>0.01</ram:RoundingAmount>")
      errors = validate_against_xsd(embedded, "EN16931")
      expect(errors).to be_empty, "XSD errors: #{errors.map(&:message).join(', ')}"
    end

    it "sets PDF/A-3 metadata (XMP contains pdfaid:part = 3)" do
      result = described_class.embed(minimal_pdf, xml_string)
      # XMP metadata is stored uncompressed per PDF/A-3 spec
      expect(result).to include("pdfaid:part")
      expect(result).to include("<pdfaid:part>3</pdfaid:part>")
    end
  end

  # Read back from the written file: HexaPDF rewrites metadata while writing, so
  # what update_xmp set on the document proves nothing about the output.
  describe "metadata of the written PDF" do
    let(:created_at) { Time.utc(2026, 1, 15, 9, 30, 0) }

    def hexapdf_pdf(version: nil)
      doc = HexaPDF::Document.new
      doc.pages.add
      doc.version = version if version
      yield doc if block_given?
      doc.write_to_string
    end

    def with_document_properties(doc)
      doc.metadata.title("Facture <2026-001>")
      doc.metadata.author([ "Acme SAS", "Client SA" ])
      doc.metadata.subject("Travaux")
      doc.metadata.keywords("facture, travaux")
      doc.metadata.creator("Acme ERP")
      doc.metadata.creation_date(created_at)
    end

    def info_of(pdf)
      HexaPDF::Document.new(io: StringIO.new(pdf)).trailer.info
    end

    def expect_document_properties(pdf)
      info = info_of(pdf)
      expect(info[:Title]).to eq("Facture <2026-001>")
      expect(info[:Author]).to eq("Acme SAS, Client SA")
      expect(info[:Subject]).to eq("Travaux")
      expect(info[:Keywords]).to eq("facture, travaux")
      expect(info[:Creator]).to eq("Acme ERP")
      expect(info[:CreationDate]).to eq(created_at)
      expect(info[:ModDate]).to be_within(60).of(Time.now)
    end

    it "identifies a PDF made by HexaPDF as PDF/A-3b and Factur-X" do
      expect_facturx_identification(described_class.embed(hexapdf_pdf, xml_string))
    end

    it "identifies a PDF made by Prawn as PDF/A-3b and Factur-X" do
      pdf = Prawn::Document.new(info: { Title: "Facture", CreationDate: created_at }) { text "Facture" }.render
      result = described_class.embed(pdf, xml_string)

      expect_facturx_identification(result)
      expect(info_of(result)[:Title]).to eq("Facture")
      expect(info_of(result)[:CreationDate]).to eq(created_at)
    end

    it "writes the requested profile as the conformance level" do
      expect_facturx_identification(described_class.embed(hexapdf_pdf, xml_string, profile: "BASIC"), level: "BASIC")
    end

    it "accepts the profile as a symbol" do
      expect_facturx_identification(described_class.embed(hexapdf_pdf, xml_string, profile: :BASIC), level: "BASIC")
    end

    it "identifies a PDF whose catalog declares version 2.0" do
      pdf = hexapdf_pdf { |doc| doc.catalog[:Version] = :"2.0" }

      expect_facturx_identification(described_class.embed(pdf, xml_string))
    end

    it "keeps the title, author and dates of a PDF 1.x" do
      result = described_class.embed(hexapdf_pdf { |doc| with_document_properties(doc) }, xml_string)

      expect_facturx_identification(result)
      expect_document_properties(result)
    end

    # From HexaPDF 1.13 a PDF 2.0 has no information dictionary: its title and
    # dates live only in the XMP packet that update_xmp replaces.
    it "keeps the title, author and dates of a PDF 2.0 that has them only in its XMP" do
      pdf = hexapdf_pdf(version: "2.0") do |doc|
        with_document_properties(doc)
        doc.metadata.write_info_dict(false)
      end
      expect(info_of(pdf)[:Title]).to be_nil

      result = described_class.embed(pdf, xml_string)

      expect_facturx_identification(result)
      expect_document_properties(result)
    end

    it "prefers the information dictionary to the XMP it replaces" do
      pdf = hexapdf_pdf do |doc|
        doc.trailer.info[:Title] = "From info"
        doc.catalog[:Metadata] = doc.add({ Type: :Metadata, Subtype: :XML }, stream: <<~XMP)
          <x:xmpmeta xmlns:x="adobe:ns:meta/"><rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">
          <rdf:Description rdf:about="" xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:xmp="http://ns.adobe.com/xap/1.0/">
          <dc:title><rdf:Alt><rdf:li xml:lang="x-default">From XMP</rdf:li></rdf:Alt></dc:title>
          <xmp:CreateDate>not a date</xmp:CreateDate>
          </rdf:Description></rdf:RDF></x:xmpmeta>
        XMP
      end
      result = described_class.embed(pdf, xml_string)

      expect_facturx_identification(result)
      expect(info_of(result)[:Title]).to eq("From info")
      expect(info_of(result)[:CreationDate]).to be_nil
    end

    # HexaPDF does not escape "&" in the XMP it writes.
    it "keeps the title, author and date of an XMP with a bare ampersand" do
      pdf = hexapdf_pdf(version: "2.0") do |doc|
        doc.metadata.title("Dupont & Fils <2026>")
        doc.metadata.author("Martin & Cie")
        doc.metadata.creation_date(created_at)
        doc.metadata.write_info_dict(false)
      end
      info = info_of(described_class.embed(pdf, xml_string))

      expect(info[:Title]).to eq("Dupont & Fils <2026>")
      expect(info[:Author]).to eq("Martin & Cie")
      expect(info[:CreationDate]).to eq(created_at)
    end

    def pdf_with_xmp(properties, prolog: "")
      hexapdf_pdf do |doc|
        doc.catalog[:Metadata] = doc.add({ Type: :Metadata, Subtype: :XML }, stream: <<~XMP)
          #{prolog}<x:xmpmeta xmlns:x="adobe:ns:meta/"><rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">
          <rdf:Description rdf:about="" xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:xmp="http://ns.adobe.com/xap/1.0/">
          #{properties}
          </rdf:Description></rdf:RDF></x:xmpmeta>
        XMP
      end
    end

    it "still embeds, and keeps the title, when the XMP creation date is oversized" do
      pdf = pdf_with_xmp("<dc:title>Facture</dc:title><xmp:CreateDate>#{"2" * 200}</xmp:CreateDate>")
      result = described_class.embed(pdf, xml_string)

      expect_facturx_identification(result)
      expect(info_of(result)[:Title]).to eq("Facture")
      expect(info_of(result)[:CreationDate]).to be_nil
    end

    it "still embeds when the XMP it replaces declares nested entities" do
      entities = ("b".."h").map { |name| %(<!ENTITY #{name} "#{"&#{(name.ord - 1).chr};" * 10}">) }.join
      pdf = pdf_with_xmp("<dc:title>&h;</dc:title>", prolog: %(<!DOCTYPE x [<!ENTITY a "aaaaaaaaaa">#{entities}]>))

      expect_facturx_identification(described_class.embed(pdf, xml_string))
    end

    it "still embeds when the XMP it replaces is nested too deep" do
      pdf = pdf_with_xmp("#{"<a>" * 20_000}#{"</a>" * 20_000}")

      expect_facturx_identification(described_class.embed(pdf, xml_string))
    end

    it "does not turn an empty XMP title into a blank one" do
      pdf = pdf_with_xmp("<dc:title>\n <rdf:Alt>\n </rdf:Alt>\n</dc:title>")

      expect(info_of(described_class.embed(pdf, xml_string))[:Title]).to be_nil
    end

    it "still embeds when the XMP stream it replaces cannot be decoded" do
      pdf = pdf_with_xmp("").sub("/Subtype/XML", "/Subtype/XML/Filter/FooDecode")

      expect_facturx_identification(described_class.embed(pdf, xml_string))
    end

    # The information dictionary stores a full timestamp: a partial date would
    # have to be completed with values the source never stated.
    [ "2026", "2026-01", "2026-01-15", "2026-01-15T10:30", "20:26", "2026-13-45T00:00:00Z" ].each do |date|
      it "ignores the incomplete or invalid XMP creation date #{date}" do
        result = described_class.embed(pdf_with_xmp("<xmp:CreateDate>#{date}</xmp:CreateDate>"), xml_string)

        expect(info_of(result)[:CreationDate]).to be_nil
      end
    end

    [ "2026-01-15T10:30+01:00", "2026-01-15T09:30:00Z", "2026-01-15T10:30:00.000+01:00" ].each do |date|
      it "keeps the complete XMP creation date #{date}" do
        result = described_class.embed(pdf_with_xmp("<xmp:CreateDate>#{date}</xmp:CreateDate>"), xml_string)

        expect(info_of(result)[:CreationDate]).to eq(created_at)
      end
    end

    # Using doc.metadata before the version listener is registered puts HexaPDF's
    # own listener first, and it erases the identification without an error.
    it "raises rather than return a PDF that lost its identification" do
      allow(HexaPDF::Document).to receive(:new).and_wrap_original do |original, **options|
        original.call(**options).tap(&:metadata)
      end

      expect { described_class.embed(minimal_pdf, xml_string) }
        .to raise_error(Einvoicing::Errors::FacturXIdentificationMissing, /PDF\/A-3b and Factur-X/)
    end

    it "checks the identification of an encrypted PDF" do
      pdf = hexapdf_pdf { |doc| doc.encrypt(owner_password: "owner", user_password: "") }

      expect_facturx_identification(described_class.embed(pdf, xml_string))
    end

    it "still embeds when the XMP it replaces is not well-formed" do
      pdf = hexapdf_pdf do |doc|
        doc.catalog[:Metadata] = doc.add({ Type: :Metadata, Subtype: :XML }, stream: "<x>Dupont & Fils</y>")
      end

      expect_facturx_identification(described_class.embed(pdf, xml_string))
    end
  end
end
