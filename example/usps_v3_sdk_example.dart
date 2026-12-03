import 'package:usps_v3_sdk/usps_v3_sdk.dart';

void main() {
  final client = UspsClient(
    UspsClientConfig(
      clientId: 'your-client-id',
      clientSecret: 'your-client-secret',
      environment: UspsEnvironment.sandbox,
    ),
  );
  print('Initialized client for ${client.config.environment}');
  client.close();
}
