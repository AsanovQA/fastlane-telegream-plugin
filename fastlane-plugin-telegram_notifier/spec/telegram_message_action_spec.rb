require 'spec_helper'
require 'cgi'

describe Fastlane::Actions::TelegramMessageAction do
  def run_with(options)
    params = FastlaneCore::Configuration.create(described_class.available_options, options)
    described_class.run(params)
  end

  let(:endpoint) { 'https://api.telegram.org/bot123:ABC/sendMessage' }

  it 'sends the text and returns the message_id' do
    stub = stub_request(:post, endpoint)
           .with { |req| req.body.include?('text=hello') }
           .to_return(body: { ok: true, result: { message_id: 5 } }.to_json)

    result = run_with(token: '123:ABC', chat_id: '99', text: 'hello')

    expect(result).to eq(5)
    expect(stub).to have_been_requested
  end

  it 'escapes the text when escape:true' do
    stub = stub_request(:post, endpoint)
           .with { |req| CGI.unescape(req.body).include?('a &lt;b&gt;') }
           .to_return(body: { ok: true, result: { message_id: 1 } }.to_json)

    run_with(token: '123:ABC', chat_id: '99', text: 'a <b>', escape: true)

    expect(stub).to have_been_requested
  end

  it 'swallows errors when fail_on_error is false' do
    stub_request(:post, endpoint)
      .to_return(body: { ok: false, error_code: 400, description: 'nope' }.to_json)

    result = run_with(token: '123:ABC', chat_id: '99', text: 'hi', fail_on_error: false)

    expect(result).to be_nil
  end
end
