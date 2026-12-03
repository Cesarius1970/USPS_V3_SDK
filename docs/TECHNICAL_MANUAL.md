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
- `lib/src/usps_client.dart`: `UspsClient` entry point managing configuration, auth, HTTP lifecycle, and resource sub-clients (`addresses`, `locations`, `prices`, `internationalPrices`, `tracking`, `pickup`, `scanForms`, `payments`, `labels`, `internationalLabels`, `serviceStandards`, `shippingOptions`).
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
- `lib/src/service_standards/`: `ServiceStandardsClient` (`/service-standards/v3/{estimates,standards}`, `/international-service-standard/v3/international-service-standard`).
- `lib/src/shipping_options/`: `ShippingOptionsClient` (`/shipments/v3/options/search`) combining rates and delivery commitments.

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

## 7. USPS v3 API Coverage Audit & Extension Plan

### 7.1 Coverage Summary (Verified Against `USPS/api-examples`)
- **Overall Status:** Partial coverage (~42% of official USPS v3 Postman catalog: **31 of 74** distinct endpoint operations implemented across core shipping, lookup, tracking, pickup, scan forms, payments, and labels).
- **100% Covered Domains:**
  - **Addresses (`/addresses/v3`)**: 3/3 (`address`, `city-state`, `zipcode`)
  - **Locations (`/locations/v3`)**: 3/3 (`post-office-locations`, `dropoff-locations`, `parcel-locker-locations`)
  - **Domestic Prices (`/prices/v3`)**: 5/5 (`base-rates/search`, `base-rates-list/search`, `total-rates/search`, `extra-service-rates/search`, `letter-rates/search`)
  - **International Prices (`/international-prices/v3`)**: 5/5 (`base-rates/search`, `base-rates-list/search`, `total-rates/search`, `extra-service-rates/search`, `letter-rates/search`)
  - **Tracking (`/tracking/v3`)**: 3/3 (`tracking/{trackingNumber}`, `notifications`, `proof-of-delivery`)
  - **Carrier Pickup (`/pickup/v3`)**: 5/5 (`eligibility`, create, get, update, delete)
  - **SCAN Forms (`/scan-forms/v3`)**: 1/1 (`scan-form` supporting `trackingNumbers`, `MID`, and `manifestMID`)
  - **Payments (`/payments/v3`)**: 2/2 (`payment-authorization`, `payment-account/{accountNumber}`)

### 7.2 Missing Endpoints in Partially Covered Domains
1. **OAuth 2.0 (`/oauth2/v3`, `/oauth2-oidc/v3`):**
   - `POST /oauth2/v3/token` (`authorization_code` and `refresh_token` grant types)
   - `POST /oauth2/v3/revoke`
   - `GET` / `POST /oauth2-oidc/v3/userinfo`
2. **Domestic Labels (`/labels/v3`):**
   - `POST /labels/v3/indicia`, `POST /labels/v3/indicia/imb`, `DELETE /labels/v3/indicia/imb/{imb}`
   - `POST /labels/v3/branding`, `GET /labels/v3/branding`, `GET /labels/v3/branding/{imageUUID}`, `PATCH /labels/v3/branding/{imageUUID}`, `DELETE /labels/v3/branding/{imageUUID}`
3. **International Labels (`/international-labels/v3`):**
   - `POST /international-labels/v3/indicia`

### 7.3 Unsupported USPS v3 API Groups
1. **Service Standards & Directory:** `/service-standards/v3/{estimates,standards}`, `/international-service-standard/v3/international-service-standard`, `/service-standards-directory/v3/{zip5Codes,reporter}`, `/service-standards-files/v3/files` (+ signed URL).
2. **Shipping Options:** `POST /shipments/v3/options/search`.
3. **Containers & PMOD:** `/containers/v3/containers` (create, add/remove packages, manifest) and `/pmod/v3/pmod/{create,manifest}`.
4. **FAST Appointments:** `/fast-appointments/v3/{appointment-availability,fast-appointments/appointment}`.
5. **Adjustments & Disputes:** `GET /adjustments/v3/adjustments/{CRID}/{trackingNumber}/{eventType}`, `POST /disputes/v3/dispute`.
6. **Informed Delivery Campaigns:** Mail campaigns (9 endpoints) and Package campaigns (6 endpoints) under `/informed-delivery-campaigns` and `/informed-delivery-package-campaigns`.
7. **Ship Enrollment:** `POST /ship-enrollment/v3/enrollment`.

### 7.4 Improvements for Currently Covered APIs
- **Ergonomics:** Add an optional `X-Payment-Authorization-Token` provider callback on `UspsClientConfig` or `LabelsClient` so callers do not manually thread tokens across batches.
- **Types:** Strongly type `PostOfficeLocation.services` (operating hours per day of week) and `CustomsForm.restrictionType` / `contentType` as enhanced enums with `unknown` fallbacks.
- **Pagination:** Add a generic `PaginatedResponse<T>` / `Stream<T>` helper ahead of implementing `/labels/v3/branding` and Informed Delivery list endpoints.
- **Validation:** Enforce ISO 3166-1 alpha-2 format (`^[A-Z]{2}$`) on international country codes and `YYYY-MM-DD` date format checks on `mailingDate` / `pickupDate`.

### 7.5 Step-by-Step Extension Plan
1. **Phase 6 (Shipping & Delivery Estimates):** Implement `ServiceStandardsClient` (`/service-standards/v3/*`, `/international-service-standard/v3/*`) and `ShippingOptionsClient` (`/shipments/v3/options/search`).
2. **Phase 7 (Label Indicia, Branding & Pagination):** Add `PaginatedResponse<T>` helper, `/labels/v3/indicia*`, `/labels/v3/branding*`, and `/international-labels/v3/indicia`.
3. **Phase 8 (Containers & PMOD):** Implement `ContainersClient` (`/containers/v3/*`) and `PmodClient` (`/pmod/v3/*`) reusing `LabelResponse.fromHttpResponse`.
4. **Phase 9 (Adjustments, Disputes, Appointments & OAuth Extensions):** Implement `AdjustmentsClient`, `DisputesClient`, `AppointmentsClient`, token revocation, and OIDC userinfo.
5. **Phase 10 (Informed Delivery & Enrollment):** Implement `InformedDeliveryClient` and `ShipEnrollmentClient`.
