import '../models/trip.dart';

/// Local record of a confirmed boarding, persisted across app restarts via
/// SharedPreferences. Stores the key details needed for the Scan History
/// screen's 3D clay cards.
class ScanHistoryItem {
  /// Unique booking reference code (e.g. SB-261231 0090)
  final String reference;

  /// Passenger name as it appears on the e-ticket
  final String passengerName;

  /// Student ID from the e-ticket
  final String studentId;

  /// Trip/route information (from -> to)
  final String tripRoute;

  /// Date/time when the boarding was confirmed
  final DateTime timestamp = DateTime.now();

  /// Status of the ticket at boarding-confirmation time
  final String status;

  ScanHistoryItem({
    required this.reference,
    required this.passengerName,
    required this.studentId,
    required this.tripRoute,
    required DateTime timestamp,
    required this.status,
  });

  /// Whether this entry represents a completed boarding confirmation.
  ///
  /// Only confirmed boardings may appear in Scan History; scanned-only,
  /// wrong-trip, and used/invalid entries are excluded.
  bool get isConfirmedBoarding => status.toLowerCase() == 'boarded';

  /// Create a ScanHistoryItem from a confirmed boarding's booking details.
  factory ScanHistoryItem.fromScan({
    required String reference,
    required String passengerName,
    required String studentId,
    required Trip? trip,
    required DateTime timestamp,
    required String status,
  }) {
    final route = trip != null
        ? 'from: ${trip.from} to: ${trip.to}'
        : 'General verification';
    return ScanHistoryItem(
      reference: reference,
      passengerName: passengerName,
      studentId: studentId,
      tripRoute: route,
      timestamp: timestamp,
      status: status,
    );
  }

  /// Create a ScanHistoryItem from a JSON map
  factory ScanHistoryItem.fromJson(Map<String, dynamic> json) {
    return ScanHistoryItem(
      reference: json['reference'] as String,
      passengerName: json['passengerName'] as String,
      studentId: json['studentId'] as String,
      tripRoute: json['tripRoute'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      status: json['status'] as String,
    );
  }

  /// Convert this item to a JSON map for SharedPreferences persistence
  Map<String, dynamic> toJson() {
    return {
      'reference': reference,
      'passengerName': passengerName,
      'studentId': studentId,
      'tripRoute': tripRoute,
      'timestamp': timestamp.toIso8601String(),
      'status': status,
    };
  }

  /// Update timestamp and/or status (used when same ticket is re-checked)
  ScanHistoryItem copyWith({
    String? reference,
    String? passengerName,
    String? studentId,
    String? tripRoute,
    DateTime? timestamp,
    String? status,
  }) {
    return ScanHistoryItem(
      reference: reference ?? this.reference,
      passengerName: passengerName ?? this.passengerName,
      studentId: studentId ?? this.studentId,
      tripRoute: tripRoute ?? this.tripRoute,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ScanHistoryItem && reference == other.reference;
  }

  @override
  int get hashCode => reference.hashCode;
}