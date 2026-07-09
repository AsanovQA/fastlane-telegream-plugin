require 'spec_helper'

describe 'telegram_notifier plugin' do
  it 'registers all three actions' do
    expect(defined?(Fastlane::Actions::TelegramMessageAction)).to be_truthy
    expect(defined?(Fastlane::Actions::TelegramUploadAction)).to be_truthy
    expect(defined?(Fastlane::Actions::TelegramBuildStatusAction)).to be_truthy
  end

  it 'exposes a version' do
    expect(Fastlane::TelegramNotifier::VERSION).to match(/\d+\.\d+\.\d+/)
  end
end
