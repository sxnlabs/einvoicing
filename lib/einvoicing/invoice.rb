# frozen_string_literal: true

require "bigdecimal"
require "bigdecimal/util"

module Einvoicing
  # Core invoice model. All monetary values are in the invoice currency.
  #
  # @example
  #   seller = Einvoicing::Party.new(name: "Acme SAS", siren: "123456782", vat_number: "FR11123456782")
  #   buyer  = Einvoicing::Party.new(name: "Client SA", siren: "987654316")
  #   line   = Einvoicing::LineItem.new(description: "Consulting", quantity: 1, unit_price: 1000.00)
  #
  #   invoice = Einvoicing::Invoice.new(
  #     invoice_number: "INV-2024-001",
  #     issue_date: Date.today,
  #     seller: seller,
  #     buyer: buyer,
  #     lines: [line]
  #   )
  Invoice = Data.define(
    :invoice_number,
    :issue_date,
    :due_date,
    :currency,
    :tax_currency,
    :tax_exchange_rate,
    :seller,
    :buyer,
    :lines,
    :allowances,
    :charges,
    :tax_breakdown,
    :payment_reference,
    :note,
    :notes,
    :payment_terms,
    :payment_means_code,
    :iban,
    :bic,
    :document_type,
    :original_invoice_number,
    :original_invoice_date,
    :prepaid_amount,
    :rounding_amount
  ) do
    def initialize(invoice_number:, issue_date:, seller:, buyer:, lines:,
                   allowances: [], charges: [],
                   due_date: nil, currency: "EUR", tax_currency: nil,
                   tax_exchange_rate: nil, tax_breakdown: nil,
                   payment_reference: nil, note: nil, notes: [], payment_terms: nil,
                   payment_means_code: nil, iban: nil, bic: nil,
                   document_type: :invoice, original_invoice_number: nil, original_invoice_date: nil,
                   prepaid_amount: BigDecimal(0), rounding_amount: BigDecimal(0))
      allowances = allowances || []
      charges = charges || []
      computed_breakdown = tax_breakdown || compute_tax_breakdown(lines, allowances, charges)
      super(
        invoice_number: invoice_number,
        issue_date: issue_date,
        due_date: due_date,
        currency: currency,
        tax_currency: tax_currency,
        tax_exchange_rate: tax_exchange_rate.nil? ? nil : BigDecimal(tax_exchange_rate.to_s),
        seller: seller,
        buyer: buyer,
        lines: lines,
        allowances: allowances,
        charges: charges,
        tax_breakdown: computed_breakdown,
        payment_reference: payment_reference,
        note: note,
        notes: notes || [],
        payment_terms: payment_terms,
        payment_means_code: payment_means_code,
        iban: iban,
        bic: bic,
        document_type: document_type,
        original_invoice_number: original_invoice_number,
        original_invoice_date: original_invoice_date,
        prepaid_amount: prepaid_amount.nil? ? BigDecimal(0) : BigDecimal(prepaid_amount.to_s),
        # Held to the cent like every amount the documents state: a sub-cent
        # rounding would print as 0.01 while the amount due kept 0.005, and
        # the two would no longer add up (BR-CO-16).
        rounding_amount: rounding_amount.nil? ? BigDecimal(0) : BigDecimal(rounding_amount.to_s).round(2, :half_up)
      )
    end

    # Changing any of these invalidates the memoised breakdown, so the copy has
    # to recompute it — unless the caller supplies one of their own.
    RECOMPUTES_TAX_BREAKDOWN = %i[lines allowances charges].freeze

    # Rebuilt through the constructor rather than by delegating to Data#with:
    # only Ruby >= 3.3 routes #with through #initialize. On 3.2 it copies the
    # members straight across, so `tax_breakdown: nil` would be written as-is
    # and every total computed from it would blow up on nil.
    def with(**kwargs)
      return self if kwargs.empty?

      attributes = to_h.merge(kwargs)
      if !kwargs.key?(:tax_breakdown) && kwargs.keys.intersect?(RECOMPUTES_TAX_BREAKDOWN)
        attributes[:tax_breakdown] = nil
      end

      self.class.new(**attributes)
    end

    # Every note the documents state (BG-1), the legacy `note` first as a note
    # without a subject code. Notes with blank content are left out. The two
    # stay apart in storage so that #with does not fold one into the other.
    def document_notes
      [ (Note.new(content: note) unless note.nil?), *notes ].compact.reject(&:blank?)
    end

    # Sum of all line net amounts, before document-level adjustments (BT-106).
    def line_total
      lines.sum(BigDecimal("0"), &:net_amount).round(2, :half_up)
    end

    # Sum of document-level allowances (BT-107).
    def allowance_total
      allowances.sum(BigDecimal("0"), &:amount).round(2, :half_up)
    end

    # Sum of document-level charges (BT-108).
    def charge_total
      charges.sum(BigDecimal("0"), &:amount).round(2, :half_up)
    end

    # Total amount without VAT (BT-109) — BR-CO-13:
    # line_total − allowance_total + charge_total.
    def net_total
      (line_total - allowance_total + charge_total).round(2, :half_up)
    end

    # Total VAT across every category (BT-110).
    def tax_total
      tax_breakdown.sum(BigDecimal("0"), &:tax_amount).round(2, :half_up)
    end

    # Grand total including VAT (BT-112) — BR-CO-15: net_total + tax_total.
    # Both operands are already rounded to 2 decimals from per-line amounts, so
    # this introduces no double-rounding.
    def gross_total
      (net_total + tax_total).round(2, :half_up)
    end

    # Amount due for payment (BT-115) — EN 16931 BR-CO-16:
    # GrandTotal − TotalPrepaidAmount (BT-113) + RoundingAmount (BT-114).
    # VAT remains due on the full gross_total: a prepaid amount or a rounding
    # only moves the payable balance. The rounding is what makes a paid total
    # reachable when no whole-cent net amount gives it (0.03 € at 20 % VAT).
    def due_amount
      gross_total - prepaid_amount + rounding_amount
    end

    # BT-6 is set and differs from the invoice currency (BT-5), so BR-53 requires
    # the total VAT to also be stated in the VAT accounting currency (BT-111).
    def tax_accounting_currency?
      !tax_currency.nil? && tax_currency != currency
    end

    # Total VAT in the VAT accounting currency (BT-111). Derived from
    # `tax_exchange_rate` when given; nil when there is nothing to convert.
    def tax_total_in_tax_currency
      return nil unless tax_accounting_currency?
      return nil if tax_exchange_rate.nil?

      (tax_total * tax_exchange_rate).round(2, :half_up)
    end

    private

    # Per-category taxable base (BT-116) and VAT (BT-117), adjusted by the
    # document-level allowances and charges that carry the same rate/category
    # (EN 16931 BR-CO-10 through BR-CO-12).
    #
    # BT-117 is derived from the rounded category base, not from the sum of the
    # per-line VAT amounts: BR-S-09 (and its BR-Z/E/AE/K/G/O siblings) require
    # BT-117 = BT-116 × BT-119. Summing rounded line VAT drifts by a cent per
    # few dozen lines and a strict validator rejects the invoice.
    def compute_tax_breakdown(lines, allowances, charges)
      # Grouped on the decimal value: 0.2, "0.20" and BigDecimal("0.20") are one
      # rate, and BR-S-08 wants one breakdown for it.
      key = ->(item) { [ item.vat_rate && BigDecimal(item.vat_rate.to_s), item.category ] }
      grouped_lines      = lines.group_by(&key)
      grouped_allowances = allowances.group_by(&key)
      grouped_charges    = charges.group_by(&key)

      (grouped_lines.keys | grouped_allowances.keys | grouped_charges.keys).map do |k|
        rate_lines      = grouped_lines.fetch(k, [])
        rate_allowances = grouped_allowances.fetch(k, [])
        rate_charges    = grouped_charges.fetch(k, [])
        items           = rate_lines + rate_allowances + rate_charges
        # The rate is handed on as the caller typed it, not as the key.
        rate     = items.first.vat_rate
        category = k.last

        taxable = (sum_of(rate_lines, :net_amount) -
                   sum_of(rate_allowances, :amount) +
                   sum_of(rate_charges, :amount)).round(2, :half_up)
        tax_amt = (taxable * Tax.effective_rate(rate: rate, category: category)).round(2, :half_up)

        reason, reason_code = exemption_for(items)

        Tax.new(rate: rate, taxable_amount: taxable, tax_amount: tax_amt, category: category,
                exemption_reason: reason, exemption_reason_code: reason_code)
      end
    end

    # BT-120 / BT-121 travel with the items; the breakdown adopts the first
    # reason found in the group. Tax falls back to the VATEX default for the
    # category when none is supplied.
    def exemption_for(items)
      [
        items.find { |i| !i.exemption_reason.nil? }&.exemption_reason,
        items.find { |i| !i.exemption_reason_code.nil? }&.exemption_reason_code
      ]
    end

    def sum_of(items, method)
      items.sum(BigDecimal("0"), &method)
    end
  end
end
