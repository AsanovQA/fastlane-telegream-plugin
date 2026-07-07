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
end
