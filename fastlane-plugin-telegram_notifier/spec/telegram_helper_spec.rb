require 'spec_helper'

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
end
