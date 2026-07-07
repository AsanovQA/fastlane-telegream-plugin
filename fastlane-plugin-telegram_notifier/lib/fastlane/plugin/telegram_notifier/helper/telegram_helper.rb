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

      def self.build_keyboard(buttons)
        return nil if buttons.nil? || buttons.empty?

        row = buttons.map do |button|
          { text: button[:text] || button['text'], url: button[:url] || button['url'] }
        end
        { inline_keyboard: [row] }
      end

      def self.truncate(text, limit)
        text = text.to_s
        return text if text.length <= limit

        text[0, limit - 1] + "…"
      end

      def self.ci_context
        return nil unless ENV['GITLAB_CI'] || ENV['CI_PROJECT_PATH']

        {
          branch: ENV['CI_COMMIT_REF_NAME'],
          commit_sha: ENV['CI_COMMIT_SHORT_SHA'],
          commit_msg: ENV['CI_COMMIT_TITLE'],
          pipeline_url: ENV['CI_PIPELINE_URL'],
          job_url: ENV['CI_JOB_URL'],
          project: ENV['CI_PROJECT_PATH'],
          author: ENV['GITLAB_USER_NAME']
        }
      end
    end
  end
end
