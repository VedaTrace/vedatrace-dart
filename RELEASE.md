# Release Guide

## 1) Prepare release changes

1. Ensure all phase work is merged.
2. Update `CHANGELOG.md` for the release version.
3. Bump `version` in `pubspec.yaml`.

## 2) Verify quality gates

Run locally:

```bash
dart format --set-exit-if-changed .
dart analyze
dart test
dart pub publish --dry-run
```

CI must be green for:

- format
- analyze
- test

## 3) Tagging

1. Commit release changes.
2. Create annotated tag matching version (example: `v0.1.0`).
3. Push commit and tag.

## 4) Publish

1. Authenticate with pub.dev account:
   ```bash
   dart pub login
   ```
2. Publish:
   ```bash
   dart pub publish
   ```

## 5) Post-release

- Create GitHub release notes from `CHANGELOG.md`.
- Start next development cycle by preparing the next unreleased changelog section.
