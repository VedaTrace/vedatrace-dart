# Contributing

Thanks for contributing to `vedatrace`.

## Development setup

1. Install Dart SDK compatible with `pubspec.yaml`.
2. Install dependencies:
   ```bash
   dart pub get
   ```

## Required checks

Run all checks before opening a PR:

```bash
dart format --set-exit-if-changed .
dart analyze
dart test
```

## Branching guidance

- Use phase/task branches (for example: `phase/06-child-loggers`).
- Keep changes scoped to one phase when possible.
- Add or update tests for behavioral changes.
- Update docs/changelog when public behavior changes.

## Pull requests

- Explain what changed and why.
- Include test coverage for new behavior.
- Ensure CI is green (format/analyze/test).
