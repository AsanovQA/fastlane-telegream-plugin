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

Options: `status` (required, `:success` or `:failure`), `title` (default `"Build"`),
`text` (optional extra lines appended to the message), `file_path` (optional —
attaches the artifact), `thread_id`, `fail_on_error` (default `true`).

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
