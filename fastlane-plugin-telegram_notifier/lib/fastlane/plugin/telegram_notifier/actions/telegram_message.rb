require 'fastlane/action'
require_relative '../helper/telegram_helper'

module Fastlane
  module Actions
    class TelegramMessageAction < Action
      def self.run(params)
        helper = Helper::TelegramHelper
        text = params[:text]
        text = helper.escape(text, params[:parse_mode]) if params[:escape]
        text = helper.truncate(text, 4096)

        helper.send_message(
          token: params[:token],
          chat_id: params[:chat_id],
          text: text,
          parse_mode: params[:parse_mode],
          buttons: params[:buttons] || [],
          silent: params[:silent],
          thread_id: params[:thread_id],
          disable_preview: params[:disable_preview]
        )
      rescue StandardError => e
        raise e if params[:fail_on_error]

        UI.error("Telegram notification failed: #{e.message}")
        nil
      end

      def self.description
        'Send a text message to Telegram'
      end

      def self.authors
        ['Timur Asanov']
      end

      def self.return_value
        'The message_id of the sent Telegram message'
      end

      def self.available_options
        [
          FastlaneCore::ConfigItem.new(key: :token,
                                       env_name: 'TELEGRAM_BOT_TOKEN',
                                       description: 'Telegram bot token',
                                       sensitive: true,
                                       verify_block: proc { |v| UI.user_error!('token is required') if v.to_s.empty? }),
          FastlaneCore::ConfigItem.new(key: :chat_id,
                                       env_name: 'TELEGRAM_CHAT_ID',
                                       description: 'Target chat id',
                                       verify_block: proc { |v| UI.user_error!('chat_id is required') if v.to_s.empty? }),
          FastlaneCore::ConfigItem.new(key: :text,
                                       description: 'Message text',
                                       verify_block: proc { |v| UI.user_error!('text is required') if v.to_s.empty? }),
          FastlaneCore::ConfigItem.new(key: :parse_mode,
                                       description: 'HTML or MarkdownV2',
                                       default_value: 'HTML'),
          FastlaneCore::ConfigItem.new(key: :buttons,
                                       description: 'Array of { text:, url: } inline buttons',
                                       type: Array,
                                       default_value: []),
          FastlaneCore::ConfigItem.new(key: :silent,
                                       description: 'Send without sound',
                                       type: Boolean,
                                       default_value: false),
          FastlaneCore::ConfigItem.new(key: :thread_id,
                                       env_name: 'TELEGRAM_THREAD_ID',
                                       description: 'Supergroup topic (message thread) id',
                                       optional: true),
          FastlaneCore::ConfigItem.new(key: :disable_preview,
                                       description: 'Disable link preview',
                                       type: Boolean,
                                       default_value: true),
          FastlaneCore::ConfigItem.new(key: :escape,
                                       description: 'Escape text for the chosen parse_mode',
                                       type: Boolean,
                                       default_value: false),
          FastlaneCore::ConfigItem.new(key: :fail_on_error,
                                       description: 'Fail the build if the notification cannot be sent',
                                       type: Boolean,
                                       default_value: true)
        ]
      end

      def self.is_supported?(_platform)
        true
      end
    end
  end
end
