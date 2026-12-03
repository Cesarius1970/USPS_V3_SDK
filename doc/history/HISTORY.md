# Interaction History

## 1. Design Alignment & Governance Setup (`/grill-me` + Master Prompt)

**Request:**
Initialize, design, and incrementally build `usps_v3_sdk` — a strongly-typed, pure Dart client SDK for USPS v3 REST APIs following Effective Dart, strict analyzer lints, and project governance rules (interaction history, Conventional Commits, technical manual, BSD-3-Clause license, and verification gates).

**Agreed Decisions:**
- **Scope:** Pure Dart library (`dart create -t package`), no CLI binary.
- **Repository:** `https://github.com/cesarvergarab/usps_v3_sdk`
- **Git Workflow:** Initialize `main` in Phase 0, then branch `feat/<topic>` per phase and merge back to `main`.
- **SDK Constraint:** `^3.6.0` (verified locally on Dart `3.14.0`).
- **Serialization:** Manual `fromJson`/`toJson` (zero codegen).
- **Specifications:** Verify endpoints and schemas against official USPS v3 OpenAPI specs (`USPS/api-examples` and `developer.usps.com`).
- **Client API Structure:** Resource-grouped sub-clients (`client.addresses.*`, `client.tracking.*`, etc.).
- **Retry Policy:** Configurable `RetryPolicy` (default `maxRetries=3`, `initialDelay=500ms`, `maxDelay=30s`, jitter, `Retry-After` on idempotent requests).
- **Execution Pace:** One phase at a time with verification gates, documentation updates, and commit before proceeding.

## 2. Phase 0: Project Initialization & Governance Setup

**Request:**
Execute Phase 0: scaffold `usps_v3_sdk`, configure `pubspec.yaml`, `.pubignore`, `analysis_options.yaml`, `LICENSE`, `README.md`, `CHANGELOG.md`, `docs/history/HISTORY.md`, `docs/TECHNICAL_MANUAL.md`, and `.github/workflows/ci.yml`, then verify and commit.

**Summary:**
- Scaffolded pure Dart package with `dart create -t package` and initialized `main` branch.
- Configured `pubspec.yaml` (`http`, `meta`, `lints`, `test`, `sdk: ^3.6.0`, pub.dev metadata), strict `analysis_options.yaml` (`strict-casts`, `strict-inference`, `strict-raw-types`, `public_member_api_docs`), `.pubignore` (excluding `docs/history/`), and `BSD-3-Clause` `LICENSE`.
- Created `docs/history/HISTORY.md`, `docs/TECHNICAL_MANUAL.md`, and GitHub Actions CI workflow (`.github/workflows/ci.yml`).
- Passed all verification gates (`dart format`, `dart analyze --fatal-infos`, `dart test`, `dart doc`).

## 3. Phase 1: Core Client, Auth & Error Foundation

**Request:**
Execute Phase 1 on branch `feat/core-client-auth`: implement environment config, injectable `http.Client` transport, `RetryPolicy`, concurrency-safe OAuth2 token provider, `sealed class UspsException` hierarchy, `UspsClient`, and unit tests with `MockClient`.

**Summary:**
- Verified official USPS v3 base URIs (`https://apis.usps.com`, `https://apis-tem.usps.com`), `POST /oauth2/v3/token` (`client_credentials`), and USPS v3 `ErrorMessage` envelope schema.
- Implemented `UspsEnvironment`, `UspsClientConfig` (with redacted `toString()`), and `RetryPolicy` (idempotent-only retries, exponential backoff + jitter, `Retry-After`).
- Implemented `sealed class UspsException` (`UspsApiException`, `UspsRateLimitException`, `UspsAuthException`, `UspsTransportException`, `UspsValidationException`) and `parseUspsErrorResponse`.
- Implemented `OAuthToken`, concurrency-safe `OAuthTokenProvider` (in-flight refresh deduplication), `UspsHttpTransport` (401 refresh-once + idempotent retry), and `UspsClient` (`close()` lifecycle).
- Added unit tests in `test/core/` using `MockClient` and passed all verification gates.

## 4. Phase 2: Read-Only & Lookup APIs

**Request:**
Execute Phase 2 on branch `feat/lookup-apis`: implement Addresses, Locations, and Domestic & International Prices modules with strongly-typed models, validation, and unit tests.

**Summary:**
- Verified endpoints and schemas against official `USPS/api-examples` Postman collection and sample JSON payloads.
- Implemented `AddressesClient` (`/addresses/v3/address`, `/addresses/v3/city-state`, `/addresses/v3/zipcode`) with `DpvConfirmation` and client-side validation.
- Implemented `LocationsClient` (`/locations/v3/post-office-locations`, `/locations/v3/dropoff-locations`, `/locations/v3/parcel-locker-locations`).
- Implemented `PricesClient` (`/prices/v3/*`) and `InternationalPricesClient` (`/international-prices/v3/*`) covering base rates, base rates list, total rates, extra service rates, and letter rates with enhanced enums and unknown-value fallbacks.
- Wired sub-clients onto `UspsClient`, added mocked unit tests in `test/addresses/`, `test/locations/`, and `test/prices/`, and passed all verification gates.

