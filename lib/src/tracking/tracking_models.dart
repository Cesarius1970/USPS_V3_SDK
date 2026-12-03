import '../core/json_helpers.dart';
import '../core/usps_exception.dart';

/// Detail level for `GET /tracking/v3/tracking/{trackingNumber}`.
enum TrackingExpand {
  /// Summary tracking status only.
  summary('SUMMARY'),

  /// Full tracking event history.
  detail('DETAIL');

  /// Raw USPS API query parameter value.
  final String value;

  const TrackingExpand(this.value);
}

/// Normalized USPS tracking status category.
enum TrackingStatusCategory {
  /// Shipping label created, not yet in USPS possession.
  preShipment('PRE-SHIPMENT'),

  /// USPS has accepted or is in possession of the item.
  accepted('ACCEPTED'),

  /// Item is moving through the USPS network.
  inTransit('IN TRANSIT'),

  /// Item is out for delivery.
  outForDelivery('OUT FOR DELIVERY'),

  /// Item has been delivered.
  delivered('DELIVERED'),

  /// Delivery exception or alert.
  alert('ALERT'),

  /// Item is being returned to sender.
  returnToSender('RETURN TO SENDER'),

  /// Unrecognized status category returned by USPS.
  unknown('UNKNOWN');

  /// Canonical uppercase label.
  final String value;

  const TrackingStatusCategory(this.value);

  /// Parses a [TrackingStatusCategory] from a raw USPS string.
  factory TrackingStatusCategory.fromValue(String? raw) {
    if (raw == null) return TrackingStatusCategory.unknown;
    final normalized = raw.trim().toUpperCase().replaceAll('_', ' ');
    for (final entry in values) {
      if (entry.value == normalized) return entry;
    }
    if (normalized == 'PRESHIPMENT' || normalized == 'PRE SHIPMENT') {
      return TrackingStatusCategory.preShipment;
    }
    return TrackingStatusCategory.unknown;
  }
}

/// Individual tracking scan event in a USPS tracking history.
final class TrackingEvent {
  /// Description of the scan event.
  final String? eventType;

  /// Event timestamp normalized to UTC.
  final DateTime? eventTimestamp;

  /// City where the scan occurred.
  final String? eventCity;

  /// State where the scan occurred.
  final String? eventState;

  /// ZIP code where the scan occurred.
  final String? eventZip;

  /// Country code where the scan occurred.
  final String? eventCountry;

  /// Firm name associated with the event, if any.
  final String? firmName;

  /// Recipient or agent name, if recorded.
  final String? name;

  /// Whether an authorized agent signed or received the item.
  final bool? authorizedAgent;

  /// Numeric/string USPS event code.
  final String? eventCode;

  /// Creates a [TrackingEvent].
  const TrackingEvent({
    this.eventType,
    this.eventTimestamp,
    this.eventCity,
    this.eventState,
    this.eventZip,
    this.eventCountry,
    this.firmName,
    this.name,
    this.authorizedAgent,
    this.eventCode,
  });

  /// Parses a [TrackingEvent] from a JSON map.
  factory TrackingEvent.fromJson(Map<String, dynamic> json) => TrackingEvent(
        eventType: json['eventType']?.toString(),
        eventTimestamp: parseUtcDateTime(json['eventTimestamp']),
        eventCity: json['eventCity']?.toString(),
        eventState: json['eventState']?.toString(),
        eventZip: json['eventZIP']?.toString(),
        eventCountry: json['eventCountry']?.toString(),
        firmName: json['firmName']?.toString(),
        name: json['name']?.toString(),
        authorizedAgent: asBool(json['authorizedAgent']),
        eventCode: json['eventCode']?.toString(),
      );
}

/// Response from `GET /tracking/v3/tracking/{trackingNumber}`.
final class TrackingStatusResponse {
  /// USPS tracking number.
  final String trackingNumber;

  /// Mail class description (e.g. `Priority Mail®`).
  final String? mailClass;

  /// USPS mail type code (e.g. `DM`).
  final String? mailType;

  /// Current tracking status headline.
  final String? status;

