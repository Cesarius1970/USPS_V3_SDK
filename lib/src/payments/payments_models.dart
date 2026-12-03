import '../core/json_helpers.dart';
import '../core/usps_exception.dart';
import '../prices/prices_enums.dart';

/// Role name in a USPS payment authorization request.
enum PaymentRoleName {
  /// Party paying for the postage.
  payer('PAYER'),

  /// Party owning the shipping label.
  labelOwner('LABEL_OWNER'),

  /// Party owning the manifest.
  manifestOwner('MANIFEST_OWNER'),

  /// Party whose rates apply.
  ratePayer('RATE_PAYER'),

  /// Unrecognized role name.
  unknown('UNKNOWN');

  /// Raw USPS API string value.
  final String value;

  const PaymentRoleName(this.value);

  /// Parses a [PaymentRoleName] from a raw USPS string.
  factory PaymentRoleName.fromValue(String? raw) {
    if (raw == null) return PaymentRoleName.unknown;
    final normalized = raw.trim().toUpperCase();
    for (final entry in values) {
      if (entry.value == normalized) return entry;
    }
    return PaymentRoleName.unknown;
  }
}

/// Account role entry for `POST /payments/v3/payment-authorization`.
final class PaymentRole {
  /// Role in the transaction (e.g. [PaymentRoleName.payer]).
  final PaymentRoleName roleName;

  /// Customer Registration ID (CRID).
  final String crid;

  /// Mailer ID (MID).
  final String mid;

  /// Manifest MID, if applicable.
  final String? manifestMid;

  /// Payment account type (e.g. [AccountType.eps]).
  final AccountType accountType;

  /// Payment account number.
  final String accountNumber;

  /// Creates a [PaymentRole].
  const PaymentRole({
    required this.roleName,
    required this.crid,
    required this.mid,
    this.manifestMid,
    required this.accountType,
    required this.accountNumber,
  });

  /// Parses a [PaymentRole] from a JSON map.
  factory PaymentRole.fromJson(Map<String, dynamic> json) => PaymentRole(
        roleName: PaymentRoleName.fromValue(json['roleName']?.toString()),
        crid: json['CRID']?.toString() ?? '',
        mid: json['MID']?.toString() ?? '',
        manifestMid: json['manifestMID']?.toString(),
        accountType: AccountType.fromValue(json['accountType']?.toString()),
        accountNumber: json['accountNumber']?.toString() ?? '',
      );

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'roleName': roleName.value,
        'CRID': crid,
        'MID': mid,
        'manifestMID': manifestMid,
        'accountType': accountType.value,
        'accountNumber': accountNumber,
      });
}

/// Request body for `POST /payments/v3/payment-authorization`.
final class PaymentAuthorizationRequest {
  /// Payment roles participating in the label transaction.
  final List<PaymentRole> roles;

  /// Creates a [PaymentAuthorizationRequest].
  const PaymentAuthorizationRequest({required this.roles});

  /// Validates that [roles] is non-empty.
  void validate() {
    if (roles.isEmpty) {
      throw const UspsValidationException(
        'roles must not be empty.',
        field: 'roles',
      );
    }
  }

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'roles': roles.map((r) => r.toJson()).toList(growable: false),
      };
}

/// Payment authorization token returned by `POST /payments/v3/payment-authorization`.
///
/// [toString] redacts [paymentAuthorizationToken] to prevent secret leakage.
final class PaymentAuthorizationToken {
  /// Token passed in the `X-Payment-Authorization-Token` header on label calls.
  final String paymentAuthorizationToken;

  /// Echoed roles associated with this token.
  final List<PaymentRole> roles;

  /// Creates a [PaymentAuthorizationToken].
  PaymentAuthorizationToken({
    required this.paymentAuthorizationToken,
    List<PaymentRole> roles = const [],
  }) : roles = List<PaymentRole>.unmodifiable(roles);

  /// Parses a [PaymentAuthorizationToken] from a JSON map.
  factory PaymentAuthorizationToken.fromJson(Map<String, dynamic> json) =>
      PaymentAuthorizationToken(
        paymentAuthorizationToken:
            json['paymentAuthorizationToken']?.toString() ?? '',
        roles: asJsonList(
          json['roles'],
        )
            .map(asJsonMap)
            .whereType<Map<String, dynamic>>()
            .map(PaymentRole.fromJson)
            .toList(),
      );

  @override
  String toString() => 'PaymentAuthorizationToken(roles: ${roles.length}, '
      'paymentAuthorizationToken: ***)';
}

/// Request parameters for `GET /payments/v3/payment-account/{accountNumber}`.
final class PaymentAccountInquiryRequest {
  /// Payment account number to inspect.
  final String accountNumber;

  /// Account type (e.g. [AccountType.eps]).
  final AccountType accountType;

  /// Optional postage amount to check for sufficient funds.
  final double? amount;

  /// Creates a [PaymentAccountInquiryRequest].
  const PaymentAccountInquiryRequest({
    required this.accountNumber,
    this.accountType = AccountType.eps,
    this.amount,
  });

  /// Validates required fields before sending.
  void validate() {
    if (accountNumber.trim().isEmpty) {
      throw const UspsValidationException(
        'accountNumber is required.',
        field: 'accountNumber',
      );
    }
  }

  /// Converts parameters into HTTP query parameters.
  Map<String, dynamic> toQueryParameters() => stripNulls(<String, dynamic>{
        'accountType': accountType.value,
        'amount': amount,
      });
}

/// Response from `GET /payments/v3/payment-account/{accountNumber}`.
final class PaymentAccountInquiryResponse {
  /// Account number queried.
  final String? accountNumber;

  /// Account type.
  final AccountType accountType;

  /// Account status string, if returned.
  final String? accountStatus;

  /// Available account balance in USD, if returned.
  final double? availableBalance;

  /// Whether the account has sufficient funds for the requested amount.
  final bool? sufficientFunds;

  /// Raw response map.
  final Map<String, dynamic> raw;

  /// Creates a [PaymentAccountInquiryResponse].
  PaymentAccountInquiryResponse({
    this.accountNumber,
    this.accountType = AccountType.unknown,
    this.accountStatus,
    this.availableBalance,
    this.sufficientFunds,
    Map<String, dynamic> raw = const {},
  }) : raw = Map<String, dynamic>.unmodifiable(raw);

  /// Parses a [PaymentAccountInquiryResponse] from a JSON map.
  factory PaymentAccountInquiryResponse.fromJson(Map<String, dynamic> json) =>
      PaymentAccountInquiryResponse(
        accountNumber: json['accountNumber']?.toString(),
        accountType: AccountType.fromValue(json['accountType']?.toString()),
        accountStatus: json['accountStatus']?.toString(),
        availableBalance: asDouble(
          json['availableBalance'] ?? json['balance'],
        ),
        sufficientFunds: asBool(json['sufficientFunds']),
        raw: json,
      );
}
