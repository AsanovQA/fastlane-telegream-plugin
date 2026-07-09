require 'fastlane/action'
require_relative '../helper/telegram_helper'

module Fastlane
  module Actions
    class TelegramBuildStatusAction < Action
      def self.run(params)
        helper = Helper::TelegramHelper
        ctx = helper.ci_context
        success = params[:status].to_s == 'success'

        text = render_text(helper, ctx, success, params)
        buttons = render_buttons(ctx)
        silent = success

        if params[:file_path]
          helper.send_file(
            token: params[:token], chat_id: params[:chat_id],
            method: 'sendDocument', file_path: params[:file_path],
            caption: helper.truncate(text, 1024), parse_mode: 'HTML',
            buttons: buttons, silent: silent, thread_id: params[:thread_id]
          )
        else
          helper.send_message(
            token: params[:token], chat_id: params[:chat_id],
            text: helper.truncate(text, 4096), parse_mode: 'HTML',
            buttons: buttons, silent: silent, thread_id: params[:thread_id]
          )
        end
      rescue StandardError => e
        raise e if params[:fail_on_error]

        UI.error("Telegram build status failed: #{e.message}")
        nil
      end

      def self.render_text(helper, ctx, success, params)
        emoji = success ? '✅' : '❌'
        title = helper.escape(params[:title], 'HTML')
        lines = ["#{emoji} <b>#{title}</b> — #{success ? 'success' : 'failure'}", '']

        if ctx
          lines << "<b>Project:</b> #{helper.escape(ctx[:project], 'HTML')}" if ctx[:project]
          if ctx[:branch]
            sha = ctx[:commit_sha] ? " (#{helper.escape(ctx[:commit_sha], 'HTML')})" : ''
            lines << "<b>Branch:</b> #{helper.escape(ctx[:branch], 'HTML')}#{sha}"
          end
          lines << "<b>Commit:</b> #{helper.escape(ctx[:commit_msg], 'HTML')}" if ctx[:commit_msg]
          lines << "<b>By:</b> #{helper.escape(ctx[:author], 'HTML')}" if ctx[:author]
        end

        if params[:text]
          lines << ''
          lines << helper.escape(params[:text], 'HTML')
        end

        lines.join("\n")
      end

      def self.render_buttons(ctx)
        return [] unless ctx

        buttons = []
        buttons << { text: '🔧 Pipeline', url: ctx[:pipeline_url] } if ctx[:pipeline_url]
        buttons << { text: '📦 Job', url: ctx[:job_url] } if ctx[:job_url]
        buttons
      end

      def self.description
        'Send a success/failure build-status message with GitLab CI context'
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
          FastlaneCore::ConfigItem.new(key: :status,
                                       description: 'Build status: :success or :failure',
                                       type: Symbol,
                                       verify_block: proc { |v| UI.user_error!('status must be :success or :failure') unless %w[success failure].include?(v.to_s) }),
          FastlaneCore::ConfigItem.new(key: :title,
                                       description: 'Message title',
                                       default_value: 'Build'),
          FastlaneCore::ConfigItem.new(key: :text,
                                       description: 'Optional extra lines appended to the message',
                                       optional: true),
          FastlaneCore::ConfigItem.new(key: :file_path,
                                       description: 'Optional artifact to attach (sent as a document)',
                                       optional: true,
                                       verify_block: proc { |v| UI.user_error!("file not found: #{v}") if v && !File.exist?(v.to_s) }),
          FastlaneCore::ConfigItem.new(key: :thread_id,
                                       env_name: 'TELEGRAM_THREAD_ID',
                                       description: 'Supergroup topic (message thread) id',
                                       optional: true),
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
