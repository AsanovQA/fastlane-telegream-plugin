# fastlane-plugin-telegram_notifier Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a public fastlane plugin gem that sends Telegram notifications (text, files/photos, and success/failure build-status templates) from CI, replacing an existing curl/bash setup.

**Architecture:** Standard fastlane plugin layout. Three thin actions (`telegram_message`, `telegram_upload`, `telegram_build_status`) delegate all logic to one shared `Helper::TelegramHelper` that talks to the Telegram Bot API, escapes text, builds inline keyboards, and reads GitLab CI env vars.

**Tech Stack:** Ruby (stdlib `net/http`, `json`), fastlane action DSL, RSpec + WebMock for tests. No runtime dependencies beyond stdlib and fastlane itself.

## Global Constraints

- Ruby `>= 2.6` (system Ruby is 2.6.10).
- Runtime code uses **only stdlib** (`net/http`, `json`, `uri`) — no external runtime gems.
- `fastlane` is a **development** dependency only (never a runtime dependency — fastlane plugin rule).
- Default `parse_mode` is `HTML`.
- Telegram limits copied verbatim: message `text` ≤ **4096** chars, `caption` ≤ **1024** chars.
- `token` and `chat_id` are never logged; `token` ConfigItems are `sensitive: true`.
- Gem name: `fastlane-plugin-telegram_notifier`. Ruby namespace: `Fastlane::TelegramNotifier`.
- Author `Timur Asanov`, email `timurasanov7989@gmail.com`, license MIT.

## File Structure

```
fastlane-plugin-telegram_notifier.gemspec
Gemfile
.rspec
LICENSE
README.md
lib/fastlane/plugin/telegram_notifier.rb                     # loader
lib/fastlane/plugin/telegram_notifier/version.rb
lib/fastlane/plugin/telegram_notifier/helper/telegram_helper.rb
lib/fastlane/plugin/telegram_notifier/actions/telegram_message.rb
lib/fastlane/plugin/telegram_notifier/actions/telegram_upload.rb
lib/fastlane/plugin/telegram_notifier/actions/telegram_build_status.rb
spec/spec_helper.rb
spec/telegram_helper_spec.rb
spec/telegram_message_action_spec.rb
spec/telegram_upload_action_spec.rb
spec/telegram_build_status_action_spec.rb
```

All commands run from the plugin root `fastlane-plugin-telegram_notifier/` unless noted.

---

### Task 1: Scaffold the gem

**Files:**
- Create: `fastlane-plugin-telegram_notifier/lib/fastlane/plugin/telegram_notifier/version.rb`
- Create: `fastlane-plugin-telegram_notifier/lib/fastlane/plugin/telegram_notifier.rb`
- Create: `fastlane-plugin-telegram_notifier/fastlane-plugin-telegram_notifier.gemspec`
- Create: `fastlane-plugin-telegram_notifier/Gemfile`
- Create: `fastlane-plugin-telegram_notifier/.rspec`
- Create: `fastlane-plugin-telegram_notifier/LICENSE`
- Create: `fastlane-plugin-telegram_notifier/spec/spec_helper.rb`

**Interfaces:**
- Produces: constant `Fastlane::TelegramNotifier::VERSION` (String). Loader `require 'fastlane/plugin/telegram_notifier'` loads all actions + helpers. `spec_helper` requires the plugin and `webmock/rspec`.

- [ ] **Step 1: Create `version.rb`**

```ruby
module Fastlane
  module TelegramNotifier
    VERSION = "0.1.0"
  end
end
```

- [ ] **Step 2: Create the loader `telegram_notifier.rb`**

```ruby
require 'fastlane/plugin/telegram_notifier/version'

module Fastlane
  module TelegramNotifier
    def self.all_classes
      Dir[File.expand_path('**/{actions,helper}/*.rb', File.dirname(__FILE__))]
    end
  end
end

Fastlane::TelegramNotifier.all_classes.each { |current| require current }
```

- [ ] **Step 3: Create the gemspec**

```ruby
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
```

- [ ] **Step 4: Create `Gemfile`, `.rspec`, `LICENSE`**

`Gemfile`:
```ruby
source 'https://rubygems.org'
gemspec
```

`.rspec`:
```
--require spec_helper
--color
```

`LICENSE` (MIT — fill year 2026, holder "Timur Asanov"):
```
MIT License

Copyright (c) 2026 Timur Asanov

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

- [ ] **Step 5: Create `spec/spec_helper.rb`**

```ruby
$LOAD_PATH.unshift(File.expand_path('../lib', __dir__))

require 'fastlane'
require 'webmock/rspec'
require 'fastlane/plugin/telegram_notifier'

WebMock.disable_net_connect!

RSpec.configure do |config|
  config.expect_with(:rspec) { |c| c.syntax = :expect }
