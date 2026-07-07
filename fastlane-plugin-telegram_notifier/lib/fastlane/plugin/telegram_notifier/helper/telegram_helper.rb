require 'fastlane_core/ui/ui'
require 'net/http'
require 'uri'
require 'json'

module Fastlane
  module Helper
    class TelegramHelper
      MARKDOWN_V2_SPECIALS = /[_*\[\]()~`>#+\-=|{}.!\\]/.freeze

      def self.escape(text, parse_mode)
        text = text.to_s
        case parse_mode.to_s.downcase
        when 'markdownv2'
          text.gsub(MARKDOWN_V2_SPECIALS) { |char| "\\#{char}" }
        when 'html'
          text.gsub('&', '&amp;').gsub('<', '&lt;').gsub('>', '&gt;')
        else
          text
        end
      end
    end
  end
end
