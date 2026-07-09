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

      API_BASE = 'https://api.telegram.org'.freeze

      def self.send_message(token:, chat_id:, text:, parse_mode: 'HTML', buttons: [],
                            silent: false, thread_id: nil, disable_preview: true)
        body = {
          chat_id: chat_id,
          text: text,
          parse_mode: parse_mode,
          disable_notification: silent,
          link_preview_options: { is_disabled: disable_preview }.to_json
        }
        body[:message_thread_id] = thread_id if thread_id
        keyboard = build_keyboard(buttons)
        body[:reply_markup] = keyboard.to_json if keyboard

        request(token, 'sendMessage', body)
      end

      def self.request(token, api_method, body)
        uri = URI("#{API_BASE}/bot#{token}/#{api_method}")
        http = Net::HTTP.new(uri.host, uri.port)
        http.use_ssl = true
        http.open_timeout = 15
        http.read_timeout = 30

        req = Net::HTTP::Post.new(uri)
        req.set_form_data(body)
        parse_response(http.request(req).body)
      end

      def self.send_file(token:, chat_id:, method:, file_path:, caption: nil,
                         parse_mode: 'HTML', buttons: [], silent: false, thread_id: nil)
        field = method == 'sendPhoto' ? 'photo' : 'document'
        uri = URI("#{API_BASE}/bot#{token}/#{method}")
        http = Net::HTTP.new(uri.host, uri.port)
        http.use_ssl = true
        http.open_timeout = 15
        http.read_timeout = 60

        file = File.open(file_path)
        begin
          form = [['chat_id', chat_id.to_s], [field, file]]
          if caption
            form << ['caption', caption]
            form << ['parse_mode', parse_mode]
          end
          form << ['disable_notification', silent.to_s]
          form << ['message_thread_id', thread_id.to_s] if thread_id
          keyboard = build_keyboard(buttons)
          form << ['reply_markup', keyboard.to_json] if keyboard

          req = Net::HTTP::Post.new(uri)
          req.set_form(form, 'multipart/form-data')
          parse_response(http.request(req).body)
        ensure
          file.close
        end
      end

      def self.parse_response(raw)
        data = JSON.parse(raw.to_s)
        unless data['ok']
          UI.user_error!("Telegram API error #{data['error_code']}: #{data['description']}")
        end
        data.dig('result', 'message_id')
      end
      private_class_method :parse_response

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
