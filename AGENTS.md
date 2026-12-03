# usps_v3_sdk

Pure Dart client SDK (`^3.6.0`, no Flutter dependency) for USPS v3 REST APIs, managed with `dart pub`.

## WHERE TO LOOK

- For architecture diagrams, auth/retry flows, and the USPS v3 coverage audit, see `doc/TECHNICAL_MANUAL.md`.
- For the public package surface, see `lib/usps_v3_sdk.dart`.
- For client lifecycle and sub-client wiring, see `lib/src/usps_client.dart`.

## INVARIANTS

- Keep `lib/usps_v3_sdk.dart` exports explicit via `show`; never export `lib/src/core/` transport, auth, JSON, or multipart internals publicly.
- Keep `UspsClient.transport` annotated `@internal` and `UspsClient.tokenProvider` plus `clock`/`delay`/`random` constructor parameters annotated `@visibleForTesting`.
- Define all public models and sub-clients as `final class` (and exceptions under `sealed class UspsException`), wrapping exposed collections with `List.unmodifiable` or `Map.unmodifiable`.
- Implement serialization manually (`fromJson`/`toJson`/`toQueryParameters`) without codegen, preserving exact USPS casing (`ZIPCode`, `originZIPCode`, `SKU`, `CRID`, `MID`, `uniqueMailPieceId` vs `uniqueMailPieceID`).
- Include an `unknown` enum value with a normalizing `fromValue`/`fromCode` factory on every USPS API enum, and normalize parsed timestamps to UTC via `parseUtcDateTime`.
- Validate request models via `validate()` throwing `UspsValidationException` before calling `UspsHttpTransport`.
- Route multipart or binary endpoints through `UspsHttpTransport.sendRaw` and `parseMultipartResponse`, which splits payloads under `latin1` before decoding JSON parts as UTF-8 and binary/base64 parts via `decodeBinaryPayload`.
- Close the underlying `http.Client` in `UspsClient.close()` only when `ownsHttpClient` is `true` (`httpClient == null`).

## CONVENTIONS

- Use singular `doc/` (not `docs/`) for documentation per `pub.dev` layout rules, and keep `doc/history/` and `doc/api/` excluded in `.pubignore`.
- Record each phase or significant change as a numbered entry in `doc/history/HISTORY.md` and update `doc/TECHNICAL_MANUAL.md` when architecture or public APIs change.
- Commit with Conventional Commits (`feat(<scope>):`, `fix:`, `docs:`, `chore:`) on `feat/<topic>` or `docs/<topic>` branches merged to `main`.

## ANTI-PATTERNS

- Do not retry non-idempotent HTTP methods (`POST`, `PATCH`) in `RetryPolicy`; only a single `401` token refresh (`attempt--`) retries across all methods.
- Do not include `clientSecret`, `accessToken`, or `paymentAuthorizationToken` in `toString()` overrides or thrown exceptions.
- Do not construct `MockClient` responses containing non-ASCII characters via `http.Response(body, 200)` without `headers: {'content-type': 'application/json; charset=utf-8'}` (or `http.Response.bytes`), because `package:http` defaults to `latin1` while `UspsRawResponse.body` decodes UTF-8.

## VALIDATION

- Run all CI gates before committing:
  - `dart format --output=none --set-exit-if-changed .`
  - `dart analyze --fatal-infos`
  - `dart test`
  - `dart doc`
- Run `dart pub publish --dry-run` when changing `pubspec.yaml`, `.pubignore`, `doc/`, or `example/`, and require 0 warnings.