  /// Parsed [TrackingStatusCategory].
  final TrackingStatusCategory statusCategory;

  /// Raw `statusCategory` string returned by USPS.
  final String? rawStatusCategory;

  /// Human-readable status summary sentence.
  final String? statusSummary;

  /// Origin city.
  final String? originCity;

  /// Origin state.
  final String? originState;

  /// Origin ZIP code.
  final String? originZip;

  /// Destination city.
  final String? destinationCity;

  /// Destination state.
  final String? destinationState;

  /// Destination ZIP code.
  final String? destinationZip;

  /// Expected delivery timestamp (UTC), if available.
  final DateTime? expectedDeliveryTimestamp;

  /// Chronological list of tracking scan events.
  final List<TrackingEvent> trackingEvents;

  /// Creates a [TrackingStatusResponse].
  TrackingStatusResponse({
    required this.trackingNumber,
    this.mailClass,
    this.mailType,
    this.status,
    this.statusCategory = TrackingStatusCategory.unknown,
    this.rawStatusCategory,
    this.statusSummary,
    this.originCity,
    this.originState,
    this.originZip,
    this.destinationCity,
    this.destinationState,
    this.destinationZip,
    this.expectedDeliveryTimestamp,
    List<TrackingEvent> trackingEvents = const [],
  }) : trackingEvents = List<TrackingEvent>.unmodifiable(trackingEvents);

  /// Parses a [TrackingStatusResponse] from a JSON map.
  factory TrackingStatusResponse.fromJson(Map<String, dynamic> json) {
    final rawCategory = json['statusCategory']?.toString();
    return TrackingStatusResponse(
      trackingNumber: json['trackingNumber']?.toString() ?? '',
      mailClass: json['mailClass']?.toString(),
      mailType: json['mailType']?.toString(),
      status: json['status']?.toString(),
      statusCategory: TrackingStatusCategory.fromValue(rawCategory),
      rawStatusCategory: rawCategory,
      statusSummary: json['statusSummary']?.toString(),
      originCity: json['originCity']?.toString(),
      originState: json['originState']?.toString(),
      originZip: json['originZIP']?.toString(),
      destinationCity: json['destinationCity']?.toString(),
      destinationState: json['destinationState']?.toString(),
      destinationZip: json['destinationZIP']?.toString(),
      expectedDeliveryTimestamp: parseUtcDateTime(
        json['expectedDeliveryTimestamp'],
      ),
      trackingEvents: asJsonList(json['trackingEvents'])
          .map(asJsonMap)
          .whereType<Map<String, dynamic>>()
          .map(TrackingEvent.fromJson)
          .toList(),
    );
  }
}

/// Notification recipient contact entry for tracking alerts.
final class TrackingNotificationContact {
  /// Email address for email alerts.
  final String? email;

  /// 10-digit mobile number for SMS alerts.
  final String? cellNumber;

  /// Creates a [TrackingNotificationContact].
  const TrackingNotificationContact({this.email, this.cellNumber});

  /// Serializes to JSON.
  Map<String, dynamic> toJson() =>
      stripNulls(<String, dynamic>{'email': email, 'cellNumber': cellNumber});
}

/// Request body for `POST /tracking/v3/tracking/{trackingNumber}/notifications`.
final class TrackingNotificationRequest {
  /// Unique mailpiece identifier.
  final String uniqueMailPieceId;

  /// Mailpiece intake date (`YYYY-MM-DD`).
  final String mailPieceIntakeDate;

  /// Event types to subscribe to (e.g. `['EMAIL_ALERT']`).
  final List<String> notifyEventTypes;

  /// Recipient first name.
  final String firstName;

  /// Recipient last name.
  final String lastName;

  /// Notification destinations (email and/or SMS).
  final List<TrackingNotificationContact> notifications;

  /// Creates a [TrackingNotificationRequest].
  const TrackingNotificationRequest({
    required this.uniqueMailPieceId,
    required this.mailPieceIntakeDate,
    required this.notifyEventTypes,
    required this.firstName,
    required this.lastName,
    required this.notifications,
  });

