# `usps_v3_sdk` Technical Manual

## 1. Overview

`usps_v3_sdk` is a pure Dart client SDK for the USPS v3 REST API ecosystem, compatible with CLI, server, and Flutter applications.

## 2. Architecture

```mermaid
flowchart LR
  App["Caller / App"] --> Client["UspsClient"]
  Client --> Auth["OAuthTokenProvider"]
  Client --> Transport["UspsHttpTransport + RetryPolicy"]
  Auth --> Http["package:http Client"]
  Transport --> Http
```

### Module Layout
- `lib/usps_v3_sdk.dart`: Public entrypoint exporting all public types and clients.
- `lib/src/usps_client.dart`: `UspsClient` entry point managing configuration, auth, HTTP lifecycle, and resource sub-clients (`addresses`, `locations`, `prices`, `internationalPrices`, `tracking`, `pickup`, `scanForms`, `payments`, `labels`, `internationalLabels`).
- `lib/src/core/`:
  - `usps_environment.dart`: `UspsEnvironment` (`production`, `sandbox`, `custom`).
  - `usps_client_config.dart`: `UspsClientConfig` with redacted `toString()`.
  - `retry_policy.dart`: `RetryPolicy` (idempotency rules, exponential backoff + jitter, `Retry-After`).
  - `usps_exception.dart` & `error_parser.dart`: `sealed class UspsException` hierarchy and USPS error envelope parser.
  - `oauth_token.dart` & `oauth_token_provider.dart`: `OAuthToken` and concurrency-safe `OAuthTokenProvider`.
  - `usps_http_transport.dart`: `UspsHttpTransport` (`sendJson`, `sendRaw`, 401 refresh-and-retry, idempotent retries).
  - `json_helpers.dart` & `multipart_parser.dart`: Internal JSON conversion, UTC `DateTime` normalization, and `multipart/*` binary/base64 payload parsing.
- `lib/src/addresses/`: `AddressesClient` (`/addresses/v3/address`, `/addresses/v3/city-state`, `/addresses/v3/zipcode`) and immutable models (`PostalAddress`, `DpvConfirmation`, etc.).
- `lib/src/locations/`: `LocationsClient` (`/locations/v3/post-office-locations`, `/locations/v3/dropoff-locations`, `/locations/v3/parcel-locker-locations`) and facility models.
- `lib/src/prices/`: `PricesClient` (`/prices/v3/...`), `InternationalPricesClient` (`/international-prices/v3/...`), enhanced enums (`MailClass`, `ProcessingCategory`, `PriceType`, `DestinationEntryFacilityType`, `AccountType`), and rate models.
- `lib/src/tracking/`: `TrackingClient` (`/tracking/v3/tracking/{trackingNumber}`, notifications, proof of delivery) with UTC timestamp normalization and `TrackingStatusCategory` fallback.
- `lib/src/pickup/`: `PickupClient` (`/pickup/v3/carrier-pickup/...`: eligibility, create, get, update, cancel).
- `lib/src/scan_forms/`: `ScanFormsClient` (`/scan-forms/v3/scan-form`) with `multipart/*` JSON + binary `Uint8List` PDF/TIFF extraction.
- `lib/src/payments/`: `PaymentsClient` (`/payments/v3/payment-authorization`, `/payments/v3/payment-account/{accountNumber}`) with redacted `PaymentAuthorizationToken.toString()`.
- `lib/src/labels/`: `DomesticLabelsClient` (`/labels/v3/label`, edit, reprint, cancel) and `InternationalLabelsClient` (`/international-labels/v3/international-label`, reprint, cancel) with `LabelResponse.fromHttpResponse` handling multipart/base64/JSON label & receipt payloads (`Uint8List`).

## 3. Authentication Flow

- Uses OAuth 2.0 `client_credentials` against `POST /oauth2/v3/token` with JSON body (`client_id`, `client_secret`, `grant_type`).
- `OAuthTokenProvider` caches the active `OAuthToken` in memory and proactively refreshes when within `tokenRefreshBuffer` (default 5 minutes).
- Concurrent callers share a single `_inFlightRefresh` `Future<OAuthToken>` so only one token request is dispatched.
- On `401 Unauthorized` from a resource endpoint, `UspsHttpTransport` invalidates the cached token, forces a refresh once, and retries the request once.
- `OAuthToken.toString()` and `UspsClientConfig.toString()` redact secrets and bearer tokens.

## 4. Error Hierarchy

```mermaid
classDiagram
  UspsException <|-- UspsApiException
  UspsException <|-- UspsAuthException
  UspsException <|-- UspsTransportException
  UspsException <|-- UspsValidationException
  UspsApiException <|-- UspsRateLimitException
```

- `UspsApiException`: Structured USPS resource error (`apiVersion`, `errorCode`, `List<UspsErrorDetail> errors`, `rawBody`).
- `UspsRateLimitException`: `429 Too Many Requests` with parsed `Duration? retryAfter`.
- `UspsAuthException`: OAuth2 `invalid_client` / `401` / auth payload errors.
- `UspsTransportException`: Timeouts (`isTimeout`) and `http.ClientException` or JSON decode failures.
- `UspsValidationException`: Client-side request validation failures prior to HTTP dispatch.

## 5. Retry & Rate-Limit Mechanics

- Only idempotent HTTP methods (`GET`, `HEAD`, `PUT`, `DELETE`, `OPTIONS`) are retried automatically.
- Non-idempotent `POST` requests are never retried by `RetryPolicy` (except the single `401` token-refresh retry).
- Retryable status codes: `429`, `500`, `502`, `503`, `504`, plus `TimeoutException` and `http.ClientException`.
- `429` responses honor numeric or HTTP-date `Retry-After` headers when `respectRetryAfter` is enabled, capped by `RetryPolicy.maxDelay`.

## 6. Verification Gates

Every phase must pass:
- `dart format --output=none --set-exit-if-changed .`
- `dart analyze --fatal-infos`
- `dart test`
- `dart doc`
