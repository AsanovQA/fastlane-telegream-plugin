require 'fastlane/action'
require_relative '../helper/telegram_helper'

module Fastlane
  module Actions
    class TelegramUploadAction < Action
      def self.run(params)
        helper = Helper::TelegramHelper
        method = params[:type].to_s == 'photo' ? 'sendPhoto' : 'sendDocument'
        caption = params[:caption] ? helper.truncate(params[:caption], 1024) : nil

        helper.send_file(
          token: params[:token],
          chat_id: params[:chat_id],
          method: method,
          file_path: params[:file_path],
          caption: caption,
          parse_mode: params[:parse_mode],
          buttons: params[:buttons] || [],
          silent: params[:silent],
          thread_id: params[:thread_id]
        )
      rescue StandardError => e
        raise e if params[:fail_on_error]

        UI.error("Telegram upload failed: #{e.message}")
        nil
      end

      def self.description
        'Upload a file or photo to Telegram with an optional caption'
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
          FastlaneCore::ConfigItem.new(key: :file_path,
                                       description: 'Path to the file to upload',
                                       verify_block: proc { |v| UI.user_error!("file not found: #{v}") unless File.exist?(v.to_s) }),
          FastlaneCore::ConfigItem.new(key: :type,
                                       description: 'Upload type: :document or :photo',
                                       type: Symbol,
                                       default_value: :document),
          FastlaneCore::ConfigItem.new(key: :caption,
                                       description: 'Optional caption (max 1024 chars)',
                                       optional: true),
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
          FastlaneCore::ConfigItem.new(key: :fail_on_error,
                                       description: 'Fail the build if the upload cannot be sent',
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