## 5. Phase 3: Tracking & Operational APIs

**Request:**
Execute Phase 3 on branch `feat/tracking-pickup-scan`: implement Tracking, Carrier Pickup, and Scan Forms modules with UTC `DateTime` normalization, unknown enum fallback handling, and unit tests.

**Summary:**
- Verified Tracking, Carrier Pickup, and SCAN Form v3 endpoints and multipart response fixtures from `USPS/api-examples`.
- Implemented `TrackingClient` (`/tracking/v3/tracking/{trackingNumber}`, `/notifications`, `/proof-of-delivery`) with UTC timestamp normalization and `TrackingStatusCategory.unknown` fallback.
- Implemented `PickupClient` (`/pickup/v3/carrier-pickup/eligibility`, create, get, update, cancel).
- Implemented `ScanFormsClient` (`/scan-forms/v3/scan-form`) and `multipart_parser.dart` to decode multipart JSON + binary/base64 PDF/TIFF `Uint8List` payloads.
- Wired sub-clients onto `UspsClient`, added tests in `test/operational/tracking_pickup_scan_test.dart`, and passed all verification gates.

## 6. Phase 4: Transactional Labels & Binary Payloads

**Request:**
Execute Phase 4 on branch `feat/labels-payments`: implement Payments/Account Tokens, Domestic Labels, International Labels, and Label Cancellation/Reprint/Edit with `Uint8List` binary payload support and unit tests.

**Summary:**
- Verified Payments, Domestic Labels, and International Labels v3 endpoints and `X-Payment-Authorization-Token` header semantics against `USPS/api-examples`.
- Implemented `PaymentsClient` (`/payments/v3/payment-authorization`, `/payments/v3/payment-account/{accountNumber}`) with secret redaction in `PaymentAuthorizationToken.toString()`.
- Implemented `DomesticLabelsClient` (`createLabel`, `editLabel` via JSON Patch, `reprintLabel`, `cancelLabel`) and `InternationalLabelsClient` (`createLabel`, `reprintLabel`, `cancelLabel`) sharing `LabelResponse.fromHttpResponse` for multipart/base64/JSON `Uint8List` label & receipt extraction.
- Wired `payments`, `labels`, and `internationalLabels` onto `UspsClient`, added tests in `test/labels/labels_and_payments_test.dart`, and passed all verification gates.

## 7. Phase 5: Hardening, Examples & 100% Coverage Audit

**Request:**
Execute Phase 5 on branch `docs/audit`: add runnable `example/example.dart`, verify `dart pub publish --dry-run` excludes `docs/history/`, and perform a plan-only 100% USPS v3 API coverage audit.

**Summary:**
- Replaced template example with runnable `example/example.dart` (gracefully handles missing env vars and runs Sandbox address validation + tracking when credentials are set).
- Updated `.pubignore` to exclude `doc/api/` alongside `docs/history/`, reducing dry-run archive size to 48 KB with `docs/history/` excluded.
- Audited implemented SDK against the official `USPS/api-examples` Postman catalog (31/74 operations covered; 100% coverage on Addresses, Locations, Domestic/International Prices, Tracking, Carrier Pickup, SCAN Forms, and Payments).
- Recorded missing endpoints, ergonomics/type improvements, and a 5-phase extension plan in `docs/TECHNICAL_MANUAL.md`.

## 8. Phase 6: Service Standards & Shipping Options

**Request:**
Execute Phase 6 only on branch `feat/service-standards-shipping-options`: implement Service Standards (Domestic & International) and Shipping Options.

**Summary:**
- Verified endpoints and schemas against `USPS/api-examples` (`GET /service-standards/v3/estimates`, `GET /service-standards/v3/standards`, `GET /international-service-standard/v3/international-service-standard`, `POST /shipments/v3/options/search`).
- Implemented `ServiceStandardsClient` and `ShippingOptionsClient` with immutable models and client-side validation.
- Wired `serviceStandards` and `shippingOptions` onto `UspsClient`, added tests in `test/shipping/service_standards_and_options_test.dart`, and passed all verification gates.

## 9. Repository Assignment

**Request:**
Assign the project to `https://github.com/Cesarius1970/USPS_V3_SDK.git`.

**Summary:**
- Updated `pubspec.yaml` (`repository`, `homepage`, `issue_tracker`) to `https://github.com/Cesarius1970/USPS_V3_SDK`.
- Configured Git `origin` remote to `https://github.com/Cesarius1970/USPS_V3_SDK.git`.

## 10. GitHub & pub.dev Standards Refactor

**Request:**
Refactor files to comply with GitHub and `pub.dev` standards.

**Summary:**
- Renamed `docs/` to `doc/` (`doc/TECHNICAL_MANUAL.md`, `doc/history/HISTORY.md`) and updated `.pubignore` (`doc/history/`, `doc/api/`) to satisfy `pub.dev` singular `doc/` layout convention with zero warnings.
- Upgraded `README.md` with CI/license badges, feature summary, installation, and quick-start guide.
- Upgraded `CHANGELOG.md` to Keep a Changelog `0.1.0` format.
- Verified `dart format`, `dart analyze --fatal-infos`, `dart test`, `dart doc`, and `dart pub publish --dry-run` (0 warnings).
