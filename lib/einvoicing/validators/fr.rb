# frozen_string_literal: true

require "bigdecimal"
require "bigdecimal/util"

module Einvoicing
  module Validators
    # French invoice validator.
    # Checks SIREN, SIRET, TVA (VAT) number format and Luhn checksum, plus
    # mandatory invoice fields for French B2B compliance.
    #
    # @example
    #   errors = Einvoicing::Validators::FR.validate(invoice)
    #   errors.empty? # => true if valid
    #
    #   Einvoicing::Validators::FR.validate!(invoice) # raises on failure
    module FR
      SIREN_RE   = /\A\d{9}\z/
      SIRET_RE   = /\A\d{14}\z/
      # FR VAT: "FR" + 2 alphanumeric chars + 9-digit SIREN
      VAT_RE     = /\AFR[A-Z0-9]{2}\d{9}\z/
      INV_NUM_RE = /\A[\w\-\/]{1,35}\z/

      # An invoice to a company in another member state carries that country's
      # VAT number (BT-48), not a French one. Rejecting it broke every
      # intra-Community and reverse-charge invoice.
      EU_VAT_PATTERNS = {
        "AT" => /\AATU\d{8}\z/,                 "BE" => /\ABE[01]\d{9}\z/,
        "BG" => /\ABG\d{9,10}\z/,               "CY" => /\ACY\d{8}[A-Z]\z/,
        "CZ" => /\ACZ\d{8,10}\z/,               "DE" => /\ADE\d{9}\z/,
        "DK" => /\ADK\d{8}\z/,                  "EE" => /\AEE\d{9}\z/,
        "EL" => /\AEL\d{9}\z/,                  "ES" => /\AES[A-Z0-9]\d{7}[A-Z0-9]\z/,
        "FI" => /\AFI\d{8}\z/,                  "FR" => VAT_RE,
        "HR" => /\AHR\d{11}\z/,                 "HU" => /\AHU\d{8}\z/,
        "IE" => /\AIE(\d{7}[A-Z]{1,2}|\d[A-Z0-9+*]\d{5}[A-Z])\z/,
        "IT" => /\AIT\d{11}\z/,                 "LT" => /\ALT(\d{9}|\d{12})\z/,
        "LU" => /\ALU\d{8}\z/,                  "LV" => /\ALV\d{11}\z/,
        "MT" => /\AMT\d{8}\z/,                  "NL" => /\ANL\d{9}B\d{2}\z/,
        "PL" => /\APL\d{10}\z/,                 "PT" => /\APT\d{9}\z/,
        "RO" => /\ARO\d{2,10}\z/,               "SE" => /\ASE\d{12}\z/,
        "SI" => /\ASI\d{8}\z/,                  "SK" => /\ASK\d{10}\z/,
        # Northern Ireland keeps an EU VAT identifier under the Windsor Framework.
        "XI" => /\AXI(\d{9}|\d{12}|(GD|HA)\d{3})\z/
      }.freeze

      # Fallback for non-EU counterparties: 2-letter country prefix + 2 to 15
      # alphanumeric characters. Enough to catch a typo, not a customs ruling.
      NON_EU_VAT_RE = /\A[A-Z]{2}[A-Z0-9]{2,15}\z/

      # France (metropolitan): 20 %, 10 %, 5.5 %, 2.1 %.
      # DOM (Guadeloupe, Martinique, Réunion): 8.5 %, 2.1 %, 1.75 %, 1.05 %.
      # Corsica: 20 %, 13 %, 10 %, 2.1 %, 0.9 %.
      VAT_RATES = [
        "0", "0.009", "0.0105", "0.0175", "0.021",
        "0.055", "0.085", "0.10", "0.13", "0.20"
      ].map { |r| BigDecimal(r) }.freeze
      # IBAN: country code (2 alpha) + 2 check digits + BBAN (11-30 alphanumeric) = 15-34 total
      IBAN_RE    = /\A[A-Z]{2}[0-9]{2}[A-Z0-9]{11,30}\z/
      # BIC: 4 alpha (institution) + 2 alpha (country) + 2 alphanumeric (location) + optional 3 alphanumeric (branch)
      BIC_RE     = /\A[A-Z]{4}[A-Z]{2}[A-Z0-9]{2}([A-Z0-9]{3})?\z/

      # @param invoice [Einvoicing::Invoice]
      # @return [Array<Hash>] list of error hashes ({ field:, error:, message: }); empty if valid
      def self.validate(invoice)
        [
          *validate_invoice_fields(invoice),
          *validate_party(invoice.seller, :seller),
          *validate_party(invoice.buyer,  :buyer),
          *validate_lines(invoice.lines),
          *validate_allowances_charges(invoice.allowances, :allowance),
          *validate_allowances_charges(invoice.charges, :charge),
          *validate_tax_breakdown(invoice.tax_breakdown),
          *validate_tax_currency(invoice)
        ]
      end

      # @raise [Einvoicing::Validators::ValidationError] if invalid
      def self.validate!(invoice)
        errors = validate(invoice)
        raise ValidationError, errors.map { |e| e[:message] }.join("; ") unless errors.empty?

        true
      end

      # Validate a single SIREN number.
      # @param siren [String]
      # @return [Boolean]
      def self.valid_siren?(siren)
        return false unless siren.to_s.match?(SIREN_RE)

        Base.luhn_valid?(siren.to_s)
      end

      # Validate a single SIRET number.
      # @param siret [String]
      # @return [Boolean]
      def self.valid_siret?(siret)
        return false unless siret.to_s.match?(SIRET_RE)

        Base.luhn_valid?(siret.to_s)
      end

      # Validate a VAT number against the format of the country it belongs to.
      # The party's own country wins when known, so a French party still has to
      # carry an FR number; otherwise the number's own prefix decides.
      # @param vat [String] e.g. "FR11123456782", "DE811907980"
      # @param country_code [String, nil] the party's country (BT-40 / BT-55)
      # @return [Boolean]
      def self.valid_vat_number?(vat, country_code: nil)
        str = vat.to_s.gsub(/\s/, "").upcase
        country = country_code.to_s.upcase
        country = str[0, 2].to_s unless EU_VAT_PATTERNS.key?(country)

        pattern = EU_VAT_PATTERNS[country]
        return str.match?(NON_EU_VAT_RE) unless pattern
        return false unless str.match?(pattern)

        country == "FR" ? valid_fr_vat_number?(str) : true
      end

      # A French VAT number carries a check key over its SIREN, so a typo that
      # keeps the shape still has to be caught: FR83552032534 looks right and
      # is not (the key for that SIREN is 27).
      #
      # The official structure is "FR" + 2 characters + 9 digits, and those two
      # characters may be alphanumeric. Only a numeric key comes from the
      # published formula, so an alphanumeric one is checked on its shape and
      # on its SIREN alone — rejecting it would refuse valid invoices.
      # @param vat [String] already stripped and upcased, matching VAT_RE
      # @return [Boolean]
      def self.valid_fr_vat_number?(vat)
        key   = vat[2, 2]
        siren = vat[4, 9]
        return false unless valid_siren?(siren)
        return true unless key.match?(/\A\d{2}\z/)

        key.to_i == (12 + (3 * (siren.to_i % 97))) % 97
      end

      # A known French VAT rate, including the DOM and Corsican rates that the
      # "20 / 10 / 5.5 / 0" shortlist leaves out.
      # @param rate [Numeric] e.g. 0.021
      # @return [Boolean]
      def self.valid_vat_rate?(rate)
        VAT_RATES.include?(BigDecimal(rate.to_s).round(4))
      end

      # Validate an invoice number format (alphanumeric, dashes, slashes, 1-35 chars).
      # @param number [String]
      # @return [Boolean]
      def self.valid_invoice_number?(number)
        number.to_s.match?(INV_NUM_RE)
      end

      # Validate an IBAN (ISO 13616 format + mod-97 checksum).
      # @param iban [String]
      # @return [Boolean]
      def self.valid_iban?(iban)
        str = iban.to_s.gsub(/\s/, "").upcase
        return false unless str.match?(IBAN_RE)

        # Move first 4 chars to end, replace each letter with its numeric value (A=10..Z=35)
        rearranged = str[4..] + str[0..3]
        numeric = rearranged.chars.map { |c| c =~ /[A-Z]/ ? (c.ord - 55).to_s : c }.join
        numeric.to_i % 97 == 1
      end

      # Validate a BIC (ISO 9362) — 8 or 11 chars.
      # @param bic [String]
      # @return [Boolean]
      def self.valid_bic?(bic)
        bic.to_s.match?(BIC_RE)
      end

      # -- Private helpers ---------------------------------------------------

      def self.validate_invoice_fields(invoice)
        errors = [
          Base.presence(invoice.invoice_number, :invoice_number,
                        Einvoicing::I18n.t("errors.invoice.number_missing"),
                        error: :number_missing),
          Base.presence(invoice.issue_date, :issue_date,
                        Einvoicing::I18n.t("errors.invoice.issue_date_missing"),
                        error: :issue_date_missing),
          Base.presence(invoice.currency, :currency,
                        Einvoicing::I18n.t("errors.invoice.currency_missing"),
                        error: :currency_missing)
        ].compact
        unless valid_invoice_number?(invoice.invoice_number.to_s)
          errors << { field: :invoice_number, error: :number_invalid,
                      message: Einvoicing::I18n.t("errors.invoice.number_invalid") }
        end
        if invoice.document_type == :credit_note &&
           invoice.original_invoice_number.to_s.strip.empty?
          errors << { field: :original_invoice_number, error: :original_invoice_number_missing,
                      message: Einvoicing::I18n.t("errors.invoice.original_invoice_number_missing") }
        end
        if invoice.iban && !valid_iban?(invoice.iban)
          errors << { field: :iban, error: :iban_invalid,
                      message: Einvoicing::I18n.t("errors.invoice.iban_invalid") }
        end
        if invoice.bic && !valid_bic?(invoice.bic)
          errors << { field: :bic, error: :bic_invalid,
                      message: Einvoicing::I18n.t("errors.invoice.bic_invalid") }
        end
        if invoice.prepaid_amount.negative?
          errors << { field: :prepaid_amount, error: :prepaid_amount_negative,
                      message: Einvoicing::I18n.t("errors.invoice.prepaid_amount_negative") }
        elsif invoice.prepaid_amount > invoice.gross_total + invoice.rounding_amount
          # With a rounding (BT-114) the prepaid amount may settle the rounded
          # total: 0.03 € paid on a 0.02 € gross total rounded up by 0.01 €.
          errors << { field: :prepaid_amount, error: :prepaid_amount_exceeds_total,
                      message: Einvoicing::I18n.t("errors.invoice.prepaid_amount_exceeds_total") }
        end
        # A rounding absorbs what is left below the smallest unit a payment
        # can be rounded to; the coarsest rounding in use, to a whole unit of
        # the currency, never reaches one. Anything larger changes the price,
        # and belongs in an allowance or a charge (BG-20 / BG-21), which carry
        # their VAT, rather than in an amount outside the VAT base.
        if invoice.rounding_amount.abs >= 1
          errors << { field: :rounding_amount, error: :rounding_amount_out_of_range,
                      message: Einvoicing::I18n.t("errors.invoice.rounding_amount_out_of_range") }
        end
        errors
      end
      private_class_method :validate_invoice_fields

      def self.validate_party(party, role)
        name_field = :"#{role}_name"
        errors = [
          Base.presence(party&.name, name_field,
                        Einvoicing::I18n.t("errors.#{role}.name_missing"),
                        error: :name_missing)
        ].compact
        return errors if party.nil?

        siren = party.siren_number
        if siren && !valid_siren?(siren)
          errors << { field: :"#{role}_siren", error: :siren_invalid,
                      message: Einvoicing::I18n.t("errors.#{role}.siren_invalid") }
        end

        if party.siret && !valid_siret?(party.siret)
          errors << { field: :"#{role}_siret", error: :siret_invalid,
                      message: Einvoicing::I18n.t("errors.#{role}.siret_invalid") }
        end

        if party.vat_number &&
           !valid_vat_number?(party.vat_number, country_code: party.country_code)
          errors << { field: :"#{role}_vat_number", error: :vat_number_invalid,
                      message: Einvoicing::I18n.t("errors.#{role}.vat_number_invalid") }
        end

        errors
      end
      private_class_method :validate_party

      def self.validate_lines(lines)
        if lines.nil? || lines.empty?
          return [ { field: :lines, error: :lines_empty,
                    message: Einvoicing::I18n.t("errors.invoice.lines_empty") } ]
        end

        lines.each_with_index.flat_map do |line, idx|
          n = idx + 1
          [
            (if line.description.to_s.strip.empty?
               { field: :"line_#{n}_description", error: :description_missing,
                 message: Einvoicing::I18n.t("errors.line.description_missing", index: n) }
             end),
            (unless line.quantity.to_f.positive?
               { field: :"line_#{n}_quantity", error: :quantity_invalid,
                 message: Einvoicing::I18n.t("errors.line.quantity_invalid", index: n) }
             end),
            (if line.unit_price.to_f.negative?
               { field: :"line_#{n}_unit_price", error: :unit_price_invalid,
                 message: Einvoicing::I18n.t("errors.line.unit_price_invalid", index: n) }
             end),
            (unless valid_vat_rate?(line.vat_rate)
               { field: :"line_#{n}_vat_rate", error: :vat_rate_invalid,
                 message: Einvoicing::I18n.t("errors.line.vat_rate_invalid", index: n) }
             end)
          ]
        end.compact
      end
      private_class_method :validate_lines

      # Document-level allowances (BG-20) and charges (BG-21). EN 16931 BR-31 /
      # BR-36 require an amount, BR-33 / BR-38 a reason or a reason code.
      def self.validate_allowances_charges(items, kind)
        return [] if items.nil? || items.empty?

        items.each_with_index.flat_map do |item, idx|
          n = idx + 1
          [
            (if item.amount.negative?
               { field: :"#{kind}_#{n}_amount", error: :amount_invalid,
                 message: Einvoicing::I18n.t("errors.#{kind}.amount_invalid", index: n) }
             end),
            (if item.reason.to_s.strip.empty? && item.reason_code.to_s.strip.empty?
               { field: :"#{kind}_#{n}_reason", error: :reason_missing,
                 message: Einvoicing::I18n.t("errors.#{kind}.reason_missing", index: n) }
             end),
            (unless valid_vat_rate?(item.vat_rate)
               { field: :"#{kind}_#{n}_vat_rate", error: :vat_rate_invalid,
                 message: Einvoicing::I18n.t("errors.#{kind}.vat_rate_invalid", index: n) }
             end)
          ]
        end.compact
      end
      private_class_method :validate_allowances_charges

      # BR-E-10 / BR-AE-10 / BR-IC-10 / BR-G-10 / BR-O-10: an exempt, reverse
      # charge, intra-Community, export or out-of-scope breakdown line must
      # state why no VAT is charged (BT-120 or BT-121).
      def self.validate_tax_breakdown(breakdown)
        return [] if breakdown.nil? || breakdown.empty?

        breakdown.each_with_index.filter_map do |tax, idx|
          next unless tax.exemption_required?
          next unless tax.exemption_reason.to_s.strip.empty? &&
                      tax.exemption_reason_code.to_s.strip.empty?

          { field: :"tax_#{idx + 1}_exemption_reason", error: :exemption_reason_missing,
            message: Einvoicing::I18n.t("errors.tax.exemption_reason_missing",
                                        category: tax.category_code) }
        end
      end
      private_class_method :validate_tax_breakdown

      # BR-53: once a VAT accounting currency (BT-6) is declared, the VAT total
      # has to be restated in it (BT-111).
      def self.validate_tax_currency(invoice)
        return [] unless invoice.tax_accounting_currency?
        return [] unless invoice.tax_total_in_tax_currency.nil?

        [ { field: :tax_exchange_rate, error: :tax_exchange_rate_missing,
            message: Einvoicing::I18n.t("errors.invoice.tax_exchange_rate_missing") } ]
      end
      private_class_method :validate_tax_currency
    end
  end
end
