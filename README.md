# usps_v3_sdk

Strongly-typed, pure Dart client SDK for the USPS v3 REST APIs.

## Status

Phase 0 initialization complete. Core client, authentication, and resource modules will be added incrementally.

## Verification

```bash
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart test
dart doc
```
