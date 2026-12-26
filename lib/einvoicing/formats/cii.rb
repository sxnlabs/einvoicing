# frozen_string_literal: true

module Einvoicing
  module Formats
    # Generates CII D16B (Cross Industry Invoice) XML compliant with EN 16931
    # and the Factur-X EN16931 profile.
    #
    # @example
    #   xml = Einvoicing::Formats::CII.generate(invoice)
    #   File.write("invoice.xml", xml)
    module CII
      GUIDELINE_ID = "urn:cen.eu:en16931:2017"

      RSM_NS = "urn:un:unece:uncefact:data:standard:CrossIndustryInvoice:100"
      RAM_NS = "urn:un:unece:uncefact:data:standard:ReusableAggregateBusinessInformationEntity:100"
      UDT_NS = "urn:un:unece:uncefact:data:standard:UnqualifiedDataType:100"
      QDT_NS = "urn:un:unece:uncefact:data:standard:QualifiedDataType:100"

      def self.generate(invoice, profile: :en16931)
        b = XMLBuilder.new
        b.tag(
          "rsm:CrossIndustryInvoice",
          "xmlns:rsm" => RSM_NS,
          "xmlns:ram" => RAM_NS,
          "xmlns:udt" => UDT_NS,
          "xmlns:qdt" => QDT_NS,
          "xmlns:xsi" => "http://www.w3.org/2001/XMLSchema-instance"
        ) do
          exchanged_document_context(b)
          exchanged_document(b, invoice)
          supply_chain_trade_transaction(b, invoice, profile)
        end
        b.to_xml
      end

      # -- Private helpers ---------------------------------------------------

      def self.exchanged_document_context(b)
        b.tag("rsm:ExchangedDocumentContext") do
          b.tag("ram:GuidelineSpecifiedDocumentContextParameter") do
            b.text("ram:ID", GUIDELINE_ID)
          end
        end
      end
      private_class_method :exchanged_document_context

      def self.exchanged_document(b, invoice)
        b.tag("rsm:ExchangedDocument") do
          b.text("ram:ID", invoice.invoice_number)
          b.text("ram:TypeCode", invoice.document_type == :credit_note ? "381" : "380")
          b.tag("ram:IssueDateTime") do
            b.text("udt:DateTimeString", format_date(invoice.issue_date), "format" => "102")
          end
          document_notes(invoice).each do |note|
            # Content then SubjectCode: the order of ram:NoteType.
            b.tag("ram:IncludedNote") do
              b.text("ram:Content", note.content)
              b.text("ram:SubjectCode", note.subject_code)
            end
          end
        end
      end
      private_class_method :exchanged_document

      # BT-20 then BT-9, in the order of ram:TradePaymentTermsType. The block
      # is written as soon as either is known.
      def self.payment_terms(b, invoice)
        description = invoice.payment_terms unless invoice.payment_terms.to_s.strip.empty?
        return if description.nil? && invoice.due_date.nil?

        b.tag("ram:SpecifiedTradePaymentTerms") do
          b.text("ram:Description", description)
          if invoice.due_date
            b.tag("ram:DueDateDateTime") do
              b.text("udt:DateTimeString", format_date(invoice.due_date), "format" => "102")
            end
          end
        end
      end
      private_class_method :payment_terms

      # A credit note states the invoice it corrects in a default note. The
      # legacy `note` replaces it, as it always has; `notes` come in addition.
      def self.document_notes(invoice)
        default = credit_note_reference(invoice) if invoice.note.to_s.strip.empty?
        [ default, *invoice.document_notes ].compact
      end
      private_class_method :document_notes

      def self.credit_note_reference(invoice)
        return unless invoice.document_type == :credit_note
        return if invoice.original_invoice_number.to_s.strip.empty?

        note = "Credit note for invoice #{invoice.original_invoice_number}"
        note += " dated #{format_display_date(invoice.original_invoice_date)}" if invoice.original_invoice_date
        Note.new(content: note)
      end
      private_class_method :credit_note_reference

      def self.supply_chain_trade_transaction(b, invoice, profile)
        b.tag("rsm:SupplyChainTradeTransaction") do
          invoice.lines.each_with_index do |line, idx|
            trade_line_item(b, line, idx + 1, invoice.currency)
          end
          header_trade_agreement(b, invoice, profile)
          b.tag("ram:ApplicableHeaderTradeDelivery")
          header_trade_settlement(b, invoice)
        end
      end
      private_class_method :supply_chain_trade_transaction

      def self.trade_line_item(b, line, index, currency)
        b.tag("ram:IncludedSupplyChainTradeLineItem") do
          b.tag("ram:AssociatedDocumentLineDocument") do
            b.text("ram:LineID", index.to_s)
          end
          b.tag("ram:SpecifiedTradeProduct") do
            b.text("ram:Name", line.description)
          end
          b.tag("ram:SpecifiedLineTradeAgreement") do
            b.tag("ram:NetPriceProductTradePrice") do
              b.text("ram:ChargeAmount", format_price(line.unit_price))
            end
          end
          b.tag("ram:SpecifiedLineTradeDelivery") do
            b.text("ram:BilledQuantity", format_quantity(line.quantity), "unitCode" => line.unit)
          end
          b.tag("ram:SpecifiedLineTradeSettlement") do
            b.tag("ram:ApplicableTradeTax") do
              b.text("ram:TypeCode", "VAT")
              b.text("ram:CategoryCode", line.tax_category_code)
              b.text("ram:RateApplicablePercent", format_amount(line.vat_rate_percent))
            end
            b.tag("ram:SpecifiedTradeSettlementLineMonetarySummation") do
              b.text("ram:LineTotalAmount", format_amount(line.net_amount))
            end
          end
        end
      end
      private_class_method :trade_line_item

      def self.header_trade_agreement(b, invoice, profile)
        b.tag("ram:ApplicableHeaderTradeAgreement") do
          # BuyerReference must be first in the sequence (EN 16931 BR-10 / XSD order).
          # Falls back to the invoice number like UBL does: an empty element is
          # worse than either value, and BT-10 is mandatory for Chorus Pro.
          b.text("ram:BuyerReference", invoice.payment_reference || invoice.invoice_number)
          b.tag("ram:SellerTradeParty") { party_xml(b, invoice.seller, profile) }
          b.tag("ram:BuyerTradeParty")  { party_xml(b, invoice.buyer, profile) }
        end
      end
      private_class_method :header_trade_agreement

      # ISO 6523 identifier scheme for a French legal registration (BT-30 /
      # BT-47). The code has to match the *length* of the number it labels:
      # 0002 is SIRENE, which is the 9-digit SIREN, and a 14-digit SIRET
      # announced as 0002 is what a Plateforme Agréée rejects the document for.
      # Chorus Pro predates the codelist and wants the literal word instead.
      SIREN_SCHEME = "0002"
      SIRET_SCHEME = "0009"

      def self.legal_id_scheme(party, profile)
        return "SIRET" if profile == :chorus_pro && party.siret

        party.siret ? SIRET_SCHEME : SIREN_SCHEME
      end
      private_class_method :legal_id_scheme

      def self.party_xml(b, party, profile)
        b.text("ram:Name", party.name)
        legal_id = party.siret || party.siren
        if legal_id
          b.tag("ram:SpecifiedLegalOrganization") do
            b.text("ram:ID", legal_id, "schemeID" => legal_id_scheme(party, profile))
          end
        end
        b.tag("ram:PostalTradeAddress") do
          b.text("ram:PostcodeCode", party.postal_code)
          b.text("ram:LineOne",      party.street)
          b.text("ram:CityName",     party.city)
          b.text("ram:CountryID",    party.country_code || "FR")
        end
        if party.email
          b.tag("ram:URIUniversalCommunication") do
            b.text("ram:URIID", party.email, "schemeID" => "EM")
          end
        end
        if party.vat_number
          b.tag("ram:SpecifiedTaxRegistration") do
            b.text("ram:ID", party.vat_number, "schemeID" => "VA")
          end
        end
      end
      private_class_method :party_xml

      def self.header_trade_settlement(b, invoice)
        b.tag("ram:ApplicableHeaderTradeSettlement") do
          b.text("ram:PaymentReference", invoice.payment_reference || invoice.invoice_number)
          # BT-6 precedes BT-5 in the CII sequence.
          b.text("ram:TaxCurrencyCode", invoice.tax_currency) if invoice.tax_accounting_currency?
          b.text("ram:InvoiceCurrencyCode", invoice.currency)

          if invoice.payment_means_code
            b.tag("ram:SpecifiedTradeSettlementPaymentMeans") do
              b.text("ram:TypeCode", invoice.payment_means_code.to_s)
              if invoice.iban
                b.tag("ram:PayeePartyCreditorFinancialAccount") do
                  b.text("ram:IBANID", invoice.iban)
                end
              end
              if invoice.bic
                b.tag("ram:PayeeSpecifiedCreditorFinancialInstitution") do
                  b.text("ram:BICID", invoice.bic)
                end
              end
            end
          end

          invoice.tax_breakdown.each do |tax|
            b.tag("ram:ApplicableTradeTax") do
              b.text("ram:CalculatedAmount", format_amount(tax.tax_amount))
              b.text("ram:TypeCode", "VAT")
              # BT-120 / BT-121 sit either side of BasisAmount/CategoryCode in
              # the CII sequence — order is not ours to choose.
              b.text("ram:ExemptionReason", tax.exemption_reason) if emit_exemption?(tax, :reason)
              b.text("ram:BasisAmount", format_amount(tax.taxable_amount))
              b.text("ram:CategoryCode", tax.category_code)
              b.text("ram:ExemptionReasonCode", tax.exemption_reason_code) if emit_exemption?(tax, :code)
              b.text("ram:RateApplicablePercent", format_amount(tax.rate_percent))
            end
          end

          invoice.allowances.each { |allowance| trade_allowance_charge(b, allowance, charge: false) }
          invoice.charges.each    { |charge|    trade_allowance_charge(b, charge,    charge: true) }

          payment_terms(b, invoice)

          b.tag("ram:SpecifiedTradeSettlementHeaderMonetarySummation") do
            b.text("ram:LineTotalAmount",    format_amount(invoice.line_total))
            b.text("ram:ChargeTotalAmount",  format_amount(invoice.charge_total)) if invoice.charge_total.positive?
            b.text("ram:AllowanceTotalAmount", format_amount(invoice.allowance_total)) if invoice.allowance_total.positive?
            b.text("ram:TaxBasisTotalAmount", format_amount(invoice.net_total))
            b.text("ram:TaxTotalAmount",     format_amount(invoice.tax_total),
                   "currencyID" => invoice.currency)
            # BT-111 — BR-53 requires the VAT total in the accounting currency
            # as soon as BT-6 is present.
            if (converted = invoice.tax_total_in_tax_currency)
              b.text("ram:TaxTotalAmount", format_amount(converted),
                     "currencyID" => invoice.tax_currency)
            end
            # BT-114 — sits between the VAT total and the grand total in the
            # Factur-X EN16931 sequence. Omitted at zero, as before.
            b.text("ram:RoundingAmount",     format_amount(invoice.rounding_amount)) unless invoice.rounding_amount.zero?
            b.text("ram:GrandTotalAmount",   format_amount(invoice.gross_total))
            b.text("ram:TotalPrepaidAmount", format_amount(invoice.prepaid_amount)) if invoice.prepaid_amount.positive?
            b.text("ram:DuePayableAmount",   format_amount(invoice.due_amount))
          end

          preceding_invoice_reference(b, invoice) if invoice.document_type == :credit_note &&
                                                      invoice.original_invoice_number
        end
      end
      private_class_method :header_trade_settlement

      # BG-20 (allowance) / BG-21 (charge) at document level. The element order
      # follows the Factur-X EN16931 profile sequence.
      def self.trade_allowance_charge(b, item, charge:)
        b.tag("ram:SpecifiedTradeAllowanceCharge") do
          b.tag("ram:ChargeIndicator") do
            b.text("udt:Indicator", charge.to_s)
          end
          b.text("ram:CalculationPercent", format_amount(item.percentage)) if item.percentage
          b.text("ram:BasisAmount", format_amount(item.base_amount)) if item.base_amount
          b.text("ram:ActualAmount", format_amount(item.amount))
          b.text("ram:ReasonCode", item.reason_code) if item.reason_code
          b.text("ram:Reason", item.reason) if item.reason
          b.tag("ram:CategoryTradeTax") do
            b.text("ram:TypeCode", "VAT")
            b.text("ram:CategoryCode", item.tax_category_code)
            b.text("ram:RateApplicablePercent", format_amount(item.vat_rate_percent))
          end
        end
      end
      private_class_method :trade_allowance_charge

      # BR-Z-10 and the standard category forbid BT-120/BT-121; the exempt-like
      # categories require one of the two.
      def self.emit_exemption?(tax, part)
        return false unless tax.exemption_required?

        part == :reason ? !tax.exemption_reason.nil? : !tax.exemption_reason_code.nil?
      end
      private_class_method :emit_exemption?

      def self.preceding_invoice_reference(b, invoice)
        b.tag("ram:InvoiceReferencedDocument") do
          b.text("ram:IssuerAssignedID", invoice.original_invoice_number)
          if invoice.original_invoice_date
            b.tag("ram:FormattedIssueDateTime") do
              b.text("qdt:DateTimeString", format_date(invoice.original_invoice_date), "format" => "102")
            end
          end
        end
      end
      private_class_method :preceding_invoice_reference

      # Format a Date or string as YYYYMMDD (CII date format 102).
      def self.format_date(date)
        d = date.is_a?(Date) ? date : Date.parse(date.to_s)
        d.strftime("%Y%m%d")
      end
      private_class_method :format_date

      def self.format_display_date(date)
        d = date.is_a?(Date) ? date : Date.parse(date.to_s)
        d.strftime("%d/%m/%Y")
      end
      private_class_method :format_display_date

      def self.format_amount(value)
        format("%.2f", value)
      end
      private_class_method :format_amount

      # Unit prices (BT-146) are not amounts: EN 16931 holds amounts to two
      # decimals but sets no such limit on prices, and a sub-cent price written
      # as 0.01 contradicts its own line total. Keep every decimal the price
      # carries, never write fewer than two.
      def self.format_price(value)
        whole, fraction = BigDecimal(value.to_s).to_s("F").split(".")
        "#{whole}.#{fraction.ljust(2, "0")}"
      end
      private_class_method :format_price

      # Every decimal of the quantity (BT-129), like the price: the line total
      # is computed from both, and must stay their product once serialized.
      def self.format_quantity(value)
        BigDecimal(value.to_s).to_s("F").delete_suffix(".0")
      end
      private_class_method :format_quantity
    end
  end
end
