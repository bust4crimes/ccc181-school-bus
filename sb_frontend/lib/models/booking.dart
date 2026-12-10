import 'trip.dart';

enum BookingStatus {
  confirmed,
  cancelled,
  used,
  boarded,
  scanned,
  completed,
  ended,
}

class Booking {
  final String reference;
  final String studentName;
  final String studentId;
  final Trip trip;
  BookingStatus status;
  final DateTime createdAt;

  Booking({
    required this.reference,
    required this.studentName,
    required this.studentId,
    required this.trip,
    this.status = BookingStatus.confirmed,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory Booking.fromBookingOut(BookingOut bookingOut, [Trip? fallbackTrip]) => Booking(
        reference: bookingOut.reference,
        studentName: bookingOut.studentName,
        studentId: bookingOut.studentId,
        trip: bookingOut.trip ?? fallbackTrip ?? Trip(
          id: bookingOut.tripId,
          from: '',
          to: '',
          departure: DateTime.now(),
          booked: 0,
          spotsLeft: 30,
          isFull: false,
          hasStarted: false,
        ),
        status: bookingOut.statusEnum,
        createdAt: bookingOut.createdAt,
      );
}

class BookingOut {
  final int id;
  final String reference;
  final String tripId;
  final String studentName;
  final String studentId;
  final String status;
  final DateTime createdAt;
  final Trip? trip;

  BookingOut({
    required this.id,
    required this.reference,
    required this.tripId,
    required this.studentName,
    required this.studentId,
    required this.status,
    required this.createdAt,
    this.trip,
  });

  factory BookingOut.fromJson(Map<String, dynamic> json) {
    final idVal = json['id'] ?? json['booking_id'] ?? json['bookingId'] ?? 0;
    final id = idVal is int ? idVal : int.tryParse(idVal.toString()) ?? 0;

    final ref = (json['reference'] ?? json['booking_reference'] ?? json['bookingReference'] ?? json['booking_code'] ?? json['reference_code'] ?? '') as String;
    final tripId = (json['trip_id'] ?? json['tripId'] ?? '') as String;
    final studentName = (json['student_name'] ?? json['studentName'] ?? '') as String;
    final studentId = (json['student_id'] ?? json['studentId'] ?? '') as String;
    final status = (json['status'] ?? 'confirmed') as String;

    DateTime createdAt;
    final createdVal = json['created_at'] ?? json['createdAt'];
    if (createdVal is String && createdVal.isNotEmpty) {
      createdAt = DateTime.tryParse(createdVal) ?? DateTime.now();
    } else {
      createdAt = DateTime.now();
    }

    Trip? trip;
    if (json['trip'] is Map<String, dynamic>) {
      trip = Trip.fromJson(json['trip'] as Map<String, dynamic>);
    }

    return BookingOut(
      id: id,
      reference: ref,
      tripId: tripId,
      studentName: studentName,
      studentId: studentId,
      status: status,
      createdAt: createdAt,
      trip: trip,
    );
  }

  BookingStatus get statusEnum {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return BookingStatus.confirmed;
      case 'cancelled':
      case 'canceled':
        return BookingStatus.cancelled;
      case 'used':
        return BookingStatus.used;
      case 'boarded':
        return BookingStatus.boarded;
      case 'scanned':
        return BookingStatus.scanned;
      case 'completed':
        return BookingStatus.completed;
      case 'ended':
      case 'end':
        return BookingStatus.ended;
      default:
        return BookingStatus.confirmed;
    }
  }
}

class BookingResponse {
  final BookingOut booking;
  final Trip trip;

  BookingResponse({required this.booking, required this.trip});

  factory BookingResponse.fromJson(Map<String, dynamic> json) {
    final bookingMap = json['booking'] is Map<String, dynamic> ? json['booking'] as Map<String, dynamic> : json;
    final bookingOut = BookingOut.fromJson(bookingMap);

    Trip trip;
    if (json['trip'] is Map<String, dynamic>) {
      trip = Trip.fromJson(json['trip'] as Map<String, dynamic>);
    } else if (bookingOut.trip != null) {
      trip = bookingOut.trip!;
    } else {
      trip = Trip(
        id: bookingOut.tripId,
        from: '',
        to: '',
        departure: DateTime.now(),
        booked: 0,
        spotsLeft: 30,
        isFull: false,
        hasStarted: false,
      );
    }

    return BookingResponse(booking: bookingOut, trip: trip);
  }
}