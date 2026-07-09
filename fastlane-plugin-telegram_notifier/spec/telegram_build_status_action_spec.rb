require 'spec_helper'
require 'cgi'

describe Fastlane::Actions::TelegramBuildStatusAction do
  def run_with(options)
    params = FastlaneCore::Configuration.create(described_class.available_options, options)
    described_class.run(params)
  end

  let(:endpoint) { 'https://api.telegram.org/bot123:ABC/sendMessage' }

  before do
    stub_const('ENV', {
      'GITLAB_CI'           => 'true',
      'CI_COMMIT_REF_NAME'  => 'main',
      'CI_COMMIT_SHORT_SHA' => 'a1b2c3d',
      'CI_COMMIT_TITLE'     => 'Fix crash',
      'CI_PIPELINE_URL'     => 'https://gitlab/pipe/1',
      'CI_JOB_URL'          => 'https://gitlab/job/2',
      'CI_PROJECT_PATH'     => 'group/app',
      'GITLAB_USER_NAME'    => 'Timur'
    })
  end

  it 'renders a success message with pipeline buttons, sent silently' do
    stub = stub_request(:post, endpoint)
           .with do |req|
             body = CGI.unescape(req.body)
             body.include?('✅ <b>iOS Release</b> — success') &&
               body.include?('<b>Branch:</b> main (a1b2c3d)') &&
               body.include?('🔧 Pipeline') &&
               body.include?('disable_notification=true')
           end
           .to_return(body: { ok: true, result: { message_id: 3 } }.to_json)

    result = run_with(token: '123:ABC', chat_id: '99', status: :success, title: 'iOS Release')

    expect(result).to eq(3)
    expect(stub).to have_been_requested
  end

  it 'marks failures with ❌ and sends with sound' do
    stub = stub_request(:post, endpoint)
           .with do |req|
             body = CGI.unescape(req.body)
             body.include?('❌ <b>Build</b> — failure') && body.include?('disable_notification=false')
           end
           .to_return(body: { ok: true, result: { message_id: 4 } }.to_json)

    run_with(token: '123:ABC', chat_id: '99', status: :failure)

    expect(stub).to have_been_requested
  end

  context 'outside GitLab CI' do
    it 'sends a plain message with no pipeline/job buttons' do
      stub_const('ENV', {})

      stub = stub_request(:post, endpoint)
             .with do |req|
               body = CGI.unescape(req.body)
               body.include?('✅ <b>Local</b> — success') && !body.include?('reply_markup')
             end
             .to_return(body: { ok: true, result: { message_id: 5 } }.to_json)

      expect do
        run_with(token: '123:ABC', chat_id: '99', status: :success, title: 'Local')
      end.not_to raise_error

      expect(stub).to have_been_requested
    end
  end
end
