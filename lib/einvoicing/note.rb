# frozen_string_literal: true

module Einvoicing
  # Invoice note (BG-1): free text (BT-22) with an optional subject code
  # (BT-21) from UNTDID 4451, such as "ABU" for a retention of guarantee or
  # "PMT" for the fixed recovery fee.
  #
  # @example
  #   Einvoicing::Note.new(content: "Retenue de garantie de 5 %", subject_code: "ABU")
  Note = Data.define(:content, :subject_code) do
    # A blank code, as a blank form field leaves it, means no code: "" is in
    # no UNTDID 4451 list (BR-CL-08), and CII would write it as an empty
    # ram:SubjectCode.
    def initialize(content:, subject_code: nil)
      subject_code = nil if subject_code.to_s.strip.empty?
      super
    end

    # A note with nothing to say is left out of every document.
    def blank?
      content.to_s.strip.empty?
    end
  end
end
