import 'dart:io';

import 'package:usps_v3_sdk/usps_v3_sdk.dart';

Future<void> main() async {
  final clientId = Platform.environment['USPS_CLIENT_ID'];
  final clientSecret = Platform.environment['USPS_CLIENT_SECRET'];

  if (clientId == null ||
      clientId.isEmpty ||
      clientSecret == null ||
      clientSecret.isEmpty) {
    stdout.writeln(
      'Set USPS_CLIENT_ID and USPS_CLIENT_SECRET to run live Sandbox calls.',
    );
    stdout.writeln(
      'Example: USPS_CLIENT_ID=... USPS_CLIENT_SECRET=... '
      'dart run example/example.dart',
    );
    return;
  }

  final client = UspsClient(
    UspsClientConfig(
      clientId: clientId,
      clientSecret: clientSecret,
      environment: UspsEnvironment.sandbox,
    ),
  );

  try {
    final address = await client.addresses.validateAddress(
      const AddressValidationRequest(
        streetAddress: '3120 M St',
        secondaryAddress: 'NW',
        city: 'Washington',
        state: 'DC',
      ),
    );
    stdout.writeln(
      'Validated: ${address.address.streetAddress}, '
      '${address.address.city}, ${address.address.state} '
      '${address.address.zipCode}-${address.address.zipPlus4}',
    );

    final tracking = await client.tracking.getStatus(
      '9400111899223344556677',
      expand: TrackingExpand.summary,
    );
    stdout.writeln(
      'Tracking ${tracking.trackingNumber}: ${tracking.statusCategory.value}',
    );
  } on UspsException catch (e) {
    stderr.writeln('USPS SDK error: $e');
    exitCode = 1;
  } finally {
    client.close();
  }
}
