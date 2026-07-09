# fastlane-plugin-telegram_notifier

Send Telegram notifications from fastlane — text messages, file/photo uploads,
and ready-made success/failure build-status templates that pull branch, commit,
author and pipeline links straight from your GitLab CI environment.

Built to replace hand-rolled `curl` calls in CI with three clean fastlane
actions. Runtime code depends only on the Ruby standard library.

## Contents

- [Requirements](#requirements)
- [Installation](#installation)
- [Getting your bot token and chat id](#getting-your-bot-token-and-chat-id)
- [Configuration](#configuration)
- [Actions](#actions)
  - [`telegram_message`](#telegram_message)
  - [`telegram_upload`](#telegram_upload)
  - [`telegram_build_status`](#telegram_build_status)
- [Full CI example](#full-ci-example)
- [Formatting & escaping](#formatting--escaping)
- [Limits](#limits)
- [Development](#development)
- [License](#license)

## Requirements

- Ruby >= 2.6
- fastlane
- A Telegram bot and the id of the chat/channel/group you want to post to

## Installation

Once the gem is published to RubyGems:

```bash
fastlane add_plugin telegram_notifier
```

To use it straight from this repository before it is published, add it to your
project's `Pluginfile`:

```ruby
# fastlane/Pluginfile
gem 'fastlane-plugin-telegram_notifier',
    git: 'https://github.com/AsanovQA/fastlane-telegream-plugin',
    glob: 'fastlane-plugin-telegram_notifier/*.gemspec'
```

then run `bundle install`.

## Getting your bot token and chat id

1. **Create a bot.** Open [@BotFather](https://t.me/BotFather) in Telegram,
   send `/newbot`, follow the prompts. It gives you a **token** like
   `123456789:AAExxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx`.
2. **Add the bot to your chat/group/channel** and (for groups) give it
   permission to post. For channels, add the bot as an administrator.
3. **Find the chat id.** Send any message in the chat, then open:
   `https://api.telegram.org/bot<YOUR_TOKEN>/getUpdates` in a browser and read
   `result[].message.chat.id`. Group ids are negative (e.g. `-1001234567890`);
   your own user id is positive.
4. **(Optional) Topic id.** In a supergroup with topics enabled, open the
   topic and copy the number at the end of the message link — that is the
   `message_thread_id`.

Keep the token secret — store it as a masked CI variable, never in the repo.

## Configuration

Every action reads credentials from parameters or environment variables. The
env vars are the recommended path in CI:

| Env var | Used for | Required |
|---|---|---|
| `TELEGRAM_BOT_TOKEN` | bot token from @BotFather | yes |
| `TELEGRAM_CHAT_ID` | target chat / channel / group id | yes |
| `TELEGRAM_THREAD_ID` | supergroup topic (message thread) id | no |

You can always override them per call with `token:`, `chat_id:`, `thread_id:`.

## Actions

### `telegram_message`

Send a text message.

```ruby
telegram_message(
  text: "🚀 Deploy started for <b>MyApp</b>",
  buttons: [
    { text: "🔧 Pipeline", url: ENV["CI_PIPELINE_URL"] },
    { text: "📝 Commit",  url: "#{ENV['CI_PROJECT_URL']}/-/commit/#{ENV['CI_COMMIT_SHA']}" }
  ]
)
```

| Option | Default | Description |
|---|---|---|
| `text` | — | **Required.** Message body. |
| `token` | `ENV['TELEGRAM_BOT_TOKEN']` | Bot token. |
| `chat_id` | `ENV['TELEGRAM_CHAT_ID']` | Target chat id. |
| `parse_mode` | `"HTML"` | `"HTML"` or `"MarkdownV2"`. |
| `buttons` | `[]` | Inline buttons: array of `{ text:, url: }`. |
| `silent` | `false` | Send without a notification sound. |
| `thread_id` | `ENV['TELEGRAM_THREAD_ID']` | Supergroup topic id. |
| `disable_preview` | `true` | Disable link previews. |
| `escape` | `false` | Escape `text` for the chosen `parse_mode` (use for raw input). |
| `fail_on_error` | `true` | Fail the lane if sending fails. |

Returns the sent message's `message_id`.

### `telegram_upload`

Upload a file or photo, optionally with a caption.

```ruby
telegram_upload(
  file_path: "build/app.apk",
  caption: "📦 Release candidate <b>1.2.0</b>",
  type: :document
)
```

| Option | Default | Description |
|---|---|---|
| `file_path` | — | **Required.** Path to the file; must exist. |
| `token` | `ENV['TELEGRAM_BOT_TOKEN']` | Bot token. |
| `chat_id` | `ENV['TELEGRAM_CHAT_ID']` | Target chat id. |
| `type` | `:document` | `:document` or `:photo`. |
| `caption` | — | Optional caption (max 1024 chars, trimmed if longer). |
| `parse_mode` | `"HTML"` | `"HTML"` or `"MarkdownV2"`. |
| `buttons` | `[]` | Inline buttons: array of `{ text:, url: }`. |
| `silent` | `false` | Send without a notification sound. |
| `thread_id` | `ENV['TELEGRAM_THREAD_ID']` | Supergroup topic id. |
| `fail_on_error` | `true` | Fail the lane if sending fails. |

Returns the sent message's `message_id`.

### `telegram_build_status`

Render a ready-made success/failure card. It automatically reads the GitLab CI
environment and adds **Project**, **Branch (+ short SHA)**, **Commit title**,
**Author**, and **Pipeline** / **Job** buttons — each line/button is included
only when the corresponding value is available, so it also degrades gracefully
outside CI.

```ruby
telegram_build_status(
  status: :success,           # or :failure
  title: "iOS Release",
  file_path: "build/app.ipa"  # optional — attaches the artifact with the text as caption
)
```

Rendered message (success):

```
✅ iOS Release — success

Project: group/app
Branch: release/1.2.0 (a1b2c3d)
Commit: Fix crash on launch
By: Timur

[ 🔧 Pipeline ]  [ 📦 Job ]
```

| Option | Default | Description |
|---|---|---|
| `status` | — | **Required.** `:success` or `:failure`. |
| `title` | `"Build"` | Header title. |
| `token` | `ENV['TELEGRAM_BOT_TOKEN']` | Bot token. |
| `chat_id` | `ENV['TELEGRAM_CHAT_ID']` | Target chat id. |
| `text` | — | Optional extra lines appended below the context block. |
| `file_path` | — | Optional artifact to attach (sent as a document, text becomes the caption). |
| `thread_id` | `ENV['TELEGRAM_THREAD_ID']` | Supergroup topic id. |
| `fail_on_error` | `true` | Fail the lane if sending fails. |

Behavior:
- `:success` is sent **silently**; `:failure` is sent **with sound**.
- Always uses `HTML` formatting; all dynamic values are escaped for you.
- GitLab context is read from `CI_PROJECT_PATH`, `CI_COMMIT_REF_NAME`,
  `CI_COMMIT_SHORT_SHA`, `CI_COMMIT_TITLE`, `GITLAB_USER_NAME`,
  `CI_PIPELINE_URL`, `CI_JOB_URL`.

Returns the sent message's `message_id`.

## Full CI example

`.gitlab-ci.yml`:

```yaml
build:
  stage: build
  script:
    - bundle exec fastlane build
  variables:
    TELEGRAM_BOT_TOKEN: $TELEGRAM_BOT_TOKEN   # masked project variable
    TELEGRAM_CHAT_ID: $TELEGRAM_CHAT_ID
```

`fastlane/Fastfile`:

```ruby
lane :build do
  telegram_message(text: "🏗 Build started for <b>#{ENV['CI_COMMIT_REF_NAME']}</b>")

  begin
    gradle(task: "assembleRelease")   # or your build step
    telegram_build_status(
      status: :success,
      title: "Android Release",
      file_path: "app/build/outputs/apk/release/app-release.apk"
    )
  rescue => e
    telegram_build_status(
      status: :failure,
      title: "Android Release",
      text: "<b>Error:</b> #{e.message}"
    )
    raise e
  end
end
```

Notes:
- Wrap your build in `begin/rescue` so a failure still sends the ❌ card, then
  re-`raise` to keep the lane red.
- Set `fail_on_error: false` on a notification if a Telegram outage should
  never fail an otherwise-green build.

## Formatting & escaping

Default `parse_mode` is `HTML`, where only `<`, `>` and `&` are special — much
easier to work with in CI than MarkdownV2. When you interpolate untrusted input
(commit messages, branch names) into an `HTML`/`MarkdownV2` message yourself,
pass `escape: true` so the plugin escapes it for the active parse mode:

```ruby
telegram_message(text: ENV["CI_COMMIT_TITLE"], escape: true)
```

`telegram_build_status` already escapes every value it inserts, so you never
need `escape:` there.

## Limits

Telegram enforces a **4096** character limit on message text and **1024** on
captions; this plugin trims longer content to fit. Very long messages that
reach the limit can be trimmed mid-tag — keep messages concise, or send bulky
logs as a file via `telegram_upload`.

## Development

```bash
cd fastlane-plugin-telegram_notifier
bundle install
bundle exec rspec        # run the test suite
```

## License

MIT — see [LICENSE](LICENSE).
