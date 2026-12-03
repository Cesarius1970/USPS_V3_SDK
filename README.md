# usps_v3_sdk

[![CI](https://github.com/Cesarius1970/USPS_V3_SDK/actions/workflows/ci.yml/badge.svg)](https://github.com/Cesarius1970/USPS_V3_SDK/actions/workflows/ci.yml)
[![License: BSD-3-Clause](https://img.shields.io/badge/License-BSD_3--Clause-blue.svg)](LICENSE)

Strongly-typed, pure Dart client SDK for the USPS v3 REST APIs — compatible with CLI, backend servers, and Flutter.

## Features

- **OAuth 2.0 (`client_credentials`):** Automatic token caching, proactive refresh, and concurrency-safe in-flight refresh deduplication.
- **Resilient Transport:** Injectable `http.Client`, configurable `RetryPolicy` with exponential backoff + jitter on idempotent methods, `429 Retry-After` support, and automatic `401` token refresh-and-retry.
- **Strong Typing & Sealed Errors:** Immutable `final class` models, enhanced enums with `unknown` fallbacks, `Uint8List` binary label/SCAN form payloads, and a `sealed class UspsException` hierarchy.
- **Supported USPS v3 APIs:**
  - `client.addresses` — Address validation (DPV/CASS), city/state lookup, ZIP lookup
  - `client.locations` — Post Office, drop-off, and parcel locker locators
  - `client.prices` & `client.internationalPrices` — Base, list, total, extra service, and letter rates
  - `client.tracking` — Tracking status/events (UTC normalized), notifications, proof of delivery
  - `client.pickup` — Carrier Pickup eligibility, schedule, get, update, cancel
  - `client.scanForms` — PS Form 5630 SCAN form generation (multipart PDF/TIFF)
  - `client.payments` — Payment authorization tokens and account inquiry
  - `client.labels` & `client.internationalLabels` — Label creation, edit (JSON Patch), reprint, cancel/refund
  - `client.serviceStandards` — Domestic estimates/standards and international service standards
  - `client.shippingOptions` — Combined rates and delivery commitments

## Installation

```bash
dart pub add usps_v3_sdk
```

## Quick Start

```dart
import 'package:usps_v3_sdk/usps_v3_sdk.dart';

Future<void> main() async {
  final client = UspsClient(
    UspsClientConfig(
      clientId: 'your-client-id',
      clientSecret: 'your-client-secret',
      environment: UspsEnvironment.sandbox,
    ),
  );

  try {
    final result = await client.addresses.validateAddress(
      const AddressValidationRequest(
        streetAddress: '3120 M St',
        secondaryAddress: 'NW',
        city: 'Washington',
        state: 'DC',
      ),
    );
    print('${result.address.zipCode}-${result.address.zipPlus4}');
  } on UspsException catch (e) {
    print('USPS error: $e');
  } finally {
    client.close();
  }
}
```

See [example/example.dart](example/example.dart) and [doc/TECHNICAL_MANUAL.md](doc/TECHNICAL_MANUAL.md) for architecture details and API coverage.

## Verification

```bash
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart test
dart doc
```

## License

BSD-3-Clause — see [LICENSE](LICENSE).
