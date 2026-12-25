# Changelog Kit

Development-stage release-notes toolkit for Dart and Flutter apps. This monorepo contains:

- [changelog_kit_dart](changelog_kit_dart): fetches a JSON release note, deduplicates the last seen version using a local cache, and emits it on a stream.
- [changelog_kit_flutter](changelog_kit_flutter): experimental Material dialog, sheet, and custom-listener wrappers around the Dart package.

The packages are not published on pub.dev as of 2026-12-25. Use a local checkout for development only; the Flutter package currently uses a relative path dependency. The license files are placeholders, not an open-source license. A license must be chosen by the rights holder before distribution.

## Release checklist

- [ ] Owner confirms licensing and package naming/distribution.
- [ ] Verify Flutter SDK constraints and package resolution; declare a release-ready dependency strategy.
- [ ] Remove nested MaterialApp ownership and test navigator/context behavior for dialogs, bottom sheets and custom listeners.
- [ ] Dispose Flutter stream subscriptions/controllers, handle changes to endpoint/configuration, and avoid marking release notes seen if no presentation consumes them.
- [ ] Design durable platform-specific storage instead of relying on a temporary directory; verify native and web behavior separately.
- [ ] Add Flutter widget and integration tests, including rebuilds/disposal, route changes, and long Markdown/plain-text content. Decide explicit semantics for versions, current installed app version, version rollback, and user acknowledgement.
- [ ] Replace the example's remote mock URL with deterministic local fixtures.
- [ ] Run package analysis/tests and publication dry runs, after resolving the license and release blockers.

This repository does not yet claim production deployment, cross-platform readiness, or current-version-aware release filtering.
