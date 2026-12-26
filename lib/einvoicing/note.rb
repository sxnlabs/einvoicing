# frozen_string_literal: true

module Einvoicing
  # Invoice note (BG-1): free text (BT-22) with an optional subject code
  # (BT-21) from UNTDID 4451, such as "ABU" for a retention of guarantee or
  # "PMT" for the fixed recovery fee.
  #
  # @example
  #   Einvoicing::Note.new(content: "Retenue de garantie de 5 %", subject_code: "ABU")
  Note = Data.define(:content, :subject_code) do
    def initialize(content:, subject_code: nil)
      super
    end

    # A note with nothing to say is left out of every document.
    def blank?
      content.to_s.strip.empty?
    end
  end
end
