# `usps_v3_sdk` Technical Manual

## 1. Overview

`usps_v3_sdk` is a pure Dart client SDK for the USPS v3 REST API ecosystem, compatible with CLI, server, and Flutter applications.

## 2. Architecture (Planned)

```mermaid
flowchart LR
  App["Caller / App"] --> Client["UspsClient"]
  Client --> Auth["OAuth2 TokenProvider"]
  Client --> Transport["HTTP Transport + RetryPolicy"]
  Client --> Modules["Resource Clients\n(addresses, locations, prices,\ntracking, pickup, scanForms,\nlabels, payments)"]
  Transport --> Http["package:http Client"]
```

### Module Layout
- `lib/usps_v3_sdk.dart`: Public entrypoint exporting all public types and clients.
- `lib/src/`: Internal implementation modules (config, auth, transport, exceptions, models, resource clients).

## 3. Authentication Flow (Phase 1)
OAuth 2.0 `client_credentials` with in-memory token caching, expiration buffer, and concurrency-safe deduplicated refresh.

## 4. Error Hierarchy (Phase 1)
`sealed class UspsException implements Exception` covering API errors (HTTP status + USPS error details), authentication errors, rate-limit metadata, and transport failures.

## 5. Retry & Rate-Limit Mechanics (Phase 1)
Configurable `RetryPolicy` with exponential backoff and jitter for `429 Too Many Requests` (`Retry-After`) and transient `5xx` responses on idempotent operations.

## 6. Verification Gates

Every phase must pass:
- `dart format --output=none --set-exit-if-changed .`
- `dart analyze --fatal-infos`
- `dart test`
- `dart doc`