end
```

- [ ] **Step 6: Install and run the empty suite**

Run: `cd fastlane-plugin-telegram_notifier && bundle install && bundle exec rspec`
Expected: bundle installs; rspec reports `0 examples, 0 failures`.

- [ ] **Step 7: Commit**

```bash
git add fastlane-plugin-telegram_notifier
git commit -m "chore: scaffold fastlane-plugin-telegram_notifier gem"
```

---

### Task 2: Helper — `escape`

**Files:**
- Create: `fastlane-plugin-telegram_notifier/lib/fastlane/plugin/telegram_notifier/helper/telegram_helper.rb`
- Test: `fastlane-plugin-telegram_notifier/spec/telegram_helper_spec.rb`

**Interfaces:**
- Produces: `Fastlane::Helper::TelegramHelper.escape(text, parse_mode) -> String`. For `'MarkdownV2'` prefixes each of `_*[]()~\`>#+-=|{}.!\` with `\`. For `'HTML'` replaces `&`→`&amp;`, `<`→`&lt;`, `>`→`&gt;` (ampersand first). Any other mode returns the text unchanged. `nil` text is treated as `""`.

- [ ] **Step 1: Write the failing test**

```ruby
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
```

- [ ] **Step 2: Run test to verify it fails**

Run: `bundle exec rspec spec/telegram_helper_spec.rb -e escape`
Expected: FAIL — `uninitialized constant Fastlane::Helper::TelegramHelper`.

- [ ] **Step 3: Create the helper with `escape`**

```ruby
require 'fastlane_core/ui/ui'
require 'net/http'
require 'uri'
require 'json'

