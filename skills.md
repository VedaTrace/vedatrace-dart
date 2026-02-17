# VedaTrace Dart/Flutter SDK — skills.md (Codex Operating Manual)

## 0) Purpose
This file is the single source of truth for how we build the VedaTrace SDK in Dart/Flutter.
Codex MUST read this file before making any change.
We are rebuilding everything from scratch: folder structure, architecture, CI, tests, docs, and release workflow.

## 1) Roles & Workflow
- Senior Dev (ChatGPT): designs architecture, defines phases, reviews changes.
- Junior Dev (Codex): implements tasks exactly as instructed.
- Project Owner (You): approves direction and reviews PRs.

### Rules
1. Codex MUST work in small increments and keep diffs minimal.
2. Codex MUST create a new branch for each phase/task unless explicitly told otherwise.
3. Codex MUST ask for confirmation before:
   - renaming public APIs
   - deleting files
   - changing folder structure
   - adding new dependencies
   - altering payload schema or endpoint logic
4. Codex MUST run checks locally (or in CI):
   - dart format
   - dart analyze
   - dart test
   - and update docs/tests accordingly
5. Codex MUST produce production-level code:
   - null-safe
   - clean error handling
   - no debug prints except in Console transport (config-controlled)

## 2) Target SDK Parity (NPM → Dart)
We are building the full Dart equivalent of the vedatrace NPM SDK.

### Must-Have Features
- Core Logger with levels: debug, info, warn, error, fatal
- HTTP transport (POST logs array to endpoint)
- Console transport (enabled/disabled via config)
- Custom transports interface
- Child loggers (context metadata inheritance)
- Manual flush() to send pending logs
- Batching support (OPT-IN; disabled by default)
- Retry support for HTTP transport (configurable)
- SDK must not crash consumer apps: public logging methods must never throw
- Timestamp auto-included as ISO-8601 date-time string (UTC)

## 3) Constraints / Tech Stack
### Package Type
- This is a Dart package (should work in server + CLI + Flutter).
- Avoid Flutter-only dependencies unless strictly needed.
- Prefer pure Dart solutions.

### Architecture
- MVVM with modular monolith structure:
  - separate modules inside the package (core, transports, batching, retry, utils)
  - public API only via lib/vedatrace.dart exports

### State Management
- Riverpod is allowed ONLY if we ship optional Flutter integration layer later.
- Core SDK must remain framework-agnostic.

## 4) Public API Principles
- Keep API consistent and easy to document.
- Similar feel to NPM:
  - vedatrace(config) -> returns logger
  - devVedatrace(config) -> console-only logger
  - logger.child(defaultMetadata)
  - logger.flush()

### Stability Rules
- Public API changes require version bump and CHANGELOG update.
- For now, start at 0.x until stable.

## 5) Ingest API Contract (Current)
Endpoint:
- POST https://ingest.vedatrace.dev/v1/logs
Headers:
- Content-Type: application/json
- X-API-Key: <api-key>

Payload:
- JSON array of log objects.

Base schema (Dart will send):
- level: "debug" | "info" | "warn" | "error" | "fatal"
- message: string
- service: string (default from config; can override per log)
- timestamp: string (auto; ISO-8601 UTC)
- metadata: object/map (optional)

NOTE: If backend requires "warning" instead of "warn", we will support mapping while keeping Dart API as "warn".

## 6) Repo Standards
### Required Files
- README.md (complete usage + examples)
- CHANGELOG.md
- LICENSE (MIT)
- analysis_options.yaml
- example/ (working)
- test/ (meaningful coverage)

### Lockfile policy
- For a published Dart package, do NOT commit pubspec.lock.

## 7) Quality Gates
Codex MUST ensure:
- 0 analyzer issues
- consistent formatting
- unit tests for:
  - payload encoding
  - transport send behavior
  - batching flush behavior
  - retry behavior
  - child logger metadata merging
- docs match implementation

## 8) Branching & PR Discipline
- Branch naming:
  - phase/01-bootstrap
  - phase/02-core-logger
  - phase/03-transports
  - phase/04-batching
  - phase/05-retry
  - phase/06-child-loggers
  - phase/07-docs-examples
  - phase/08-ci-release
- Each phase ends with:
  - updated tests
  - updated docs if public behavior changed
  - short summary of changes

## 9) Security & Safety
- Never log or print API keys.
- Redaction feature may be added later; ensure design allows adding it without breaking API.

## 10) Deliverables
By end:
- A publish-ready Dart package on pub.dev
- GitHub Actions CI
- Tagged releases
- Clean README with parity docs
- Example app demonstrating usage
