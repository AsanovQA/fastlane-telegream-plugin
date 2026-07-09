require 'spec_helper'
require 'tmpdir'

describe Fastlane::Actions::TelegramUploadAction do
  def run_with(options)
    params = FastlaneCore::Configuration.create(described_class.available_options, options)
    described_class.run(params)
  end

  let(:file) do
    path = File.join(Dir.tmpdir, 'app.apk')
    File.write(path, 'binary')
    path
  end

  it 'uploads a document and returns the message_id' do
    stub = stub_request(:post, 'https://api.telegram.org/bot123:ABC/sendDocument')
           .to_return(body: { ok: true, result: { message_id: 8 } }.to_json)

    result = run_with(token: '123:ABC', chat_id: '99', file_path: file, caption: 'build')

    expect(result).to eq(8)
    expect(stub).to have_been_requested
  end

  it 'uses sendPhoto when type is :photo' do
    stub = stub_request(:post, 'https://api.telegram.org/bot123:ABC/sendPhoto')
           .to_return(body: { ok: true, result: { message_id: 9 } }.to_json)

    run_with(token: '123:ABC', chat_id: '99', file_path: file, type: :photo)

    expect(stub).to have_been_requested
  end

  it 'raises when the file is missing' do
    expect do
      run_with(token: '123:ABC', chat_id: '99', file_path: '/no/such/file')
    end.to raise_error(FastlaneCore::Interface::FastlaneError)
  end
end
