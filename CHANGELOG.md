# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2026-12-02

### Added
- Core `UspsClient`, `UspsClientConfig`, `UspsEnvironment` (`production`, `sandbox`, `custom`), `RetryPolicy`, and `OAuthTokenProvider` (`client_credentials` with concurrency-safe refresh).
- `sealed class UspsException` hierarchy (`UspsApiException`, `UspsRateLimitException`, `UspsAuthException`, `UspsTransportException`, `UspsValidationException`).
- `AddressesClient` (`/addresses/v3/address`, `/city-state`, `/zipcode`).
- `LocationsClient` (`/locations/v3/post-office-locations`, `/dropoff-locations`, `/parcel-locker-locations`).
- `PricesClient` and `InternationalPricesClient` (`/prices/v3/*`, `/international-prices/v3/*`).
- `TrackingClient` (`/tracking/v3/tracking/*`, `/notifications`, `/proof-of-delivery`).
- `PickupClient` (`/pickup/v3/carrier-pickup/*`).
- `ScanFormsClient` (`/scan-forms/v3/scan-form`) with multipart PDF/TIFF extraction.
- `PaymentsClient` (`/payments/v3/payment-authorization`, `/payment-account/*`).
- `DomesticLabelsClient` and `InternationalLabelsClient` (`/labels/v3/*`, `/international-labels/v3/*`) with `Uint8List` binary payload decoding.
- `ServiceStandardsClient` and `ShippingOptionsClient` (`/service-standards/v3/*`, `/international-service-standard/v3/*`, `/shipments/v3/options/search`).
