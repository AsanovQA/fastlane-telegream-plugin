# Дизайн: fastlane-plugin-telegram_notifier

**Дата:** 2026-07-07
**Статус:** утверждён к реализации

## Цель

Перенести уведомления в Telegram из CI (сейчас — curl/bash) в полноценный
публичный fastlane-plugin gem. Плагин отправляет текст, файлы/фото и готовые
шаблоны статуса сборки (success/failure) с автоматическим контекстом из GitLab CI.

## Область (scope)

- Публичный gem `fastlane-plugin-telegram_notifier` (публикация на RubyGems).
- Полный набор: текст + вложения + шаблоны success/failure.
- Контекст сборки берётся из GitLab CI predefined variables.
- «Rich message» реализуется как опции (parse_mode, inline-кнопки, вложения с
  caption, silent, thread), а не как отдельная сущность.

Вне области: другие CI (GitHub Actions/Bitrise) — только ручная передача
параметров; media group (альбомы) — отложено (YAGNI).

## Архитектура (подход A)

Каждая возможность = отдельный тонкий action; вся логика — в общем helper.

```
fastlane-plugin-telegram_notifier/
├── lib/fastlane/plugin/telegram_notifier/
│   ├── actions/
│   │   ├── telegram_message.rb        # текст
│   │   ├── telegram_upload.rb         # файл/фото + caption
│   │   └── telegram_build_status.rb   # шаблон success/failure (GitLab CI)
│   ├── helper/
│   │   └── telegram_helper.rb         # HTTP, экранирование, CI-контекст
│   └── version.rb
├── spec/                              # RSpec: helper + 3 actions
├── README.md, LICENSE, Gemfile, *.gemspec
```

Actions отвечают только за валидацию опций и вызов helper. Всё сетевое,
форматирование и чтение окружения — в helper.

## Helper: `Helper::TelegramHelper`

Только stdlib (`net/http`, `json`), без внешних зависимостей.

```ruby
# Сеть
send_message(token:, chat_id:, text:, parse_mode:, buttons:, silent:,
             thread_id:, disable_preview:)            # -> message_id
send_file(token:, chat_id:, method:, file_path:, caption:, parse_mode:,
          buttons:, silent:, thread_id:)              # sendDocument / sendPhoto (multipart)

# Форматирование
escape(text, parse_mode)   # MarkdownV2: _*[]()~`>#+-=|{}.!  ; HTML: < > &
build_keyboard(buttons)    # [{text:, url:}] -> reply_markup inline_keyboard
truncate(text, limit)      # 4096 (text) / 1024 (caption), хвост «…»

# GitLab CI контекст
ci_context                 # CI_* env -> { branch, commit_sha, commit_msg,
                           #   pipeline_url, job_url, project, author } | nil
```

Ключевые решения:
- POST на `https://api.telegram.org/bot<token>/<method>`; таймауты выставлены.
- Ответ API `ok: false` → `UI.user_error!` с `description` из ответа.
- Токен/chat_id не логируются; в отладке токен в URL маскируется.

## Actions и опции

### `telegram_message`

| Опция | Default | Прим. |
|---|---|---|
| `token` | env `TELEGRAM_BOT_TOKEN` | обязателен |
| `chat_id` | env `TELEGRAM_CHAT_ID` | обязателен |
| `text` | — | обязателен |
| `parse_mode` | `HTML` | или `MarkdownV2` |
| `buttons` | `[]` | `[{text:, url:}]` → inline-кнопки |
| `silent` | `false` | без звука |
| `thread_id` | env `TELEGRAM_THREAD_ID` | тема супергруппы |
| `disable_preview` | `true` | |
| `escape` | `false` | экранировать `text` под parse_mode |

Возвращает `message_id`.

### `telegram_upload`

`file_path` (обяз.), `type` (`:document`/`:photo`, default `:document`),
`caption`, плюс `parse_mode/buttons/silent/thread_id`. Проверяет существование
файла и лимит caption 1024.

### `telegram_build_status`

`status` (`:success`/`:failure`, обяз.), `title`, опц. `text`, опц. `file_path`,
плюс `token/chat_id/thread_id`. Собирает текст и кнопки из GitLab-контекста.

## Шаблон `telegram_build_status` + GitLab-контекст

`ci_context` читает GitLab predefined variables:

| Поле | Env |
|---|---|
| branch | `CI_COMMIT_REF_NAME` |
| commit_sha | `CI_COMMIT_SHORT_SHA` |
| commit_msg | `CI_COMMIT_TITLE` |
| pipeline_url | `CI_PIPELINE_URL` |
| job_url | `CI_JOB_URL` |
| project | `CI_PROJECT_PATH` |
| author | `GITLAB_USER_NAME` |

Рендер (HTML) по умолчанию:

```
✅ <b>iOS Release</b> — success        (❌ … — failure)

<b>Project:</b> group/app
<b>Branch:</b> release/1.2.0 (a1b2c3d)
<b>Commit:</b> Fix crash on launch
<b>By:</b> Timur

[доп. text, если передан]

кнопки: [ 🔧 Pipeline ] [ 📦 Job ]   (только если url заданы)
```

Решения:
- Отсутствует env → строка/кнопка опускается, не падаем. Вне CI — минимальное
  сообщение.
- `status` управляет эмодзи (✅/❌) и `silent`: success → тихо, failure → со звуком.
- `file_path` задан → отправка через `telegram_upload` с текстом в caption
  (обрезка до 1024); иначе `telegram_message`.
- Шаблон — приватный метод action; значения экранируются через helper.

## Ошибки

- Нет `token`/`chat_id` → `UI.user_error!` с явной подсказкой.
- API `ok: false` → показываем `description` из ответа.
- Сетевой сбой → сообщение об ошибке; опция `fail_on_error` (default `true`)
  позволяет не валить сборку из-за сбоя уведомления.

## Тестирование

RSpec + WebMock, без реальной сети:

- **helper:** экранирование обоих parse_mode; сборка keyboard; truncate;
  парсинг `ci_context` из мока env; обработка `ok: false`.
- **каждый action:** валидация опций и корректный HTTP-запрос (stub на
  `api.telegram.org`).

Подход — TDD: тест → реализация по каждому методу helper и каждому action.

## Лимиты Telegram (справочно)

- text ≤ 4096 символов, caption ≤ 1024.
- inline_keyboard — через `reply_markup`.
- `link_preview_options` / `disable_web_page_preview` — превью выключаем.
