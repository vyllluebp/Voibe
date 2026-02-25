# WOIICE

Minimal macOS menu bar dictation app for global hotkey recording, external API transcription, clipboard/paste output, and journal logging.

## What It Does

- Global hotkey toggle dictation (`Cmd+Shift+Space` by default).
- Records microphone audio to temporary `WAV` (`mono`, `16kHz`, `16-bit PCM`).
- Sends audio via configurable `multipart/form-data` POST to a voice/transcription API.
- Parses response as plain text or JSON key path.
- Outputs transcript via:
  - `Paste + copy` (default)
  - `Copy only`
- Appends every attempt (success or error) to journal NDJSON.

## Project

- App name: `WOIICE`
- Bundle ID: `com.example.WOIICE`
- Minimum macOS: `13.0`
- Language: Swift (`SWIFT_VERSION = 5.9`)

## Build and Run

### Xcode UI

1. Open `WOIICE.xcodeproj`.
2. Select scheme `WOIICE`.
3. Run on `My Mac`.

### CLI

```bash
xcodebuild -project WOIICE.xcodeproj -scheme WOIICE -destination 'platform=macOS' -derivedDataPath /tmp/WOIICEDD build
```

## Permissions

### Microphone

- Required for recording.
- If denied, recording is blocked and settings show an `Open Microphone Settings` action.

### Accessibility (for paste)

- Required only for simulated `Cmd+V` paste.
- If missing, app still works in copy fallback and shows notification.
- Settings include `Open Accessibility Settings` and status.

## Provider Configuration

Open **Settings** from menu bar and configure:

- Preset: `OpenAI` / `Mistral` / `ElevenLabs` / `Custom`
- Endpoint URL (HTTPS)
- Headers (key/value list)
- Audio multipart field name (default `file`)
- Extra multipart fields (key/value)
- Response parsing:
  - JSON key path (default `text`), or
  - Plain text
- API secret is stored in Keychain (`Save API Secret`)

### Custom endpoint example

- Endpoint: `https://api.example.com/transcribe`
- Method: `POST` (fixed)
- Audio field: `file`
- Extra fields:
  - `model`: `my-model`
  - `language`: `en`
- Response mode: `JSON key path`
- Key path: `text`

Expected response shape:

```json
{"text":"hello"}
```

## Journal

Journal path:

`~/Library/Application Support/com.example.WOIICE/journal.ndjson`

Each line is a JSON object with:

- `id`
- `timestamp` (ISO-8601 with local offset)
- `durationSec`
- `provider`
- `endpointHost`
- `frontmostApp`
- `text`
- `status` (`success|error`)
- `error`

Open **Journal** from menu bar to search, inspect, and copy entries.

## Tests

Included unit tests:

- JSON key-path extraction
- NDJSON append/read roundtrip

Run:

```bash
xcodebuild -project WOIICE.xcodeproj -scheme WOIICE -destination 'platform=macOS' -derivedDataPath /tmp/WOIICEDD test
```

## Troubleshooting

- **No transcript pasted**: grant Accessibility or switch output to `Copy only`.
- **No recording**: grant microphone access and check input device.
- **Transcription errors**: verify endpoint, headers, secret, and response parser mode/key path.
- **No journal entries visible**: use `Reveal journal.ndjson` in settings and inspect file permissions.
