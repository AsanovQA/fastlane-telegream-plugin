require 'fastlane/plugin/telegram_notifier/version'

module Fastlane
  module TelegramNotifier
    def self.all_classes
      Dir[File.expand_path('**/{actions,helper}/*.rb', File.dirname(__FILE__))]
    end
  end
end

Fastlane::TelegramNotifier.all_classes.each { |current| require current }
