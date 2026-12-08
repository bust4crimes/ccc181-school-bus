class Trip {
  final String id;          // e.g. '20261201-M1-0800'
  final String from;
  final String to;
  final DateTime departure;
  final String label;       // trip code: 'M1'..'M5', 'A1'..'A6'
  final String shift;       // 'morning' | 'afternoon'
  final String time;        // 'HH:MM' departure time
  int booked;
  final int capacityInstance;
  final int spotsLeft;
  final bool isFull;
  final bool hasStarted;
  final bool hasEnded;

  static const int capacity = 30;

  static const List<String> _weekdays = [
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ];

  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  Trip({
    required this.id,
    required this.from,
    required this.to,
    required this.departure,
    required this.booked,
    String? label,
    String? shift,
    String? time,
    int? capacity,
    required this.spotsLeft,
    required this.isFull,
    required this.hasStarted,
    bool? hasEnded,
  })  : label = resolveLabel(label, id),
        shift = (shift == null || shift.isEmpty)
            ? (departure.hour < 12 ? 'morning' : 'afternoon')
            : shift,
        time = (time == null || time.isEmpty) ? formatTime(departure) : time,
        capacityInstance = capacity ?? 30,
        hasEnded = hasEnded ?? false;

  factory Trip.fromJson(Map<String, dynamic> json) {
    final parsedId = (json['id'] ?? json['trip_id'] ?? json['tripId'] ?? '') as String;
    final parsedFrom = (json['from'] ?? json['from_location'] ?? json['fromLocation'] ?? '') as String;
    final parsedTo = (json['to'] ?? json['to_location'] ?? json['toLocation'] ?? '') as String;

    final parsedDeparture = _parseDeparture(json);

    final parsedBooked = (json['booked'] ?? 0) as int;
    final parsedCapacity = (json['capacity'] ?? 30) as int;
    final parsedSpotsLeft = (json['spots_left'] ?? json['spotsLeft'] ?? (parsedCapacity - parsedBooked)) as int;
    final parsedIsFull = (json['is_full'] ?? json['isFull'] ?? (parsedSpotsLeft <= 0)) as bool;
    final now = DateTime.now();
    final parsedHasStarted =
        (json['has_started'] ?? json['hasStarted'] ?? !now.isBefore(parsedDeparture)) as bool;
    final parsedHasEnded = (json['has_ended'] ??
            json['hasEnded'] ??
            json['is_ended'] ??
            json['isEnded'] ??
            !now.isBefore(parsedDeparture.add(const Duration(minutes: 30)))) as bool;

    return Trip(
      id: parsedId,
      from: parsedFrom,
      to: parsedTo,
      departure: parsedDeparture,
      booked: parsedBooked,
      label: (json['label'] ?? '') as String,
      shift: (json['shift'] ?? '') as String,
      time: (json['time'] ?? '') as String,
      capacity: parsedCapacity,
      spotsLeft: parsedSpotsLeft,
      isFull: parsedIsFull,
      hasStarted: parsedHasStarted,
      hasEnded: parsedHasEnded,
    );
  }

  /// Exact start datetime: the trip's calendar date + scheduled time.
  DateTime get startDt => departure;

  /// Exact end datetime: start + the fixed 30-minute trip duration.
  DateTime get endDt => startDt.add(const Duration(minutes: 30));

  // ---- Schedule display helpers -------------------------------------------

  /// 'Morning' / 'Afternoon'
  String get shiftTitle => shift == 'afternoon' ? 'Afternoon' : 'Morning';

  /// e.g. 'M1 · Morning'
  String get scheduleTitle => '$label · $shiftTitle';

  /// e.g. 'Tue, Dec 1, 2026 · 8:00 AM – 8:30 AM'
  String get scheduleLine => '$dateLabel · $windowLabel';

  /// e.g. 'Tue, Dec 1, 2026'
  String get dateLabel => formatDateLabel(departure);

  /// e.g. 'Tue, Dec 1, 2026'
  static String formatDateLabel(DateTime d) =>
      '${_weekdays[d.weekday - 1]}, ${_months[d.month - 1]} ${d.day}, ${d.year}';

  /// e.g. 'Dec 1'
  static String formatDateShort(DateTime d) => '${_months[d.month - 1]} ${d.day}';

  /// Trips run 30 minutes, except the last afternoon trip A6 (17:15–17:30).
  int get durationMinutes => label == 'A6' ? 15 : 30;

  /// e.g. '8:00 AM – 8:30 AM'
  String get windowLabel =>
      '${formatTime(departure)} – '
      '${formatTime(departure.add(Duration(minutes: durationMinutes)))}';

  /// e.g. '8:00 AM'
  String get timeLabel => formatTime(departure);

  /// 12-hour clock, e.g. '8:00 AM'
  static String formatTime(DateTime t) {
    final hour12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final suffix = t.hour < 12 ? 'AM' : 'PM';
    final minute = t.minute.toString().padLeft(2, '0');
    return '$hour12:$minute $suffix';
  }

  /// Resolve the trip's local start [DateTime] from the backend payload.
  ///
  /// The canonical field is `departure` (ISO-8601). When it is missing or not
  /// parseable, fall back to the schedule's `date` (yyyy-MM-dd) and `time`
  /// (HH:mm or h:mm AM/PM), which the backend also sends. Only if none of those
  /// are usable does this return "now", so a real schedule is never silently
  /// replaced by the current clock time (which would hide the date/time).
  static DateTime _parseDeparture(Map<String, dynamic> json) {
    final rawDeparture = json['departure'];
    if (rawDeparture is String && rawDeparture.isNotEmpty) {
      final parsed = DateTime.tryParse(rawDeparture);
      if (parsed != null) return parsed;
    }

    final rawDate = json['date'];
    DateTime? date;
    if (rawDate is String && rawDate.isNotEmpty) {
      date = DateTime.tryParse(rawDate);
    }
    if (date != null) {
      final rawTime = json['time'];
      if (rawTime is String && rawTime.isNotEmpty) {
        final parsedTime = _parseTimeOfDay(rawTime);
        if (parsedTime != null) {
          return DateTime(
            date.year,
            date.month,
            date.day,
            parsedTime.$1,
            parsedTime.$2,
          );
        }
      }
      return DateTime(date.year, date.month, date.day);
    }

    return DateTime.now();
  }

  /// Parse 'HH:mm' (24-hour) or 'h:mm AM/PM' into a `(hour, minute)` record.
  static (int, int)? _parseTimeOfDay(String raw) {
    final match = RegExp(
      r'^(\d{1,2}):(\d{2})(?:\s*([AaPp][Mm]))?$',
    ).firstMatch(raw.trim());
    if (match == null) return null;

    var hour = int.tryParse(match.group(1)!);
    final minute = int.tryParse(match.group(2)!);
    if (hour == null || minute == null) return null;

    final suffix = match.group(3)?.toUpperCase();
    if (suffix == 'PM' && hour < 12) hour += 12;
    if (suffix == 'AM' && hour == 12) hour = 0;
    return (hour, minute);
  }

  /// Label from the API, or derived from the id ('20261201-M1-0800' -> 'M1').
  static String resolveLabel(String? label, String id) {
    if (label != null && label.isNotEmpty) return label;
    final parts = id.split('-');
    if (parts.length == 3 && parts[0].length == 8) return parts[1];
    return id;
  }
}
