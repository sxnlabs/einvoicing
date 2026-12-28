# frozen_string_literal: true

require "spec_helper"

RSpec.describe Einvoicing::Formats::UBL do
  let(:invoice) { Fixtures.invoice }
  let(:xml)     { described_class.generate(invoice) }

  it "generates a non-empty XML string" do
    expect(xml).to be_a(String)
    expect(xml).not_to be_empty
  end

  it "starts with XML declaration" do
    expect(xml).to start_with('<?xml version="1.0" encoding="UTF-8"?>')
  end

  it "includes the Invoice root element" do
    expect(xml).to include("<Invoice")
  end

  it "includes UBL namespace" do
    expect(xml).to include("urn:oasis:names:specification:ubl:schema:xsd:Invoice-2")
  end

  it "includes Peppol BIS customization ID" do
    expect(xml).to include("urn:cen.eu:en16931:2017#compliant#urn:fdc:peppol.eu:2017:poacc:billing:3.0")
  end

  it "includes the invoice number" do
    expect(xml).to include("INV-2024-001")
  end

  it "includes invoice type code 380" do
    expect(xml).to include("<cbc:InvoiceTypeCode>380</cbc:InvoiceTypeCode>")
  end

  it "includes issue date in ISO format" do
    expect(xml).to include("<cbc:IssueDate>2024-01-15</cbc:IssueDate>")
  end

  it "includes due date in ISO format" do
    expect(xml).to include("<cbc:DueDate>2024-02-15</cbc:DueDate>")
  end

  it "includes seller party" do
    expect(xml).to include("Acme SAS")
    expect(xml).to include("cac:AccountingSupplierParty")
  end

  it "includes buyer party" do
    expect(xml).to include("Client SA")
    expect(xml).to include("cac:AccountingCustomerParty")
  end

  it "includes seller VAT number" do
    expect(xml).to include("FR39356000000")
  end

  it "includes seller SIREN" do
    expect(xml).to include("356000000")
  end

  it "includes TaxTotal" do
    expect(xml).to include("cac:TaxTotal")
    expect(xml).to include("200.00")
  end

  it "includes LegalMonetaryTotal" do
    expect(xml).to include("cac:LegalMonetaryTotal")
    expect(xml).to include("1000.00")  # net
    expect(xml).to include("1200.00")  # gross
  end

  it "includes InvoiceLine" do
    expect(xml).to include("cac:InvoiceLine")
    expect(xml).to include("Software consulting")
  end

  it "includes currency on monetary amounts" do
    expect(xml).to include('currencyID="EUR"')
  end

  it "is well-formed XML" do
    require "rexml/document"
    doc = REXML::Document.new(xml)
    expect(doc.root).not_to be_nil
    expect(doc.root.name).to eq("Invoice")
  end

  context "with payment means" do
    let(:invoice) do
      Einvoicing::Invoice.new(
        invoice_number:     "INV-2024-001",
        issue_date:         Date.new(2024, 1, 15),
        due_date:           Date.new(2024, 2, 15),
        seller:             Fixtures.seller,
        buyer:              Fixtures.buyer,
        lines:              [ Fixtures.line ],
        payment_means_code: 30,
        iban:               "FR7630006000011234567890189",
        bic:                "BNPAFRPP"
      )
    end

    it "includes cac:PaymentMeans element" do
      expect(xml).to include("cac:PaymentMeans")
    end

    it "includes PaymentMeansCode 30" do
      expect(xml).to include("<cbc:PaymentMeansCode>30</cbc:PaymentMeansCode>")
    end

    it "includes IBAN" do
      expect(xml).to include("FR7630006000011234567890189")
    end

    it "includes BIC in FinancialInstitutionBranch" do
      expect(xml).to include("BNPAFRPP")
      expect(xml).to include("cac:FinancialInstitutionBranch")
    end

    it "omits BIC branch when bic is nil" do
      inv_no_bic = Einvoicing::Invoice.new(
        invoice_number:     "INV-2024-001",
        issue_date:         Date.new(2024, 1, 15),
        seller:             Fixtures.seller,
        buyer:              Fixtures.buyer,
        lines:              [ Fixtures.line ],
        payment_means_code: 30,
        iban:               "FR7630006000011234567890189"
      )
      xml_no_bic = described_class.generate(inv_no_bic)
      expect(xml_no_bic).not_to include("FinancialInstitutionBranch")
    end
  end

  context "without payment means" do
    it "omits cac:PaymentMeans entirely" do
      expect(xml).not_to include("cac:PaymentMeans")
    end
  end

  context "with prepaid_amount (retenue de garantie, BT-113)" do
    let(:invoice) do
      Einvoicing::Invoice.new(
        invoice_number: "INV-2024-001",
        issue_date:     Date.new(2024, 1, 15),
        seller:         Fixtures.seller,
        buyer:          Fixtures.buyer,
        lines:          [ Fixtures.line ],
        prepaid_amount: BigDecimal("100")
      )
    end

    it "includes cbc:PrepaidAmount immediately before cbc:PayableAmount" do
      expect(xml).to include('<cbc:PrepaidAmount currencyID="EUR">100.00</cbc:PrepaidAmount>')
      prepaid_index = xml.index("<cbc:PrepaidAmount")
      payable_index  = xml.index("<cbc:PayableAmount")
      expect(xml[prepaid_index...payable_index])
        .to match(%r{\A<cbc:PrepaidAmount currencyID="EUR">100\.00</cbc:PrepaidAmount>\s*\z})
    end

    it "computes PayableAmount as TaxInclusiveAmount minus PrepaidAmount (BR-CO-16)" do
      expect(xml).to include('<cbc:TaxInclusiveAmount currencyID="EUR">1200.00</cbc:TaxInclusiveAmount>')
      expect(xml).to include('<cbc:PayableAmount currencyID="EUR">1100.00</cbc:PayableAmount>')
    end
  end

  context "without prepaid_amount" do
    it "omits cbc:PrepaidAmount entirely" do
      expect(xml).not_to include("PrepaidAmount")
    end
  end

  context "with rounding_amount (BT-114)" do
    let(:namespaces) do
      { "cac" => "urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2",
        "cbc" => "urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2" }
    end
    let(:total) do
      require "nokogiri"
      Nokogiri::XML(xml).at_xpath("//cac:LegalMonetaryTotal", namespaces)
    end

    def small_invoice(net:, rounding:)
      Fixtures.invoice.with(
        lines:           [ Einvoicing::LineItem.new(description: "Texto", quantity: 1,
                                                    unit_price: BigDecimal(net), vat_rate: BigDecimal("0.20")) ],
        prepaid_amount:  BigDecimal("0.03"),
        rounding_amount: BigDecimal(rounding)
      )
    end

    context "when the rounding is positive" do
      let(:invoice) { small_invoice(net: "0.02", rounding: "0.01") }

      it "states PayableRoundingAmount between PrepaidAmount and PayableAmount" do
        expect(total.element_children.map(&:name))
          .to eq(%w[LineExtensionAmount TaxExclusiveAmount TaxInclusiveAmount PrepaidAmount
                    PayableRoundingAmount PayableAmount])
        expect(xml).to include('<cbc:PayableRoundingAmount currencyID="EUR">0.01</cbc:PayableRoundingAmount>')
      end

      it "keeps TaxInclusiveAmount at net + VAT and adds the rounding to PayableAmount (BR-CO-16)" do
        expect(total.at_xpath("./cbc:TaxInclusiveAmount", namespaces).text).to eq("0.02")
        expect(total.at_xpath("./cbc:PrepaidAmount", namespaces).text).to eq("0.03")
        expect(total.at_xpath("./cbc:PayableAmount", namespaces).text).to eq("0.00")
      end
    end

    context "when the rounding is negative" do
      let(:invoice) { small_invoice(net: "0.03", rounding: "-0.01") }

      it "keeps the sign" do
        expect(total.at_xpath("./cbc:PayableRoundingAmount", namespaces).text).to eq("-0.01")
        expect(total.at_xpath("./cbc:TaxInclusiveAmount", namespaces).text).to eq("0.04")
        expect(total.at_xpath("./cbc:PayableAmount", namespaces).text).to eq("0.00")
      end
    end
  end

  context "without rounding_amount" do
    it "omits cbc:PayableRoundingAmount and writes the same document as a zero rounding" do
      expect(xml).not_to include("PayableRoundingAmount")
      expect(described_class.generate(invoice.with(rounding_amount: 0))).to eq(xml)
    end
  end

  it "always emits BuyerReference (falls back to invoice_number)" do
    inv = Einvoicing::Invoice.new(
      invoice_number: "INV-2024-001",
      issue_date:     Date.new(2024, 1, 15),
      seller:         Fixtures.seller,
      buyer:          Fixtures.buyer,
      lines:          [ Fixtures.line ]
    )
    xml_no_ref = described_class.generate(inv)
    expect(xml_no_ref).to include("<cbc:BuyerReference>INV-2024-001</cbc:BuyerReference>")
  end

  it "emits TaxCurrencyCode when tax_currency is set" do
    inv = Einvoicing::Invoice.new(
      invoice_number: "INV-2024-001",
      issue_date:     Date.new(2024, 1, 15),
      seller:         Fixtures.seller,
      buyer:          Fixtures.buyer,
      lines:          [ Fixtures.line ],
      currency:       "USD",
      tax_currency:   "EUR"
    )
    xml_with_tax_currency = described_class.generate(inv)
    expect(xml_with_tax_currency).to include("<cbc:TaxCurrencyCode>EUR</cbc:TaxCurrencyCode>")
  end

  it "omits TaxCurrencyCode when tax_currency is nil" do
    expect(xml).not_to include("TaxCurrencyCode")
  end

  describe "invoice notes (BG-1) and payment terms (BT-20)" do
    let(:namespaces) { { "cbc" => described_class::CBC_NS, "cac" => described_class::CAC_NS } }
    let(:document) do
      require "nokogiri"
      Nokogiri::XML(xml)
    end
    let(:abu) { Einvoicing::Note.new(content: "Retenue de garantie de 5 %", subject_code: "ABU") }
    let(:free) { Einvoicing::Note.new(content: "Chantier rue de Brest") }

    def notes
      document.root.xpath("./cbc:Note", namespaces).map(&:text)
    end

    context "with the legacy note and notes" do
      let(:invoice) { Fixtures.invoice.with(note: "Legacy", notes: [ abu, free ]) }

      it "writes one Note per note, the subject code as a #CODE# prefix" do
        expect(notes).to eq([ "Legacy", "#ABU#Retenue de garantie de 5 %", "Chantier rue de Brest" ])
      end

      it "keeps the notes between InvoiceTypeCode and DocumentCurrencyCode" do
        names = document.root.element_children.map(&:name)
        expect(names.index("Note")).to eq(names.index("InvoiceTypeCode") + 1)
        expect(names.rindex("Note")).to eq(names.index("DocumentCurrencyCode") - 1)
      end
    end

    context "with payment terms" do
      let(:invoice) { Fixtures.invoice.with(payment_means_code: 30, payment_terms: "95 % à réception") }

      it "writes cac:PaymentTerms/cbc:Note right after the payment means" do
        names = document.root.element_children.map(&:name)
        expect(names.index("PaymentTerms")).to eq(names.index("PaymentMeans") + 1)
        expect(document.at_xpath("//cac:PaymentTerms/cbc:Note", namespaces).text).to eq("95 % à réception")
      end
    end

    context "with a credit note" do
      let(:invoice) do
        Fixtures.invoice.with(document_type: :credit_note, original_invoice_number: "FAC-2024-0042",
                              payment_means_code: 30, notes: [ abu ], payment_terms: "À réception")
      end

      it "keeps the CreditNote sequence" do
        names = document.root.element_children.map(&:name)
        expect(names.index("Note")).to be < names.index("DocumentCurrencyCode")
        expect(names.index("PaymentTerms")).to eq(names.index("PaymentMeans") + 1)
        expect(names.index("PaymentTerms")).to be < names.index("TaxTotal")
      end
    end

    it "writes no PaymentTerms without payment terms" do
      expect(xml).not_to include("cac:PaymentTerms")
    end
  end

  context "credit note" do
    let(:invoice) do
      Einvoicing::Invoice.new(
        invoice_number:          "AVOIR-2024-001",
        issue_date:              Date.new(2024, 4, 1),
        seller:                  Fixtures.seller,
        buyer:                   Fixtures.buyer,
        lines:                   [ Fixtures.line ],
        document_type:           :credit_note,
        original_invoice_number: "FAC-2024-0042",
        original_invoice_date:   Date.new(2024, 3, 15)
      )
    end

    let(:document) do
      require "nokogiri"
      Nokogiri::XML(xml)
    end
    let(:namespaces) { { "cac" => described_class::CAC_NS, "cbc" => described_class::CBC_NS } }

    it "uses CreditNote as root element" do
      expect(xml).to include("<CreditNote")
      expect(xml).not_to include("<Invoice")
    end

    it "uses CreditNote-2 namespace" do
      expect(xml).to include("urn:oasis:names:specification:ubl:schema:xsd:CreditNote-2")
    end


    def root_children
      document.root.element_children.map(&:name)
    end

    it "uses CreditNoteTypeCode 381, not InvoiceTypeCode" do
      expect(xml).to include("<cbc:CreditNoteTypeCode>381</cbc:CreditNoteTypeCode>")
      expect(xml).not_to include("InvoiceTypeCode")
    end

    it "writes CreditNoteLine with CreditedQuantity" do
      line = document.at_xpath("/*/cac:CreditNoteLine", namespaces)

      expect(line.at_xpath("./cbc:CreditedQuantity", namespaces).text).to eq("5")
      expect(line.at_xpath("./cbc:CreditedQuantity/@unitCode").value).to eq("C62")
      expect(xml).not_to include("InvoiceLine")
      expect(xml).not_to include("InvoicedQuantity")
    end

    # UBL 2.1 CreditNote sequence: BillingReference comes before the parties
    it "places BillingReference before the supplier party" do
      expect(root_children.index("BillingReference"))
        .to be < root_children.index("AccountingSupplierParty")
    end

    # The CreditNote document has no cbc:DueDate: EN 16931 binds BT-9 to
    # cac:PaymentMeans/cbc:PaymentDueDate there
    context "with a due date and payment means" do
      let(:invoice) do
        Fixtures.invoice.with(document_type: :credit_note, payment_means_code: 30,
                              iban: "FR7630006000011234567890189")
      end

      it "states the due date in PaymentMeans" do
        expect(root_children).not_to include("DueDate")
        means = document.at_xpath("/*/cac:PaymentMeans", namespaces)
        expect(means.element_children.map(&:name))
          .to eq(%w[PaymentMeansCode PaymentDueDate PayeeFinancialAccount])
        expect(means.at_xpath("./cbc:PaymentDueDate", namespaces).text).to eq("2024-02-15")
      end
    end

    context "with a due date and no payment means" do
      let(:invoice) { Fixtures.invoice.with(document_type: :credit_note) }

      it "keeps the due date under the undefined payment means code 1" do
        means = document.at_xpath("/*/cac:PaymentMeans", namespaces)
        expect(means.at_xpath("./cbc:PaymentMeansCode", namespaces).text).to eq("1")
        expect(means.at_xpath("./cbc:PaymentDueDate", namespaces).text).to eq("2024-02-15")
      end
    end

    it "writes no PaymentMeans without a due date or payment means" do
      expect(root_children).not_to include("PaymentMeans", "DueDate")
    end

    it "includes BillingReference to original invoice" do
      expect(xml).to include("cac:BillingReference")
      expect(xml).to include("FAC-2024-0042")
      expect(xml).to include("2024-03-15")
    end

    it "is well-formed XML" do
      require "rexml/document"
      doc = REXML::Document.new(xml)
      expect(doc.root).not_to be_nil
      expect(doc.root.name).to eq("CreditNote")
    end
  end

  describe "document-level allowances and charges (BG-20 / BG-21)" do
    let(:invoice) do
      Fixtures.invoice.with(
        allowances: [
          Einvoicing::AllowanceCharge.new(amount: "100.00", vat_rate: 0.20,
                                          reason: "Remise commerciale", reason_code: "95",
                                          base_amount: "1000.00", percentage: 10)
        ],
        charges: [
          Einvoicing::AllowanceCharge.new(amount: "50.00", vat_rate: 0.20,
                                          reason: "Frais de port", reason_code: "FC")
        ]
      )
    end

    let(:namespaces) { { "cac" => described_class::CAC_NS, "cbc" => described_class::CBC_NS } }
    let(:document) do
      require "nokogiri"
      Nokogiri::XML(xml)
    end

    it "emits the allowance with a false charge indicator" do
      node = document.xpath("//cac:AllowanceCharge", namespaces).first

      expect(node.at_xpath("./cbc:ChargeIndicator", namespaces).text).to eq("false")
      expect(node.at_xpath("./cbc:AllowanceChargeReasonCode", namespaces).text).to eq("95")
      expect(node.at_xpath("./cbc:AllowanceChargeReason", namespaces).text).to eq("Remise commerciale")
      expect(node.at_xpath("./cbc:MultiplierFactorNumeric", namespaces).text).to eq("10.00")
      expect(node.at_xpath("./cbc:Amount", namespaces).text).to eq("100.00")
      expect(node.at_xpath("./cbc:BaseAmount", namespaces).text).to eq("1000.00")
      expect(node.at_xpath("./cac:TaxCategory/cbc:ID", namespaces).text).to eq("S")
      expect(node.at_xpath("./cac:TaxCategory/cbc:Percent", namespaces).text).to eq("20.00")
    end

    it "emits the charge with a true charge indicator" do
      node = document.xpath("//cac:AllowanceCharge", namespaces).last

      expect(node.at_xpath("./cbc:ChargeIndicator", namespaces).text).to eq("true")
      expect(node.at_xpath("./cbc:Amount", namespaces).text).to eq("50.00")
      expect(node.at_xpath("./cbc:AllowanceChargeReason", namespaces).text).to eq("Frais de port")
    end

    it "reports the adjusted legal monetary total" do
      total = document.at_xpath("//cac:LegalMonetaryTotal", namespaces)

      expect(total.at_xpath("./cbc:LineExtensionAmount", namespaces).text).to eq("1000.00")
      expect(total.at_xpath("./cbc:TaxExclusiveAmount", namespaces).text).to eq("950.00")
      expect(total.at_xpath("./cbc:TaxInclusiveAmount", namespaces).text).to eq("1140.00")
      expect(total.at_xpath("./cbc:AllowanceTotalAmount", namespaces).text).to eq("100.00")
      expect(total.at_xpath("./cbc:ChargeTotalAmount", namespaces).text).to eq("50.00")
      expect(total.at_xpath("./cbc:PayableAmount", namespaces).text).to eq("1140.00")
    end

    it "adjusts the tax subtotal for the matching rate" do
      subtotal = document.at_xpath("//cac:TaxTotal/cac:TaxSubtotal", namespaces)

      expect(subtotal.at_xpath("./cbc:TaxableAmount", namespaces).text).to eq("950.00")
      expect(subtotal.at_xpath("./cbc:TaxAmount", namespaces).text).to eq("190.00")
    end

    it "omits the allowance and charge totals when there are none" do
      plain = described_class.generate(Fixtures.invoice)

      expect(plain).not_to include("cbc:AllowanceTotalAmount")
      expect(plain).not_to include("cbc:ChargeTotalAmount")
    end

    it "places AllowanceCharge before TaxTotal (UBL element order)" do
      expect(xml.index("cac:AllowanceCharge")).to be < xml.index("cac:TaxTotal")
    end
  end

  # BT-146 is a price, not an amount: EN 16931 holds amounts to two decimals
  # but not prices. 1 512 000 eggs at 0.0095 € make 14 364.00 €, and a price
  # written as 0.01 would contradict that line total (PEPPOL-EN16931-R120).
  describe "item net price (BT-146)" do
    def price_line(unit_price, quantity: 1)
      described_class.generate(
        Fixtures.invoice(lines: [ Einvoicing::LineItem.new(
          description: "Eggs", quantity: quantity, unit_price: unit_price, vat_rate: 0.055
        ) ])
      )
    end

    def price_amount(xml)
      xml[%r{<cbc:PriceAmount currencyID="EUR">([^<]*)</cbc:PriceAmount>}, 1]
    end

    it "keeps the decimals of a sub-cent price" do
      xml = price_line(BigDecimal("0.0095"), quantity: 1_512_000)

      expect(price_amount(xml)).to eq("0.0095")
      expect(xml).to include('<cbc:LineExtensionAmount currencyID="EUR">14364.00</cbc:LineExtensionAmount>')
    end

    it "writes at least two decimals" do
      expect(price_amount(price_line(BigDecimal("14")))).to eq("14.00")
      expect(price_amount(price_line(BigDecimal("14.5")))).to eq("14.50")
    end

    it "keeps every decimal of the price" do
      expect(price_amount(price_line(BigDecimal("1.000000051")))).to eq("1.000000051")
    end

    # BT-129 is the other operand of the line total: rounding it would break
    # the product as surely as rounding the price
    it "keeps every decimal of the quantity" do
      xml = price_line(BigDecimal("833.42574"), quantity: BigDecimal("8.915839"))

      expect(xml).to include('<cbc:InvoicedQuantity unitCode="C62">8.915839</cbc:InvoicedQuantity>')
      expect(price_line(BigDecimal("1"), quantity: 5)).to include('<cbc:InvoicedQuantity unitCode="C62">5</cbc:InvoicedQuantity>')
    end

    it "keeps every amount at two decimals" do
      xml = price_line(BigDecimal("0.0095"), quantity: 1_512_000)

      expect(xml).to include('<cbc:TaxExclusiveAmount currencyID="EUR">14364.00</cbc:TaxExclusiveAmount>')
      expect(xml).to include('<cbc:PayableAmount currencyID="EUR">15154.02</cbc:PayableAmount>')
    end
  end
end