  /// Validates required fields before sending.
  void validate() {
    if (uniqueMailPieceId.trim().isEmpty) {
      throw const UspsValidationException(
        'uniqueMailPieceId is required.',
        field: 'uniqueMailPieceId',
      );
    }
    if (notifyEventTypes.isEmpty) {
      throw const UspsValidationException(
        'notifyEventTypes must not be empty.',
        field: 'notifyEventTypes',
      );
    }
    if (notifications.isEmpty) {
      throw const UspsValidationException(
        'notifications must not be empty.',
        field: 'notifications',
      );
    }
  }

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'uniqueMailPieceId': uniqueMailPieceId,
        'mailPieceIntakeDate': mailPieceIntakeDate,
        'notifyEventTypes': notifyEventTypes,
        'firstName': firstName,
        'lastName': lastName,
        'notifications': notifications.map((n) => n.toJson()).toList(),
      });
}

/// Request body for `POST /tracking/v3/tracking/{trackingNumber}/proof-of-delivery`.
final class ProofOfDeliveryRequest {
  /// Unique mailpiece identifier.
  final String uniqueMailPieceId;

  /// Mailpiece intake date (`YYYY-MM-DD`).
  final String mailPieceIntakeDate;

  /// USPS table code (e.g. `'T'`).
  final String tableCode;

  /// Delivery method for proof of delivery (`'email'` or `'fax'`).
  final String requestType;

  /// Recipient first name.
  final String firstName;

  /// Recipient last name.
  final String lastName;

  /// Email addresses to receive proof of delivery.
  final List<String>? email;

  /// Fax number to receive proof of delivery.
  final String? faxNumber;

  /// Street address.
  final String? streetAddress;

  /// City.
  final String? city;

  /// Two-letter state code.
  final String? state;

  /// Five-digit ZIP code.
  final String? zipCode;

  /// Customer Registration ID (CRID).
  final String? crid;

  /// Creates a [ProofOfDeliveryRequest].
  const ProofOfDeliveryRequest({
    required this.uniqueMailPieceId,
    required this.mailPieceIntakeDate,
    this.tableCode = 'T',
    required this.requestType,
    required this.firstName,
    required this.lastName,
    this.email,
    this.faxNumber,
    this.streetAddress,
    this.city,
    this.state,
    this.zipCode,
    this.crid,
  });

  /// Validates required fields before sending.
  void validate() {
    if (uniqueMailPieceId.trim().isEmpty) {
      throw const UspsValidationException(
        'uniqueMailPieceId is required.',
        field: 'uniqueMailPieceId',
      );
    }
    if (requestType.trim().isEmpty) {
      throw const UspsValidationException(
        'requestType is required.',
        field: 'requestType',
      );
    }
  }

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'uniqueMailPieceID': uniqueMailPieceId,
        'mailPieceIntakeDate': mailPieceIntakeDate,
        'tableCode': tableCode,
        'requestType': requestType,
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'faxNumber': faxNumber,
        'streetAddress': streetAddress,
        'city': city,
        'state': state,
        'ZIPCode': zipCode,
        'CRID': crid,
      });
}

/// Confirmation response for tracking notification and proof-of-delivery calls.
final class TrackingActionResponse {
  /// Confirmation or status message returned by USPS.
  final String? returnMessage;

  /// Return code returned by USPS, if any.
  final String? returnCode;

  /// Raw response map for any additional fields.
  final Map<String, dynamic> raw;

  /// Creates a [TrackingActionResponse].
  TrackingActionResponse({
    this.returnMessage,
    this.returnCode,
    Map<String, dynamic> raw = const {},
  }) : raw = Map<String, dynamic>.unmodifiable(raw);

  /// Parses a [TrackingActionResponse] from a JSON map.
  factory TrackingActionResponse.fromJson(Map<String, dynamic> json) =>
      TrackingActionResponse(
        returnMessage:
            json['returnMessage']?.toString() ?? json['message']?.toString(),
        returnCode: json['returnCode']?.toString(),
        raw: json,
      );
}
