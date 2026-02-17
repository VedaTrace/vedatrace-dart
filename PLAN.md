# VedaTrace Dart/Flutter SDK — Execution Plan (Phases)

## Phase 0 — Repo Bootstrap (Foundation)
Deliverables:
- Create Dart package scaffold (dart create -t package vedatrace)
- Add MIT LICENSE, README skeleton, CHANGELOG, analysis_options.yaml
- Add .gitignore (no pubspec.lock committed)
- Add basic CI (format/analyze/test)

Exit criteria:
- CI green
- package builds, tests run

---

## Phase 1 — Core Domain Model
Deliverables:
- Define LogLevel enum + mapping rules (warn vs warning backend mapping)
- Define LogEntry model + JSON serialization
- Define VedatraceConfig model
- Define internal safe execution utility (never throw from public API)

Exit criteria:
- Unit tests for LogEntry serialization + timestamps
- Public exports minimal and stable

---

## Phase 2 — Logger API (No Transports Yet)
Deliverables:
- vedatrace(config) factory returns Logger
- devVedatrace(config) factory returns Logger in console-only mode
- Logger methods: debug/info/warn/error/fatal
- Internal pipeline builds LogEntry safely

Exit criteria:
- Tests validate:
  - no-throw behavior
  - correct LogEntry creation
  - metadata merge behavior (base config + per-call)

---

## Phase 3 — Transport System (Console + HTTP)
Deliverables:
- Transport interface (send(List<LogEntry>) and optional dispose)
- ConsoleTransport:
  - enabled/disabled via config
  - structured formatting
- HttpTransport:
  - endpoint config default: https://ingest.vedatrace.dev/v1/logs
  - headers: Content-Type + X-API-Key
  - sends array payload
  - never throws to caller; calls onError

Exit criteria:
- Tests using mock HTTP client
- Console transport tests (format expectations)

---

## Phase 4 — Batching (Opt-in)
Deliverables:
- Log buffer queue
- batchSize + flushInterval config
- background timer scheduler
- flush() to force send
- ensure safe shutdown/cleanup

Exit criteria:
- Tests:
  - flush on batchSize reached
  - flush on interval
  - flush clears queue on success
  - flush keeps or drops on failure (explicit policy)

---

## Phase 5 — Retry Policy (HTTP)
Deliverables:
- RetryPolicy implementation:
  - maxRetries
  - retryDelay
  - optional backoff strategy
- HttpTransport uses retry policy when sending fails

Exit criteria:
- Tests:
  - retries happen as expected
  - stops after maxRetries
  - onError invoked

---

## Phase 6 — Child Loggers
Deliverables:
- logger.child(defaultMetadata) returns a new logger with inherited context
- precedence rules:
  - base config defaults < parent child defaults < per-call metadata
- service override per-call supported

Exit criteria:
- Tests validate metadata merging + service override

---

## Phase 7 — Documentation + Examples
Deliverables:
- README parity with NPM:
  - install
  - quick start
  - config
  - batching
  - retry
  - child loggers
  - custom transports
  - manual flush
- example/ demonstrating:
  - basic logger
  - dev logger
  - batching + flush

Exit criteria:
- example runs
- docs match code

---

## Phase 8 — Release & Publish Readiness
Deliverables:
- GitHub workflows:
  - test/format/analyze
  - publish dry-run
  - tag/release guidelines
- pub.dev readiness:
  - dart pub publish --dry-run clean
  - topics + repository metadata
  - stable versioning strategy
- Add RELEASE.md guide for maintainers

Exit criteria:
- dry-run passes
- repo ready for pub.dev publish

---

## Operating Principle
We do not move to the next phase until:
- tests are added for the current phase
- CI passes
- no analyzer warnings
- docs updated if behavior is public-facing
