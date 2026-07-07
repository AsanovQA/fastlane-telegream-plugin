$LOAD_PATH.unshift(File.expand_path('../lib', __dir__))

require 'fastlane'
require 'webmock/rspec'
require 'fastlane/plugin/telegram_notifier'

WebMock.disable_net_connect!

RSpec.configure do |config|
  config.expect_with(:rspec) { |c| c.syntax = :expect }
end
