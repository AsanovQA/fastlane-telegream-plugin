require 'spec_helper'
require 'tmpdir'

describe Fastlane::Helper::TelegramHelper do
  describe '.escape' do
    it 'escapes HTML special chars, ampersand first' do
      expect(described_class.escape('a & b <c> "d"', 'HTML'))
        .to eq('a &amp; b &lt;c&gt; "d"')
    end

    it 'escapes MarkdownV2 reserved chars' do
      expect(described_class.escape('a_b.c!', 'MarkdownV2'))
        .to eq('a\\_b\\.c\\!')
    end

    it 'passes through unknown parse modes' do
      expect(described_class.escape('a_b', 'Markdown')).to eq('a_b')
    end

    it 'treats nil as empty string' do
      expect(described_class.escape(nil, 'HTML')).to eq('')
    end
  end

  describe '.build_keyboard' do
    it 'returns nil for empty input' do
      expect(described_class.build_keyboard([])).to be_nil
      expect(described_class.build_keyboard(nil)).to be_nil
    end

    it 'builds a single-row inline keyboard from symbol keys' do
      result = described_class.build_keyboard([{ text: 'Pipeline', url: 'https://ci' }])
      expect(result).to eq(inline_keyboard: [[{ text: 'Pipeline', url: 'https://ci' }]])
    end

    it 'accepts string keys' do
      result = described_class.build_keyboard([{ 'text' => 'Job', 'url' => 'https://job' }])
      expect(result).to eq(inline_keyboard: [[{ text: 'Job', url: 'https://job' }]])
    end
  end

  describe '.truncate' do
    it 'leaves short text unchanged' do
      expect(described_class.truncate('hello', 10)).to eq('hello')
    end

    it 'truncates long text with an ellipsis' do
      expect(described_class.truncate('abcdef', 4)).to eq('abc…')
    end

    it 'treats nil as empty string' do
      expect(described_class.truncate(nil, 5)).to eq('')
    end

    it 'produces a string of exactly `limit` characters when input exceeds the limit' do
      text = 'a' * 5000
      expect(described_class.truncate(text, 4096).length).to eq(4096)
    end
  end

  describe '.ci_context' do
    it 'returns nil outside GitLab CI' do
      stub_const('ENV', {})
      expect(described_class.ci_context).to be_nil
    end

    it 'maps GitLab env vars to a context hash' do
      stub_const('ENV', {
        'GITLAB_CI'            => 'true',
        'CI_COMMIT_REF_NAME'   => 'release/1.2.0',
        'CI_COMMIT_SHORT_SHA'  => 'a1b2c3d',
        'CI_COMMIT_TITLE'      => 'Fix crash on launch',
        'CI_PIPELINE_URL'      => 'https://gitlab/pipe/1',
        'CI_JOB_URL'           => 'https://gitlab/job/2',
        'CI_PROJECT_PATH'      => 'group/app',
        'GITLAB_USER_NAME'     => 'Timur'
      })

      expect(described_class.ci_context).to eq(
        branch: 'release/1.2.0',
        commit_sha: 'a1b2c3d',
        commit_msg: 'Fix crash on launch',
        pipeline_url: 'https://gitlab/pipe/1',
        job_url: 'https://gitlab/job/2',
        project: 'group/app',
        author: 'Timur'
      )
    end
  end

  describe '.send_message' do
    let(:endpoint) { 'https://api.telegram.org/bot123:ABC/sendMessage' }

    it 'posts text and returns the message_id' do
      stub = stub_request(:post, endpoint)
             .to_return(body: { ok: true, result: { message_id: 42 } }.to_json)

      result = described_class.send_message(token: '123:ABC', chat_id: '99', text: 'hi')

      expect(result).to eq(42)
      expect(stub).to have_been_requested
    end

    it 'includes reply_markup when buttons are given' do
      stub = stub_request(:post, endpoint)
             .with { |req| req.body.include?('reply_markup') && req.body.include?('inline_keyboard') }
             .to_return(body: { ok: true, result: { message_id: 1 } }.to_json)

      described_class.send_message(
        token: '123:ABC', chat_id: '99', text: 'hi',
        buttons: [{ text: 'Pipeline', url: 'https://ci' }]
      )

      expect(stub).to have_been_requested
    end

    it 'raises a fastlane error when the API returns ok:false' do
      stub_request(:post, endpoint)
        .to_return(body: { ok: false, error_code: 400, description: 'Bad Request: chat not found' }.to_json)

      expect do
        described_class.send_message(token: '123:ABC', chat_id: '99', text: 'hi')
      end.to raise_error(FastlaneCore::Interface::FastlaneError, /400.*chat not found/)
    end
  end

  describe '.send_file' do
    let(:endpoint) { 'https://api.telegram.org/bot123:ABC/sendDocument' }
    let(:tmp) do
      path = File.join(Dir.tmpdir, 'artifact.txt')
      File.write(path, 'build output')
      path
    end

    it 'uploads a document via multipart and returns the message_id' do
      stub = stub_request(:post, endpoint)
             .with(headers: { 'Content-Type' => %r{multipart/form-data} })
             .to_return(body: { ok: true, result: { message_id: 7 } }.to_json)

      result = described_class.send_file(
        token: '123:ABC', chat_id: '99', method: 'sendDocument',
        file_path: tmp, caption: 'done'
      )

      expect(result).to eq(7)
      expect(stub).to have_been_requested
    end
  end
end