module Fastlane
  module Helper
    class TelegramHelper
      MARKDOWN_V2_SPECIALS = /[_*\[\]()~`>#+\-=|{}.!\\]/.freeze

      def self.escape(text, parse_mode)
        text = text.to_s
        case parse_mode.to_s.downcase
        when 'markdownv2'
          text.gsub(MARKDOWN_V2_SPECIALS) { |char| "\\#{char}" }
        when 'html'
          text.gsub('&', '&amp;').gsub('<', '&lt;').gsub('>', '&gt;')
        else
          text
        end
      end
    end
  end
end
```

- [ ] **Step 4: Run test to verify it passes**

Run: `bundle exec rspec spec/telegram_helper_spec.rb -e escape`
Expected: 4 examples, 0 failures.

- [ ] **Step 5: Commit**

```bash
git add lib/fastlane/plugin/telegram_notifier/helper/telegram_helper.rb spec/telegram_helper_spec.rb
git commit -m "feat: add TelegramHelper.escape for HTML and MarkdownV2"
```

---

### Task 3: Helper — `build_keyboard` and `truncate`

**Files:**
- Modify: `fastlane-plugin-telegram_notifier/lib/fastlane/plugin/telegram_notifier/helper/telegram_helper.rb`
- Test: `fastlane-plugin-telegram_notifier/spec/telegram_helper_spec.rb`

**Interfaces:**
- Produces: `build_keyboard(buttons) -> Hash | nil`. `buttons` is an Array of `{text:, url:}` (symbol or string keys). Returns `{ inline_keyboard: [[{ text:, url: }, ...]] }` — a single row — or `nil` when `buttons` is nil/empty.
- Produces: `truncate(text, limit) -> String`. Returns text unchanged when `text.length <= limit`; otherwise the first `limit - 1` chars plus `"…"`. `nil` text is treated as `""`.

- [ ] **Step 1: Write the failing tests**

Append inside the `describe Fastlane::Helper::TelegramHelper do` block:

```ruby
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
```

- [ ] **Step 2: Run to verify they fail**

Run: `bundle exec rspec spec/telegram_helper_spec.rb -e build_keyboard -e truncate`
Expected: FAIL — `undefined method 'build_keyboard'` / `'truncate'`.

- [ ] **Step 3: Add the two methods**

Insert into `class TelegramHelper`, after `escape`:

```ruby
      def self.build_keyboard(buttons)
        return nil if buttons.nil? || buttons.empty?

        row = buttons.map do |button|
          { text: button[:text] || button['text'], url: button[:url] || button['url'] }
        end
        { inline_keyboard: [row] }
      end

      def self.truncate(text, limit)
        text = text.to_s
        return text if text.length <= limit

        text[0, limit - 1] + "…"
      end
```

- [ ] **Step 4: Run to verify they pass**

Run: `bundle exec rspec spec/telegram_helper_spec.rb -e build_keyboard -e truncate`
Expected: 6 examples, 0 failures.

- [ ] **Step 5: Commit**

```bash
git add lib/fastlane/plugin/telegram_notifier/helper/telegram_helper.rb spec/telegram_helper_spec.rb
git commit -m "feat: add TelegramHelper.build_keyboard and truncate"
```

---

### Task 4: Helper — `ci_context`

**Files:**
- Modify: `fastlane-plugin-telegram_notifier/lib/fastlane/plugin/telegram_notifier/helper/telegram_helper.rb`
- Test: `fastlane-plugin-telegram_notifier/spec/telegram_helper_spec.rb`

**Interfaces:**
- Produces: `ci_context -> Hash | nil`. Returns `nil` unless `ENV['GITLAB_CI']` or `ENV['CI_PROJECT_PATH']` is set. Otherwise a Hash with symbol keys `:branch, :commit_sha, :commit_msg, :pipeline_url, :job_url, :project, :author` mapped from `CI_COMMIT_REF_NAME, CI_COMMIT_SHORT_SHA, CI_COMMIT_TITLE, CI_PIPELINE_URL, CI_JOB_URL, CI_PROJECT_PATH, GITLAB_USER_NAME`. Missing vars produce `nil` values.

- [ ] **Step 1: Write the failing tests**

Append inside the `describe` block:

```ruby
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
```

- [ ] **Step 2: Run to verify they fail**

Run: `bundle exec rspec spec/telegram_helper_spec.rb -e ci_context`
Expected: FAIL — `undefined method 'ci_context'`.

- [ ] **Step 3: Add `ci_context`**

Insert into `class TelegramHelper`:

```ruby
      def self.ci_context
        return nil unless ENV['GITLAB_CI'] || ENV['CI_PROJECT_PATH']

        {
          branch: ENV['CI_COMMIT_REF_NAME'],
          commit_sha: ENV['CI_COMMIT_SHORT_SHA'],
          commit_msg: ENV['CI_COMMIT_TITLE'],
          pipeline_url: ENV['CI_PIPELINE_URL'],
          job_url: ENV['CI_JOB_URL'],
          project: ENV['CI_PROJECT_PATH'],
          author: ENV['GITLAB_USER_NAME']
        }
      end
```

- [ ] **Step 4: Run to verify they pass**

Run: `bundle exec rspec spec/telegram_helper_spec.rb -e ci_context`
Expected: 2 examples, 0 failures.

- [ ] **Step 5: Commit**

```bash
git add lib/fastlane/plugin/telegram_notifier/helper/telegram_helper.rb spec/telegram_helper_spec.rb
git commit -m "feat: add TelegramHelper.ci_context for GitLab CI"
```

---

### Task 5: Helper — `send_message` + response handling

**Files:**
- Modify: `fastlane-plugin-telegram_notifier/lib/fastlane/plugin/telegram_notifier/helper/telegram_helper.rb`
- Test: `fastlane-plugin-telegram_notifier/spec/telegram_helper_spec.rb`

**Interfaces:**
- Produces: `send_message(token:, chat_id:, text:, parse_mode: 'HTML', buttons: [], silent: false, thread_id: nil, disable_preview: true) -> Integer` (the `message_id`). POSTs form-encoded to `https://api.telegram.org/bot<token>/sendMessage`. Adds `message_thread_id` only when `thread_id` truthy; adds `reply_markup` (JSON) only when buttons present. `link_preview_options` sent as JSON `{"is_disabled": <disable_preview>}`.
- Produces (private, reused by Task 6): `parse_response(raw_body) -> Integer`. Parses JSON; when `ok` is false calls `UI.user_error!("Telegram API error <code>: <description>")`; otherwise returns `result.message_id`.

- [ ] **Step 1: Write the failing tests**

Append inside the `describe` block:

```ruby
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
```

- [ ] **Step 2: Run to verify they fail**

Run: `bundle exec rspec spec/telegram_helper_spec.rb -e send_message`
Expected: FAIL — `undefined method 'send_message'`.

- [ ] **Step 3: Add `send_message`, `request`, `parse_response`**

Insert into `class TelegramHelper`:

```ruby
      API_BASE = 'https://api.telegram.org'.freeze

      def self.send_message(token:, chat_id:, text:, parse_mode: 'HTML', buttons: [],
                            silent: false, thread_id: nil, disable_preview: true)
        body = {
          chat_id: chat_id,
          text: text,
          parse_mode: parse_mode,
          disable_notification: silent,
          link_preview_options: { is_disabled: disable_preview }.to_json
        }
        body[:message_thread_id] = thread_id if thread_id
        keyboard = build_keyboard(buttons)
        body[:reply_markup] = keyboard.to_json if keyboard

        request(token, 'sendMessage', body)
      end

      def self.request(token, api_method, body)
        uri = URI("#{API_BASE}/bot#{token}/#{api_method}")
        http = Net::HTTP.new(uri.host, uri.port)
        http.use_ssl = true
        http.open_timeout = 15
        http.read_timeout = 30

        req = Net::HTTP::Post.new(uri)
        req.set_form_data(body)
        parse_response(http.request(req).body)
      end

      def self.parse_response(raw)
        data = JSON.parse(raw.to_s)
        unless data['ok']
          UI.user_error!("Telegram API error #{data['error_code']}: #{data['description']}")
        end
        data.dig('result', 'message_id')
      end
```

- [ ] **Step 4: Run to verify they pass**

Run: `bundle exec rspec spec/telegram_helper_spec.rb -e send_message`
Expected: 3 examples, 0 failures.

- [ ] **Step 5: Commit**

```bash
git add lib/fastlane/plugin/telegram_notifier/helper/telegram_helper.rb spec/telegram_helper_spec.rb
git commit -m "feat: add TelegramHelper.send_message with API error handling"
```

---

### Task 6: Helper — `send_file`

**Files:**
- Modify: `fastlane-plugin-telegram_notifier/lib/fastlane/plugin/telegram_notifier/helper/telegram_helper.rb`
- Test: `fastlane-plugin-telegram_notifier/spec/telegram_helper_spec.rb`

**Interfaces:**
- Produces: `send_file(token:, chat_id:, method:, file_path:, caption: nil, parse_mode: 'HTML', buttons: [], silent: false, thread_id: nil) -> Integer` (message_id). `method` is `'sendDocument'` or `'sendPhoto'`; the file form field is `document` or `photo` respectively. Sends multipart. `caption`/`parse_mode` added only when `caption` present. Reuses `parse_response`.

- [ ] **Step 1: Write the failing test**

Append inside the `describe` block:

```ruby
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
```

Add `require 'tmpdir'` at the top of `spec/telegram_helper_spec.rb` (below `require 'spec_helper'`).

- [ ] **Step 2: Run to verify it fails**

Run: `bundle exec rspec spec/telegram_helper_spec.rb -e send_file`
Expected: FAIL — `undefined method 'send_file'`.

- [ ] **Step 3: Add `send_file`**

Insert into `class TelegramHelper`:

```ruby
      def self.send_file(token:, chat_id:, method:, file_path:, caption: nil,
                         parse_mode: 'HTML', buttons: [], silent: false, thread_id: nil)
        field = method == 'sendPhoto' ? 'photo' : 'document'
        uri = URI("#{API_BASE}/bot#{token}/#{method}")
        http = Net::HTTP.new(uri.host, uri.port)
        http.use_ssl = true
        http.open_timeout = 15
        http.read_timeout = 60

        form = [['chat_id', chat_id.to_s], [field, File.open(file_path)]]
        if caption
          form << ['caption', caption]
          form << ['parse_mode', parse_mode]
        end
        form << ['disable_notification', silent.to_s]
        form << ['message_thread_id', thread_id.to_s] if thread_id
        keyboard = build_keyboard(buttons)
        form << ['reply_markup', keyboard.to_json] if keyboard

        req = Net::HTTP::Post.new(uri)
        req.set_form(form, 'multipart/form-data')
        parse_response(http.request(req).body)
      end
```

- [ ] **Step 4: Run to verify it passes**

Run: `bundle exec rspec spec/telegram_helper_spec.rb -e send_file`
Expected: 1 example, 0 failures.

- [ ] **Step 5: Run the full helper suite**

Run: `bundle exec rspec spec/telegram_helper_spec.rb`
Expected: all helper examples pass (16 total).

- [ ] **Step 6: Commit**

```bash
git add lib/fastlane/plugin/telegram_notifier/helper/telegram_helper.rb spec/telegram_helper_spec.rb
git commit -m "feat: add TelegramHelper.send_file multipart upload"
```

---

### Task 7: Action — `telegram_message`

**Files:**
- Create: `fastlane-plugin-telegram_notifier/lib/fastlane/plugin/telegram_notifier/actions/telegram_message.rb`
- Test: `fastlane-plugin-telegram_notifier/spec/telegram_message_action_spec.rb`

**Interfaces:**
- Consumes: `Helper::TelegramHelper.{escape, truncate, send_message}`.
- Produces: action `telegram_message`, class `Fastlane::Actions::TelegramMessageAction`. `run(params)` returns the `message_id`. Options: `token` (env `TELEGRAM_BOT_TOKEN`, sensitive, required), `chat_id` (env `TELEGRAM_CHAT_ID`, required), `text` (required), `parse_mode` (default `HTML`), `buttons` (Array, default `[]`), `silent` (Bool, default false), `thread_id` (env `TELEGRAM_THREAD_ID`, optional), `disable_preview` (Bool, default true), `escape` (Bool, default false), `fail_on_error` (Bool, default true). When `fail_on_error` is false, a raised error is logged and `run` returns `nil`.

- [ ] **Step 1: Write the failing test**

```ruby
require 'spec_helper'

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
```

Add `require 'cgi'` below `require 'spec_helper'` in this spec file.

- [ ] **Step 2: Run to verify it fails**

Run: `bundle exec rspec spec/telegram_message_action_spec.rb`
Expected: FAIL — `uninitialized constant Fastlane::Actions::TelegramMessageAction`.

- [ ] **Step 3: Implement the action**

```ruby
require 'fastlane/action'
require_relative '../helper/telegram_helper'

module Fastlane
  module Actions
    class TelegramMessageAction < Action
      def self.run(params)
        helper = Helper::TelegramHelper
        text = params[:text]
        text = helper.escape(text, params[:parse_mode]) if params[:escape]
        text = helper.truncate(text, 4096)

        helper.send_message(
          token: params[:token],
          chat_id: params[:chat_id],
          text: text,
          parse_mode: params[:parse_mode],
          buttons: params[:buttons] || [],
          silent: params[:silent],
          thread_id: params[:thread_id],
          disable_preview: params[:disable_preview]
        )
      rescue StandardError => e
        raise e if params[:fail_on_error]

        UI.error("Telegram notification failed: #{e.message}")
        nil
      end

      def self.description
        'Send a text message to Telegram'
      end

      def self.authors
        ['Timur Asanov']
      end

      def self.return_value
        'The message_id of the sent Telegram message'
      end

      def self.available_options
        [
          FastlaneCore::ConfigItem.new(key: :token,
                                       env_name: 'TELEGRAM_BOT_TOKEN',
                                       description: 'Telegram bot token',
                                       sensitive: true,
                                       verify_block: proc { |v| UI.user_error!('token is required') if v.to_s.empty? }),
          FastlaneCore::ConfigItem.new(key: :chat_id,
                                       env_name: 'TELEGRAM_CHAT_ID',
                                       description: 'Target chat id',
                                       verify_block: proc { |v| UI.user_error!('chat_id is required') if v.to_s.empty? }),
          FastlaneCore::ConfigItem.new(key: :text,
                                       description: 'Message text',
                                       verify_block: proc { |v| UI.user_error!('text is required') if v.to_s.empty? }),
          FastlaneCore::ConfigItem.new(key: :parse_mode,
                                       description: 'HTML or MarkdownV2',
                                       default_value: 'HTML'),
          FastlaneCore::ConfigItem.new(key: :buttons,
                                       description: 'Array of { text:, url: } inline buttons',
                                       type: Array,
                                       default_value: []),
          FastlaneCore::ConfigItem.new(key: :silent,
                                       description: 'Send without sound',
                                       type: Boolean,
                                       default_value: false),
          FastlaneCore::ConfigItem.new(key: :thread_id,
                                       env_name: 'TELEGRAM_THREAD_ID',
                                       description: 'Supergroup topic (message thread) id',
                                       optional: true),
          FastlaneCore::ConfigItem.new(key: :disable_preview,
                                       description: 'Disable link preview',
                                       type: Boolean,
                                       default_value: true),
          FastlaneCore::ConfigItem.new(key: :escape,
                                       description: 'Escape text for the chosen parse_mode',
                                       type: Boolean,
                                       default_value: false),
          FastlaneCore::ConfigItem.new(key: :fail_on_error,
                                       description: 'Fail the build if the notification cannot be sent',
                                       type: Boolean,
                                       default_value: true)
        ]
      end

      def self.is_supported?(_platform)
        true
      end
    end
  end
end
```

- [ ] **Step 4: Run to verify it passes**

Run: `bundle exec rspec spec/telegram_message_action_spec.rb`
Expected: 3 examples, 0 failures.

- [ ] **Step 5: Commit**

```bash
git add lib/fastlane/plugin/telegram_notifier/actions/telegram_message.rb spec/telegram_message_action_spec.rb
git commit -m "feat: add telegram_message action"
```

---

### Task 8: Action — `telegram_upload`

**Files:**
- Create: `fastlane-plugin-telegram_notifier/lib/fastlane/plugin/telegram_notifier/actions/telegram_upload.rb`
- Test: `fastlane-plugin-telegram_notifier/spec/telegram_upload_action_spec.rb`

**Interfaces:**
- Consumes: `Helper::TelegramHelper.{truncate, send_file}`.
- Produces: action `telegram_upload`, class `Fastlane::Actions::TelegramUploadAction`. `run(params)` returns the message_id. Options: `token`, `chat_id`, `thread_id`, `parse_mode`, `buttons`, `silent`, `fail_on_error` (same as Task 7), plus `file_path` (required, must exist), `type` (`:document`/`:photo`, default `:document`), `caption` (optional). Maps `type` → method `sendDocument`/`sendPhoto`. Caption truncated to 1024.

- [ ] **Step 1: Write the failing test**

```ruby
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
```

- [ ] **Step 2: Run to verify it fails**

Run: `bundle exec rspec spec/telegram_upload_action_spec.rb`
Expected: FAIL — `uninitialized constant Fastlane::Actions::TelegramUploadAction`.

- [ ] **Step 3: Implement the action**

```ruby
require 'fastlane/action'
require_relative '../helper/telegram_helper'

module Fastlane
  module Actions
    class TelegramUploadAction < Action
      def self.run(params)
        helper = Helper::TelegramHelper
        method = params[:type].to_s == 'photo' ? 'sendPhoto' : 'sendDocument'
        caption = params[:caption] ? helper.truncate(params[:caption], 1024) : nil

        helper.send_file(
          token: params[:token],
          chat_id: params[:chat_id],
          method: method,
          file_path: params[:file_path],
          caption: caption,
          parse_mode: params[:parse_mode],
          buttons: params[:buttons] || [],
          silent: params[:silent],
          thread_id: params[:thread_id]
        )
      rescue StandardError => e
        raise e if params[:fail_on_error]

        UI.error("Telegram upload failed: #{e.message}")
        nil
      end

      def self.description
        'Upload a file or photo to Telegram with an optional caption'
      end

      def self.authors
        ['Timur Asanov']
      end

      def self.return_value
        'The message_id of the sent Telegram message'
      end

      def self.available_options
        [
          FastlaneCore::ConfigItem.new(key: :token,
                                       env_name: 'TELEGRAM_BOT_TOKEN',
                                       description: 'Telegram bot token',
                                       sensitive: true,
                                       verify_block: proc { |v| UI.user_error!('token is required') if v.to_s.empty? }),
          FastlaneCore::ConfigItem.new(key: :chat_id,
                                       env_name: 'TELEGRAM_CHAT_ID',
                                       description: 'Target chat id',
                                       verify_block: proc { |v| UI.user_error!('chat_id is required') if v.to_s.empty? }),
          FastlaneCore::ConfigItem.new(key: :file_path,
                                       description: 'Path to the file to upload',
                                       verify_block: proc { |v| UI.user_error!("file not found: #{v}") unless File.exist?(v.to_s) }),
          FastlaneCore::ConfigItem.new(key: :type,
                                       description: 'Upload type: :document or :photo',
                                       default_value: :document),
          FastlaneCore::ConfigItem.new(key: :caption,
                                       description: 'Optional caption (max 1024 chars)',
                                       optional: true),
          FastlaneCore::ConfigItem.new(key: :parse_mode,
                                       description: 'HTML or MarkdownV2',
                                       default_value: 'HTML'),
          FastlaneCore::ConfigItem.new(key: :buttons,
                                       description: 'Array of { text:, url: } inline buttons',
                                       type: Array,
                                       default_value: []),
          FastlaneCore::ConfigItem.new(key: :silent,
                                       description: 'Send without sound',
                                       type: Boolean,
                                       default_value: false),
          FastlaneCore::ConfigItem.new(key: :thread_id,
                                       env_name: 'TELEGRAM_THREAD_ID',
                                       description: 'Supergroup topic (message thread) id',
                                       optional: true),
          FastlaneCore::ConfigItem.new(key: :fail_on_error,
                                       description: 'Fail the build if the upload cannot be sent',
                                       type: Boolean,
                                       default_value: true)
        ]
      end

      def self.is_supported?(_platform)
        true
      end
    end
  end
end
```

- [ ] **Step 4: Run to verify it passes**

Run: `bundle exec rspec spec/telegram_upload_action_spec.rb`
Expected: 3 examples, 0 failures.

- [ ] **Step 5: Commit**

```bash
git add lib/fastlane/plugin/telegram_notifier/actions/telegram_upload.rb spec/telegram_upload_action_spec.rb
git commit -m "feat: add telegram_upload action"
```

---

### Task 9: Action — `telegram_build_status`

**Files:**
- Create: `fastlane-plugin-telegram_notifier/lib/fastlane/plugin/telegram_notifier/actions/telegram_build_status.rb`
- Test: `fastlane-plugin-telegram_notifier/spec/telegram_build_status_action_spec.rb`

**Interfaces:**
- Consumes: `Helper::TelegramHelper.{ci_context, escape, truncate, send_message, send_file}`.
- Produces: action `telegram_build_status`, class `Fastlane::Actions::TelegramBuildStatusAction`. Options: `token`, `chat_id`, `thread_id`, `fail_on_error` (as before), plus `status` (`:success`/`:failure`, required), `title` (default `'Build'`), `text` (optional extra lines), `file_path` (optional artifact to attach). Renders an HTML message: header `✅/❌ <b>title</b> — success/failure`, then Project/Branch(+sha)/Commit/By lines for whichever `ci_context` fields exist, then the escaped extra `text`. Buttons: `🔧 Pipeline` (pipeline_url) and `📦 Job` (job_url) when present. `silent` = true on success, false on failure. With `file_path` set, sends via `send_file` (caption truncated to 1024); otherwise `send_message` (text truncated to 4096). All dynamic values escaped with `escape(..., 'HTML')`.

- [ ] **Step 1: Write the failing test**

```ruby
require 'spec_helper'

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
end
```

Add `require 'cgi'` below `require 'spec_helper'` in this spec file.

- [ ] **Step 2: Run to verify it fails**

Run: `bundle exec rspec spec/telegram_build_status_action_spec.rb`
Expected: FAIL — `uninitialized constant Fastlane::Actions::TelegramBuildStatusAction`.

- [ ] **Step 3: Implement the action**

```ruby
require 'fastlane/action'
require_relative '../helper/telegram_helper'

module Fastlane
  module Actions
    class TelegramBuildStatusAction < Action
      def self.run(params)
        helper = Helper::TelegramHelper
        ctx = helper.ci_context
        success = params[:status].to_s == 'success'

        text = render_text(helper, ctx, success, params)
        buttons = render_buttons(ctx)
        silent = success

        if params[:file_path]
          helper.send_file(
            token: params[:token], chat_id: params[:chat_id],
            method: 'sendDocument', file_path: params[:file_path],
            caption: helper.truncate(text, 1024), parse_mode: 'HTML',
            buttons: buttons, silent: silent, thread_id: params[:thread_id]
          )
        else
          helper.send_message(
            token: params[:token], chat_id: params[:chat_id],
            text: helper.truncate(text, 4096), parse_mode: 'HTML',
            buttons: buttons, silent: silent, thread_id: params[:thread_id]
          )
        end
      rescue StandardError => e
        raise e if params[:fail_on_error]

        UI.error("Telegram build status failed: #{e.message}")
        nil
      end

      def self.render_text(helper, ctx, success, params)
        emoji = success ? '✅' : '❌'
        title = helper.escape(params[:title], 'HTML')
        lines = ["#{emoji} <b>#{title}</b> — #{success ? 'success' : 'failure'}", '']

        if ctx
          lines << "<b>Project:</b> #{helper.escape(ctx[:project], 'HTML')}" if ctx[:project]
          if ctx[:branch]
            sha = ctx[:commit_sha] ? " (#{helper.escape(ctx[:commit_sha], 'HTML')})" : ''
            lines << "<b>Branch:</b> #{helper.escape(ctx[:branch], 'HTML')}#{sha}"
          end
          lines << "<b>Commit:</b> #{helper.escape(ctx[:commit_msg], 'HTML')}" if ctx[:commit_msg]
          lines << "<b>By:</b> #{helper.escape(ctx[:author], 'HTML')}" if ctx[:author]
        end

        if params[:text]
          lines << ''
          lines << helper.escape(params[:text], 'HTML')
        end

        lines.join("\n")
      end

      def self.render_buttons(ctx)
        return [] unless ctx

        buttons = []
        buttons << { text: '🔧 Pipeline', url: ctx[:pipeline_url] } if ctx[:pipeline_url]
        buttons << { text: '📦 Job', url: ctx[:job_url] } if ctx[:job_url]
        buttons
      end

      def self.description
        'Send a success/failure build-status message with GitLab CI context'
      end

      def self.authors
        ['Timur Asanov']
      end

      def self.return_value
        'The message_id of the sent Telegram message'
      end

      def self.available_options
        [
          FastlaneCore::ConfigItem.new(key: :token,
                                       env_name: 'TELEGRAM_BOT_TOKEN',
                                       description: 'Telegram bot token',
                                       sensitive: true,
                                       verify_block: proc { |v| UI.user_error!('token is required') if v.to_s.empty? }),
          FastlaneCore::ConfigItem.new(key: :chat_id,
                                       env_name: 'TELEGRAM_CHAT_ID',
                                       description: 'Target chat id',
                                       verify_block: proc { |v| UI.user_error!('chat_id is required') if v.to_s.empty? }),
          FastlaneCore::ConfigItem.new(key: :status,
                                       description: 'Build status: :success or :failure',
                                       verify_block: proc { |v| UI.user_error!('status must be :success or :failure') unless %w[success failure].include?(v.to_s) }),
          FastlaneCore::ConfigItem.new(key: :title,
                                       description: 'Message title',
                                       default_value: 'Build'),
          FastlaneCore::ConfigItem.new(key: :text,
                                       description: 'Optional extra lines appended to the message',
                                       optional: true),
          FastlaneCore::ConfigItem.new(key: :file_path,
                                       description: 'Optional artifact to attach (sent as a document)',
                                       optional: true,
                                       verify_block: proc { |v| UI.user_error!("file not found: #{v}") if v && !File.exist?(v.to_s) }),
          FastlaneCore::ConfigItem.new(key: :thread_id,
                                       env_name: 'TELEGRAM_THREAD_ID',
                                       description: 'Supergroup topic (message thread) id',
                                       optional: true),
          FastlaneCore::ConfigItem.new(key: :fail_on_error,
                                       description: 'Fail the build if the notification cannot be sent',
                                       type: Boolean,
                                       default_value: true)
        ]
      end

      def self.is_supported?(_platform)
        true
      end
    end
  end
end
```

- [ ] **Step 4: Run to verify it passes**

Run: `bundle exec rspec spec/telegram_build_status_action_spec.rb`
Expected: 2 examples, 0 failures.

- [ ] **Step 5: Commit**

```bash
git add lib/fastlane/plugin/telegram_notifier/actions/telegram_build_status.rb spec/telegram_build_status_action_spec.rb
git commit -m "feat: add telegram_build_status action with GitLab CI template"
```

---

### Task 10: README + plugin smoke test

**Files:**
- Create: `fastlane-plugin-telegram_notifier/README.md`
- Test: `fastlane-plugin-telegram_notifier/spec/telegram_helper_spec.rb` (add one load-smoke example) — or a new `spec/plugin_spec.rb`.

**Interfaces:**
- Consumes: everything above.
- Produces: user-facing docs; a smoke test asserting the three actions are registered under `Fastlane::Actions`.

- [ ] **Step 1: Write the failing smoke test**

Create `fastlane-plugin-telegram_notifier/spec/plugin_spec.rb`:

```ruby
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
```

- [ ] **Step 2: Run to verify it passes** (the classes already exist from prior tasks)

Run: `bundle exec rspec spec/plugin_spec.rb`
Expected: 2 examples, 0 failures.

- [ ] **Step 3: Write `README.md`**

````markdown
# fastlane-plugin-telegram_notifier

Send Telegram notifications from fastlane — text messages, file/photo uploads,
and ready-made success/failure build-status templates with GitLab CI context.

## Getting Started

Add the plugin to your project:

```bash
fastlane add_plugin telegram_notifier
```

## Configuration

Set these environment variables (e.g. in GitLab CI/CD variables):

- `TELEGRAM_BOT_TOKEN` — your bot token from @BotFather
- `TELEGRAM_CHAT_ID` — target chat/channel id
- `TELEGRAM_THREAD_ID` — (optional) supergroup topic id

## Actions

### `telegram_message`

```ruby
telegram_message(
  text: "Deploy started 🚀",
  buttons: [{ text: "Pipeline", url: ENV["CI_PIPELINE_URL"] }]
)
```

Options: `text` (required), `parse_mode` (`HTML` default, or `MarkdownV2`),
`buttons`, `silent`, `thread_id`, `disable_preview`, `escape`, `fail_on_error`.
Returns the `message_id`.

### `telegram_upload`

```ruby
telegram_upload(
  file_path: "build/app.apk",
  caption: "Release candidate"
)
```

Options: `file_path` (required), `type` (`:document` default or `:photo`),
`caption` (max 1024 chars), plus `parse_mode`, `buttons`, `silent`,
`thread_id`, `fail_on_error`.

### `telegram_build_status`

```ruby
telegram_build_status(
  status: :success,          # or :failure
  title: "iOS Release",
  file_path: "build/app.ipa" # optional — attaches the artifact
)
```

Renders an HTML message with a ✅/❌ header and pulls branch, commit, author,
project, and Pipeline/Job buttons from GitLab CI env vars automatically.
Success is sent silently; failure is sent with sound.

## Escaping

Default `parse_mode` is `HTML` (only `< > &` need escaping). For raw CI input
(commit messages, branch names) pass `escape: true`, or switch to `MarkdownV2`.

## Running tests

```bash
bundle install
bundle exec rspec
```

## License

MIT
````

- [ ] **Step 4: Run the full suite**

Run: `bundle exec rspec`
Expected: all examples pass (helper + 3 actions + plugin smoke = ~23 examples, 0 failures).

- [ ] **Step 5: Commit**

```bash
git add README.md spec/plugin_spec.rb
git commit -m "docs: add README and plugin smoke test"
```

---

## Self-Review Notes

- **Spec coverage:** structure (Task 1), helper escape/keyboard/truncate/ci_context/send_message/send_file (Tasks 2–6), three actions with rich options + templates + GitLab context (Tasks 7–9), error handling via `fail_on_error` and `ok:false` (Tasks 5/7), README + smoke (Task 10). All spec sections mapped.
- **Type consistency:** helper method names (`escape`, `build_keyboard`, `truncate`, `ci_context`, `send_message`, `send_file`) are used identically across Tasks 7–9. `ci_context` keys (`:branch, :commit_sha, :commit_msg, :pipeline_url, :job_url, :project, :author`) match between Task 4 and Task 9. `send_file` `method` values (`sendDocument`/`sendPhoto`) match Task 6 and callers.
- **No placeholders:** every step has concrete code/commands.
