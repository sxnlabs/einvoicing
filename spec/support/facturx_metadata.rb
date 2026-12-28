# frozen_string_literal: true

require "hexapdf"
require "rexml/document"

# Reads a written PDF back and checks what a recipient relies on to recognise it
# as a Factur-X invoice: the PDF/A-3b and Factur-X identification of its XMP.
module FacturXMetadata
  XMP_NAMESPACES = {
    "pdfaid"       => "http://www.aiim.org/pdfa/ns/id/",
    "fx"           => "urn:factur-x:pdfa:CrossIndustryDocument:invoice:1p0#",
    "pdfaSchema"   => "http://www.aiim.org/pdfa/ns/schema#",
    "pdfaProperty" => "http://www.aiim.org/pdfa/ns/property#"
  }.freeze

  def expect_facturx_identification(pdf, level: "EN 16931")
    doc = HexaPDF::Document.new(io: StringIO.new(pdf))
    xmp = REXML::Document.new(doc.catalog[:Metadata].stream.dup.force_encoding("UTF-8"))

    aggregate_failures do
      expect(xmp_texts(xmp, "pdfaid:part")).to eq([ "3" ])
      expect(xmp_texts(xmp, "pdfaid:conformance")).to eq([ "B" ])
      expect(xmp_texts(xmp, "fx:DocumentType")).to eq([ "INVOICE" ])
      expect(xmp_texts(xmp, "fx:DocumentFileName")).to eq([ "factur-x.xml" ])
      expect(xmp_texts(xmp, "fx:Version")).to eq([ "1.0" ])
      expect(xmp_texts(xmp, "fx:ConformanceLevel")).to eq([ level ])
      expect(xmp_texts(xmp, "pdfaSchema:namespaceURI")).to eq([ XMP_NAMESPACES["fx"] ])
      expect(xmp_texts(xmp, "pdfaProperty:name"))
        .to contain_exactly("DocumentFileName", "DocumentType", "Version", "ConformanceLevel")
      # PDF/A-3 is built on PDF 1.7; doc.version covers the header and the catalog.
      expect(doc.version).to eq("1.7")
    end
  end

  private

  def xmp_texts(xmp, name)
    REXML::XPath.match(xmp, "//#{name}", XMP_NAMESPACES).map(&:text)
  end
end
