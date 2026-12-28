# frozen_string_literal: true

module Einvoicing
  module Formats
    # Embeds a CII XML document into an existing PDF to produce a Factur-X
    # PDF/A-3 file. Requires the `hexapdf` gem.
    #
    # The embedded file is named "factur-x.xml" and tagged as the primary
    # associated file (AFRelationship: Data).  XMP metadata is updated to
    # declare PDF/A-3b conformance and the Factur-X extension schema.
    #
    # @example
    #   pdf_bytes = File.binread("invoice.pdf")
    #   xml       = Einvoicing::Formats::CII.generate(invoice)
    #   result    = Einvoicing::Formats::FacturX.embed(pdf_bytes, xml)
    #   File.binwrite("invoice_facturx.pdf", result)
    module FacturX
      FILENAME         = "factur-x.xml"
      CONFORMANCE      = "EN 16931"
      PROFILE_URN      = "urn:factur-x.eu:1p0:en16931"
      FX_NAMESPACE     = "urn:factur-x:pdfa:CrossIndustryDocument:invoice:1p0#"
      FX_PREFIX        = "fx"
      MIME_TYPE        = "text/xml"
      DATA_DIR         = File.expand_path("../data", __dir__)
      PDF_VERSION      = "1.7"

      # XMP properties that have an entry in the PDF information dictionary.
      INFO_PROPERTIES = {
        Title:        "dc:title",
        Author:       "dc:creator",
        Subject:      "dc:description",
        Keywords:     "pdf:Keywords",
        Creator:      "xmp:CreatorTool",
        CreationDate: "xmp:CreateDate"
      }.freeze

      XMP_NAMESPACES = {
        "rdf"     => "http://www.w3.org/1999/02/22-rdf-syntax-ns#",
        "dc"      => "http://purl.org/dc/elements/1.1/",
        "pdf"     => "http://ns.adobe.com/pdf/1.3/",
        "xmp"     => "http://ns.adobe.com/xap/1.0/",
        "pdfaid"  => "http://www.aiim.org/pdfa/ns/id/",
        FX_PREFIX => FX_NAMESPACE
      }.freeze

      # XMP also allows a date without a day, a time or an offset. The
      # information dictionary would complete it with values nobody stated.
      COMPLETE_XMP_DATE = /\A\d{4}-\d\d-\d\dT\d\d:\d\d(:\d\d(\.\d{1,9})?)?(Z|[+-]\d\d:\d\d)\z/

      # An ampersand that does not start an entity or character reference.
      BARE_AMPERSAND = /&(?!(?:#\d+|#x\h+|[A-Za-z_][\w.-]*);)/

      # Embed CII XML into a PDF binary and return the Factur-X PDF binary.
      #
      # @param pdf_data [String] binary PDF content
      # @param xml_string [String] CII XML string (UTF-8)
      # @param profile [String] Factur-X profile label (default: "EN 16931")
      # @return [String] binary Factur-X PDF/A-3 content
      # @raise [Errors::FacturXIdentificationMissing] when the written PDF does
      #   not declare PDF/A-3b and the Factur-X profile
      def self.embed(pdf_data, xml_string, profile: CONFORMANCE)
        unless pdf_data.to_s.b.start_with?("%PDF-")
          raise ArgumentError, Einvoicing::I18n.t("formats.invalid_pdf")
        end

        require "hexapdf"

        profile = profile.to_s

        io  = StringIO.new(pdf_data.dup.force_encoding("BINARY"))
        doc = HexaPDF::Document.new(io: io)

        xml_bytes = xml_string.encode("UTF-8").b

        # 1. Embed the XML as an embedded file stream.
        ef_stream = doc.add({
          Type:    :EmbeddedFile,
          Subtype: "text/xml",
          Params:  { Size: xml_bytes.bytesize, CheckSum: md5(xml_bytes) }
        })
        ef_stream.set_filter(:FlateDecode)
        ef_stream.stream = xml_bytes

        filespec = doc.add({
          Type: :Filespec,
          F:    FILENAME,
          UF:   FILENAME,
          AFRelationship: :Data,
          Desc: "Factur-X invoice",
          EF:   { F: ef_stream, UF: ef_stream }
        })

        # 2. Register in the EmbeddedFiles name tree.
        register_attachment(doc, filespec)

        # 3. Set AF array on the catalog.
        associated = doc.catalog[:AF]
        associated = associated.is_a?(HexaPDF::PDFArray) ? associated.to_a : []
        doc.catalog[:AF] = [ filespec, *associated.reject { |other| invoice_file?(doc, other) } ]

        # 4. Add OutputIntent (required for PDF/A-3 conformance).
        add_output_intent(doc)

        # 5. Update XMP metadata.
        copy_xmp_to_info(doc)
        update_xmp(doc, profile)

        # 6. Write back to binary string.
        force_pdf_version(doc)
        out = StringIO.new("".b)
        doc.write(out)
        verify_identification!(out.string, profile)
        out.string
      end

      # Rebuilds the EmbeddedFiles name tree instead of inserting into it. The
      # source tree may be unsorted or already hold several invoices, as earlier
      # versions of this gem wrote it, and HexaPDF's binary search then misses
      # the entry to replace.
      #
      # Every other attachment is kept under its own key. Two attachments that
      # share a key both stay, in their original order.
      private_class_method def self.register_attachment(doc, filespec)
        names = doc.catalog.names
        kept  = tree_entries(doc, names[:EmbeddedFiles]).reject do |key, other|
          key == FILENAME || invoice_file?(doc, other)
        end
        # Names sort on their bytes; the index keeps equal keys in order.
        sorted = [ *kept, [ FILENAME, filespec ] ].each_with_index.sort_by { |(key, _), index| [ key.b, index ] }

        names[:EmbeddedFiles] = doc.add({ Names: sorted.flat_map(&:first) }, type: HexaPDF::NameTreeNode)
      end

      # HexaPDF's each_entry skips the kids of a node that also has names. Kids
      # carry no type: only a node wrapped as one resolves the references it holds.
      private_class_method def self.tree_entries(doc, node)
        return [] unless node

        node    = doc.wrap(node, type: HexaPDF::NameTreeNode)
        entries = node[:Names].to_a.each_slice(2).select { |_, value| value }
        entries + node[:Kids].to_a.flat_map { |kid| tree_entries(doc, kid) }
      end

      private_class_method def self.invoice_file?(doc, filespec)
        filespec.is_a?(HexaPDF::Dictionary) && doc.wrap(filespec, type: :Filespec).path == FILENAME
      end

      # PDF/A-3 is built on PDF 1.7, but validation during HexaPDF's write raises
      # the version to 2.0, because /AF and /AFRelationship are PDF 2.0 keys. And
      # from 1.13 on, HexaPDF regenerates the XMP of any PDF 2.0, which would
      # erase the PDF/A and Factur-X identification written by update_xmp.
      #
      # :before_write runs after validation and is documented for this purpose.
      # Listeners run in registration order and HexaPDF adds its own when
      # doc.metadata is first used: do not call doc.metadata before this.
      private_class_method def self.force_pdf_version(doc)
        doc.register_listener(:before_write) do
          doc.catalog.delete(:Version)
          doc.version = PDF_VERSION
        end
      end

      # Reads the written PDF back. HexaPDF writes metadata of its own, so only
      # the output proves that the identification survived; without it the file
      # still opens and still carries the XML, and nobody notices.
      private_class_method def self.verify_identification!(pdf, profile)
        doc = HexaPDF::Document.new(io: StringIO.new(pdf))
        xmp = parse_xmp(doc.catalog[:Metadata])
        found = [ "pdfaid:part", "#{FX_PREFIX}:ConformanceLevel" ].map { |name| xmp_value(xmp, name) }
        return if found == [ "3", profile ]

        raise Errors::FacturXIdentificationMissing, Einvoicing::I18n.t("formats.facturx_identification_missing")
      end

      # A PDF 2.0 may state its title, author and dates only in the XMP packet
      # that update_xmp replaces. Keep them in the information dictionary, whose
      # own entries win.
      private_class_method def self.copy_xmp_to_info(doc)
        info = doc.trailer.info
        return unless info.is_a?(HexaPDF::Dictionary)

        source_properties(doc.catalog[:Metadata]).each { |key, value| info[key] ||= value }
      end

      # The source XMP is arbitrary input that is about to be replaced: whatever
      # is wrong with it (undecodable stream, malformed XML, entity expansion,
      # endless nesting) must not prevent the invoice from being produced.
      private_class_method def self.source_properties(metadata)
        return {} unless metadata

        xmp = parse_xmp(metadata)
        INFO_PROPERTIES.transform_values { |name| xmp_value(xmp, name) }.reject { |_, value| value.to_s.strip.empty? }
      rescue StandardError, SystemStackError
        {}
      end

      private_class_method def self.parse_xmp(metadata)
        require "rexml/document"
        data = metadata.stream.dup.force_encoding("UTF-8")
        REXML::Document.new(data)
      rescue REXML::ParseException
        # HexaPDF writes "Dupont & Fils" without escaping the ampersand.
        REXML::Document.new(data.gsub(BARE_AMPERSAND, "&amp;"))
      end

      private_class_method def self.xmp_value(xmp, name)
        element = REXML::XPath.first(xmp, "//#{name}", XMP_NAMESPACES) or return
        items   = REXML::XPath.match(element, ".//rdf:li", XMP_NAMESPACES).filter_map(&:text)

        case name
        when "xmp:CreateDate" then xmp_time(element.text.to_s.strip)
        when "dc:creator"     then items.join(", ") if items.any?
        else items.first || element.text
        end
      end

      private_class_method def self.xmp_time(text)
        DateTime.iso8601(text).to_time if text.match?(COMPLETE_XMP_DATE)
      rescue ArgumentError # Out of range; Date::Error is one.
        nil
      end

      private_class_method def self.update_xmp(doc, profile)
        # A new stream rather than the source's: that one would bring its filters.
        doc.catalog[:Metadata] = doc.add({ Type: :Metadata, Subtype: :XML }, stream: build_xmp(profile))
      end

      # rubocop:disable Metrics/MethodLength
      private_class_method def self.build_xmp(profile)
        <<~XMP
          <?xpacket begin="\xEF\xBB\xBF" id="W5M0MpCehiHzreSzNTczkc9d"?>
          <x:xmpmeta xmlns:x="adobe:ns:meta/">
            <rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">
              <rdf:Description rdf:about=""
                xmlns:pdfaid="http://www.aiim.org/pdfa/ns/id/"
                xmlns:#{FX_PREFIX}="#{FX_NAMESPACE}">
                <pdfaid:part>3</pdfaid:part>
                <pdfaid:conformance>B</pdfaid:conformance>
                <#{FX_PREFIX}:DocumentType>INVOICE</#{FX_PREFIX}:DocumentType>
                <#{FX_PREFIX}:DocumentFileName>#{FILENAME}</#{FX_PREFIX}:DocumentFileName>
                <#{FX_PREFIX}:Version>1.0</#{FX_PREFIX}:Version>
                <#{FX_PREFIX}:ConformanceLevel>#{profile}</#{FX_PREFIX}:ConformanceLevel>
              </rdf:Description>
              <rdf:Description rdf:about=""
                xmlns:pdfaExtension="http://www.aiim.org/pdfa/ns/extension/"
                xmlns:pdfaSchema="http://www.aiim.org/pdfa/ns/schema#"
                xmlns:pdfaProperty="http://www.aiim.org/pdfa/ns/property#">
                <pdfaExtension:schemas>
                  <rdf:Bag>
                    <rdf:li rdf:parseType="Resource">
                      <pdfaSchema:schema>Factur-X PDFA Extension Schema</pdfaSchema:schema>
                      <pdfaSchema:namespaceURI>#{FX_NAMESPACE}</pdfaSchema:namespaceURI>
                      <pdfaSchema:prefix>#{FX_PREFIX}</pdfaSchema:prefix>
                      <pdfaSchema:property>
                        <rdf:Seq>
                          <rdf:li rdf:parseType="Resource">
                            <pdfaProperty:name>DocumentFileName</pdfaProperty:name>
                            <pdfaProperty:valueType>Text</pdfaProperty:valueType>
                            <pdfaProperty:category>external</pdfaProperty:category>
                            <pdfaProperty:description>The name of the embedded XML invoice file</pdfaProperty:description>
                          </rdf:li>
                          <rdf:li rdf:parseType="Resource">
                            <pdfaProperty:name>DocumentType</pdfaProperty:name>
                            <pdfaProperty:valueType>Text</pdfaProperty:valueType>
                            <pdfaProperty:category>external</pdfaProperty:category>
                            <pdfaProperty:description>The type of the hybrid document (INVOICE)</pdfaProperty:description>
                          </rdf:li>
                          <rdf:li rdf:parseType="Resource">
                            <pdfaProperty:name>Version</pdfaProperty:name>
                            <pdfaProperty:valueType>Text</pdfaProperty:valueType>
                            <pdfaProperty:category>external</pdfaProperty:category>
                            <pdfaProperty:description>The version of the Factur-X specification</pdfaProperty:description>
                          </rdf:li>
                          <rdf:li rdf:parseType="Resource">
                            <pdfaProperty:name>ConformanceLevel</pdfaProperty:name>
                            <pdfaProperty:valueType>Text</pdfaProperty:valueType>
                            <pdfaProperty:category>external</pdfaProperty:category>
                            <pdfaProperty:description>The conformance level of the embedded XML invoice</pdfaProperty:description>
                          </rdf:li>
                        </rdf:Seq>
                      </pdfaSchema:property>
                    </rdf:li>
                  </rdf:Bag>
                </pdfaExtension:schemas>
              </rdf:Description>
            </rdf:RDF>
          </x:xmpmeta>
          <?xpacket end="w"?>
        XMP
      end
      # rubocop:enable Metrics/MethodLength

      private_class_method def self.add_output_intent(doc)
        icc_path = File.join(DATA_DIR, "srgb.icc")
        icc_data = File.binread(icc_path)

        icc_stream = doc.add(
          { Type: :ICCBased, N: 3, Alternate: :DeviceRGB },
          stream: icc_data
        )
        icc_stream.set_filter(:FlateDecode)

        output_intent = doc.add({
          Type:                      :OutputIntent,
          S:                         :GTS_PDFA1,
          OutputConditionIdentifier: "sRGB IEC61966-2.1",
          Info:                      "sRGB IEC61966-2.1",
          DestOutputProfile:         icc_stream
        })

        doc.catalog[:OutputIntents] = [ output_intent ]
      end

      private_class_method def self.md5(bytes)
        require "digest"
        Digest::MD5.digest(bytes)
      end
    end
  end
end
