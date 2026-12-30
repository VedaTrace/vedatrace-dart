## 0.1.1

- Update the package `homepage`, `repository`, and `issue_tracker` links to the VedaTrace organization. No code changes.

## 0.1.0

- Phase 0: bootstrap Dart package scaffold, CI, and initial smoke test.
- Phase 1: core domain models (`LogLevel`, `LogEntry`, `VedatraceConfig`) and safe execution utility.
- Phase 2: logger API and factories (`vedatrace`, `devVedatrace`) with safe logging methods.
- Phase 3: transport system with console, HTTP, and custom transport support.
- Phase 4: opt-in batching queue and periodic/manual flush behavior.
- Phase 5: HTTP retry policy (`maxRetries`, `retryDelay`) with fixed-delay retries.
- Phase 6: child loggers with shared runtime engine and metadata inheritance precedence.
- Phase 7: README/API docs and runnable example updates for parity documentation.
