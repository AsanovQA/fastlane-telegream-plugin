lib = File.expand_path('lib', __dir__)
$LOAD_PATH.unshift(lib) unless $LOAD_PATH.include?(lib)
require 'fastlane/plugin/telegram_notifier/version'

Gem::Specification.new do |spec|
  spec.name          = 'fastlane-plugin-telegram_notifier'
  spec.version       = Fastlane::TelegramNotifier::VERSION
  spec.author        = 'Timur Asanov'
  spec.email         = 'timurasanov7989@gmail.com'
  spec.summary       = 'Send Telegram notifications from fastlane: text, files, and build-status templates'
  spec.homepage      = 'https://github.com/timurasanov/fastlane-plugin-telegram_notifier'
  spec.license       = 'MIT'

  spec.files         = Dir['lib/**/*'] + %w[README.md LICENSE]
  spec.require_paths = ['lib']
  spec.required_ruby_version = '>= 2.6'

  spec.add_development_dependency 'bundler'
  spec.add_development_dependency 'rspec'
  spec.add_development_dependency 'webmock'
  spec.add_development_dependency 'rubocop'
  spec.add_development_dependency 'fastlane', '>= 2.150.1'
end
