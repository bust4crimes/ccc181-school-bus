import 'booking.dart';
import 'trip.dart';

enum ScanResult { valid, notFound, cancelled, wrongTrip, alreadyUsed, expired }

extension ScanResultExtension on ScanResult {
  static ScanResult fromBackend(String value) {
    switch (value) {
      case 'valid':
        return ScanResult.valid;
      case 'notFound':
        return ScanResult.notFound;
      case 'cancelled':
        return ScanResult.cancelled;
      case 'wrongTrip':
        return ScanResult.wrongTrip;
      case 'alreadyUsed':
        return ScanResult.alreadyUsed;
      case 'expired':
        return ScanResult.expired;
      default:
        return ScanResult.notFound;
    }
  }
}

class ScanOut {
  final ScanResult result;
  final String message;
  final BookingOut? booking;
  final Trip? trip;

  ScanOut({
    required this.result,
    required this.message,
    this.booking,
    this.trip,
  });

  factory ScanOut.fromJson(Map<String, dynamic> json) => ScanOut(
    result: ScanResultExtension.fromBackend(json['result'] as String),
    message: json['message'] as String,
    booking: json['booking'] != null
        ? BookingOut.fromJson(json['booking'] as Map<String, dynamic>)
        : null,
    trip: json['trip'] != null
        ? Trip.fromJson(json['trip'] as Map<String, dynamic>)
        : null,
  );
}

class ConfirmBoardingOut {
  final bool ok;
  final String message;
  final BookingOut booking;
  final Trip trip;

  ConfirmBoardingOut({
    required this.ok,
    required this.message,
    required this.booking,
    required this.trip,
  });

  factory ConfirmBoardingOut.fromJson(Map<String, dynamic> json) =>
      ConfirmBoardingOut(
        ok: json['ok'] as bool,
        message: json['message'] as String,
        booking: BookingOut.fromJson(json['booking'] as Map<String, dynamic>),
        trip: Trip.fromJson(json['trip'] as Map<String, dynamic>),
      );
}
