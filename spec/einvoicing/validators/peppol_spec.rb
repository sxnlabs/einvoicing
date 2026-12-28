# frozen_string_literal: true

require "spec_helper"

RSpec.describe Einvoicing::Validators::Peppol do
  before do
    skip "java required" unless described_class.java_available?
    skip "Saxon JAR not found" unless File.exist?(described_class::SAXON_JAR)
    skip "Peppol XSLT not found" unless File.exist?(described_class::XSLT_PATH)
  end

  # Peppol BIS 3.0 requires EndpointID (scheme 0002/SIRET) on both parties
  let(:peppol_invoice) do
    Einvoicing::Invoice.new(
      invoice_number: "PEPPOL-TEST-001", issue_date: Date.new(2024, 1, 15),
      currency: "EUR",
      seller: Einvoicing::Party.new(
        name: "SXN Labs", siren: "898208145", siret: "89820814500018",
        vat_number: "FR46898208145", street: "5 Lot Coat an Lem",
        city: "Plouezoch", postal_code: "29252", country_code: "FR",
        email: "contact@sxnlabs.com"
      ),
      buyer: Einvoicing::Party.new(
        name: "Client SA", siren: "356000000", siret: "35600000000048",
        vat_number: "FR39356000000", street: "9 rue du Temple",
        city: "Paris", postal_code: "75004", country_code: "FR",
        email: "billing@client.fr"
      ),
      lines: [ Einvoicing::LineItem.new(
        description: "Consulting", quantity: 1,
        unit_price: BigDecimal("1000"), vat_rate: BigDecimal("0.20")
      ) ]
    )
  end

  let(:ubl) { Einvoicing::Formats::UBL.generate(peppol_invoice) }

  describe ".validate_ubl" do
    it "returns 0 errors for a valid Peppol BIS 3.0 invoice" do
      errors = described_class.validate_ubl(ubl)
      expect(errors).to be_an(Array)
      expect(errors).to be_empty, "Expected 0 Peppol errors, got: #{errors.map { |e| e[:field] }.join(', ')}"
    end

    it "returns errors with field/error/message keys" do
      # Inject an invoice missing endpoint (triggers R010/R020)
      broken_party = Einvoicing::Party.new(name: "No Endpoint", siren: "356000000")
      broken_invoice = Einvoicing::Invoice.new(
        invoice_number: "ERR-001", issue_date: Date.today, currency: "EUR",
        seller: broken_party, buyer: broken_party,
        lines: [ Einvoicing::LineItem.new(description: "x", quantity: 1,
          unit_price: BigDecimal("100"), vat_rate: BigDecimal("0.20")) ]
      )
      errors = described_class.validate_ubl(Einvoicing::Formats::UBL.generate(broken_invoice))
      expect(errors).to be_an(Array)
      expect(errors).not_to be_empty
      expect(errors).to all(include(:field, :error, :message))
      expect(errors.map { |e| e[:message] }).to include(match(/electronic address/i))
    end

    # PEPPOL-EN16931-R120: the line net amount must equal quantity x price
    # within 0.02. A price rounded to 0.01 misses 14 364.00 by 756 €.
    it "accepts a sub-cent price whose line total depends on its decimals" do
      line = Einvoicing::LineItem.new(description: "Eggs", quantity: 1_512_000,
        unit_price: BigDecimal("0.0095"), vat_rate: BigDecimal("0.055"))
      errors = described_class.validate_ubl(
        Einvoicing::Formats::UBL.generate(peppol_invoice.with(lines: [ line ]))
      )

      expect(errors).to be_empty, "Expected 0 Peppol errors, got: #{errors.map { |e| e[:field] }.join(', ')}"
    end

    it "accepts prices and quantities whose line total needs all of their decimals" do
      lines = [
        Einvoicing::LineItem.new(description: "Long price", quantity: 450_000,
          unit_price: BigDecimal("1.000000051"), vat_rate: BigDecimal("0.20")),
        Einvoicing::LineItem.new(description: "Long quantity", quantity: BigDecimal("8.915839"),
          unit_price: BigDecimal("833.42574"), vat_rate: BigDecimal("0.20"))
      ]
      errors = described_class.validate_ubl(
        Einvoicing::Formats::UBL.generate(peppol_invoice.with(lines: lines))
      )

      expect(errors).to be_empty, "Expected 0 Peppol errors, got: #{errors.map { |e| e[:field] }.join(', ')}"
    end

    # BR-CO-16 with BT-114: PayableAmount = TaxInclusiveAmount − PrepaidAmount
    # + PayableRoundingAmount. 0.03 € paid on a 0.02 € gross total.
    it "accepts an invoice whose amount due carries a rounding amount" do
      line = Einvoicing::LineItem.new(description: "Texto", quantity: 1,
        unit_price: BigDecimal("0.02"), vat_rate: BigDecimal("0.20"))
      errors = described_class.validate_ubl(
        Einvoicing::Formats::UBL.generate(
          peppol_invoice.with(lines: [ line ], prepaid_amount: BigDecimal("0.03"),
                              rounding_amount: BigDecimal("0.01"))
        )
      )

      expect(errors).to be_empty, "Expected 0 Peppol errors, got: #{errors.map { |e| e[:field] }.join(', ')}"
    end

    # The retention of guarantee as XP Z12-014 use case 26 states it: one ABU
    # note (BT-21/BT-22) and the payment terms (BT-20).
    it "accepts a coded note and payment terms" do
      note = Einvoicing::Note.new(content: "Retenue de garantie de 5 %", subject_code: "ABU")
      errors = described_class.validate_ubl(
        Einvoicing::Formats::UBL.generate(
          peppol_invoice.with(notes: [ note ], payment_terms: "95 % à réception, 5 % à la levée de la retenue")
        )
      )

      expect(errors).to be_empty, "Expected 0 Peppol errors, got: #{errors.map { |e| e[:field] }.join(', ')}"
    end

    # Peppol BIS allows a single document-level note between non-German
    # parties; EN 16931 allows several. The generator writes what it is given.
    it "reports PEPPOL-EN16931-R002 for more than one note" do
      notes = [ Einvoicing::Note.new(content: "One"), Einvoicing::Note.new(content: "Two", subject_code: "AAI") ]
      errors = described_class.validate_ubl(Einvoicing::Formats::UBL.generate(peppol_invoice.with(notes: notes)))

      expect(errors.map { |e| e[:field] }).to include("PEPPOL-EN16931-R002")
    end

    it "accepts a credit note with a due date, allowances and its original invoice" do
      credit_note = peppol_invoice.with(
        document_type: :credit_note, due_date: Date.new(2024, 2, 15),
        original_invoice_number: "FAC-2024-0042", original_invoice_date: Date.new(2024, 1, 2),
        allowances: [ Einvoicing::AllowanceCharge.new(amount: "100.00", vat_rate: BigDecimal("0.20"), reason: "Remise") ]
      )

      [ credit_note, credit_note.with(payment_means_code: 30, iban: "FR7630006000011234567890189") ].each do |doc|
        errors = described_class.validate_ubl(Einvoicing::Formats::UBL.generate(doc))

        expect(errors).to be_empty, "Expected 0 Peppol errors, got: #{errors.map { |e| e[:field] }.join(', ')}"
      end
    end

    it "returns errors for malformed XML" do
      errors = described_class.validate_ubl("<not-ubl/>")
      expect(errors).to be_an(Array)
    end
  end

  describe ".java_available?" do
    it "returns true" do
      expect(described_class.java_available?).to be true
    end
  end
end
