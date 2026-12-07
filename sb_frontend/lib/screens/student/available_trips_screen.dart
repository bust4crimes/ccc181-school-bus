import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/booking_store.dart';
import '../../models/trip.dart';
import '../../widgets/offline_notice_card.dart';
import '../../widgets/trip_card.dart';
import '../../widgets/login_gate.dart';
import '../../theme/app_theme.dart';
import 'passenger_info_screen.dart';

class AvailableTripsScreen extends StatefulWidget {
  const AvailableTripsScreen({super.key});

  @override
  State<AvailableTripsScreen> createState() => _AvailableTripsScreenState();
}

class _AvailableTripsScreenState extends State<AvailableTripsScreen> {
  /// How far ahead students may pick a travel date in the calendar. The
  /// backend auto-generates the weekday schedule for any chosen date, so this
  /// is only a UI bound.
  static const int _bookableDays = 30;

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool _isWeekend(DateTime d) =>
      d.weekday == DateTime.saturday || d.weekday == DateTime.sunday;

  @override
  void initState() {
    super.initState();
    final store = Provider.of<BookingStore>(context, listen: false);
    // Browsing always starts on today's local date, strictly. Prime it before
    // the first frame so the UI never flashes another day's trips.
    store.primeSelectedDate(_dateOnly(store.now));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      store.loadTrips();
    });
  }

  Future<void> _pickDate(BookingStore store) async {
    final today = _dateOnly(store.now);
    final lastDate = today.add(const Duration(days: _bookableDays));
    var initial = store.selectedDate ?? today;
    if (!isBookableWeekday(initial) ||
        initial.isBefore(today) ||
        initial.isAfter(lastDate)) {
      // `showDatePicker` requires initialDate to satisfy
      // selectableDayPredicate. If today is a weekend, start on the next
      // bookable weekday (Monday) so the dialog can open.
      initial = nextBookableWeekday(today);
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: lastDate,
      selectableDayPredicate: isBookableWeekday,
      helpText: 'Pick a travel date (Monday to Friday)',
    );
    if (picked != null) {
      await store.selectDate(_dateOnly(picked));
    }
  }

  Future<void> _bookTrip(Trip trip) async {
    final result = await ensureStudentLoggedInForBooking(context);
    if (!mounted) {
      return;
    }
    if (result == StudentLoginGateResult.loggedIn) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PassengerInfoScreen(trip: trip),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = Provider.of<BookingStore>(context);
    final selected = store.selectedDate ?? _dateOnly(store.now);
    final isWeekend = _isWeekend(selected);
    final visible = store.visibleTrips;
    final tripsForRoute = visible.where(_matchesRoute).toList(growable: false);
    final morningTrips = tripsForRoute
        .where((t) => t.shift == 'morning')
        .toList(growable: false);
    final afternoonTrips = tripsForRoute
        .where((t) => t.shift == 'afternoon')
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Available Trips'),
        actions: [
          if (store.isLoading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => store.loadTrips(),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (store.errorMessage != null)
              if (store.offlineError)
                OfflineNoticeCard(
                  onRetry: store.isLoading ? null : () => store.loadTrips(),
                )
              else
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.badTint,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.bad),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: AppColors.bad),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          store.errorMessage!,
                          style: const TextStyle(color: AppColors.bad),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: AppColors.bad),
                        onPressed: () => store.clearError(),
                      ),
                    ],
                  ),
                ),
            const Text(
              'Choose your departure',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Every trip has 30 booking spots. Trips run Monday to Friday only.',
              style: TextStyle(fontSize: 14, color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            _buildDateSelector(store, selected),
            const SizedBox(height: 12),
            _buildShiftFilter(store),
            const SizedBox(height: 12),
            _buildRouteFilter(),
            const SizedBox(height: 16),
            if (isWeekend)
              _buildWeekendNotice(store)
            else if (tripsForRoute.isEmpty && !store.isLoading)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Text(
                    'No trips scheduled for ${Trip.formatDateLabel(selected)}.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.muted),
                  ),
                ),
              )
            else ...[
              if (morningTrips.isNotEmpty)
                _buildCategory(
                  title: 'Morning',
                  titleKey: const Key('section-morning'),
                  icon: Icons.wb_sunny_outlined,
                  trips: morningTrips,
                ),
              if (afternoonTrips.isNotEmpty)
                _buildCategory(
                  title: 'Afternoon',
                  titleKey: const Key('section-afternoon'),
                  icon: Icons.wb_twilight_outlined,
                  trips: afternoonTrips,
                ),
            ],
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: const Text(
                'Bookings reserve a spot only. No seat selection is required.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Today / Tomorrow quick buttons and the calendar picker. The selected date
  /// is always a single day, so there is no "show all dates" mode. A [Wrap]
  /// keeps the row overflow-free on narrow screens.
  Widget _buildDateSelector(BookingStore store, DateTime selected) {
    final today = _dateOnly(store.now);
    final tomorrow = today.add(const Duration(days: 1));
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _quickChip(
          key: const Key('date-today'),
          label: 'Today',
          selected: selected == today,
          onTap: () => store.selectDate(today),
        ),
        _quickChip(
          key: const Key('date-tomorrow'),
          label: 'Tomorrow',
          selected: selected == tomorrow,
          onTap: () => store.selectDate(tomorrow),
        ),
        OutlinedButton.icon(
          key: const Key('pick-date-button'),
          onPressed: () => _pickDate(store),
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: AppColors.text,
            side: const BorderSide(color: AppColors.border),
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          icon: const Icon(Icons.calendar_month, size: 18),
          label: Text(Trip.formatDateShort(selected)),
        ),
      ],
    );
  }

  Widget _quickChip({
    required Key key,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return OutlinedButton(
      key: key,
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: selected ? AppColors.primary : Colors.white,
        foregroundColor: selected ? Colors.white : AppColors.primary,
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
        ),
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 14),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }

  /// Compact route filter row alongside the shift filter chips. `null` means
  /// all routes; the campus-direction chips narrow the list to trips leaving
  /// from that campus.
  static const List<String> _routeFilterOptions = [
    'All Routes',
    'Sanga-Sanga → Tubig Mampallam',
    'Tubig Mampallam → Sanga-Sanga',
  ];

  String? _selectedRoute;

  bool _matchesRoute(Trip trip) {
    if (_selectedRoute == null || _selectedRoute == _routeFilterOptions[0]) {
      return true;
    }
    if (_selectedRoute == _routeFilterOptions[1]) {
      return trip.from.contains('Sanga-Sanga');
    }
    return trip.from.contains('Tubig Mampallam');
  }

  Widget _buildRouteFilter() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ChoiceChip(
          key: const Key('route-filter-all'),
          label: const Text('All Routes'),
          selected: _selectedRoute == null,
          onSelected: (_) => setState(() => _selectedRoute = null),
        ),
        ChoiceChip(
          key: const Key('route-filter-sanga-sanga'),
          label: const Text('Sanga-Sanga → Tubig Mampallam'),
          selected: _selectedRoute == _routeFilterOptions[1],
          onSelected: (_) =>
              setState(() => _selectedRoute = _routeFilterOptions[1]),
        ),
        ChoiceChip(
          key: const Key('route-filter-tubig-mampallam'),
          label: const Text('Tubig Mampallam → Sanga-Sanga'),
          selected: _selectedRoute == _routeFilterOptions[2],
          onSelected: (_) =>
              setState(() => _selectedRoute = _routeFilterOptions[2]),
        ),
      ],
    );
  }

  /// All / Morning / Afternoon filter chips over the selected date's trips.
  Widget _buildShiftFilter(BookingStore store) {
    return Wrap(
      spacing: 8,
      children: [
        for (final filter in TripShiftFilter.values)
          ChoiceChip(
            key: Key('shift-filter-${filter.name}'),
            label: Text(_shiftLabel(filter)),
            selected: store.shiftFilter == filter,
            onSelected: (_) => store.setShiftFilter(filter),
          ),
      ],
    );
  }

  String _shiftLabel(TripShiftFilter filter) {
    switch (filter) {
      case TripShiftFilter.all:
        return 'All';
      case TripShiftFilter.morning:
        return 'Morning';
      case TripShiftFilter.afternoon:
        return 'Afternoon';
    }
  }

  /// One Morning or Afternoon category: a heading plus its trip cards.
  Widget _buildCategory({
    required String title,
    required Key titleKey,
    required IconData icon,
    required List<Trip> trips,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                title,
                key: titleKey,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${trips.length}',
                style: const TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            ],
          ),
        ),
        ...trips.map(
          (trip) => Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: TripCard(
              trip: trip,
              onBook: () => _bookTrip(trip),
            ),
          ),
        ),
      ],
    );
  }

  /// Friendly no-service state for a weekend date (Sat/Sun).
  Widget _buildWeekendNotice(BookingStore store) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.event_busy, color: AppColors.muted, size: 40),
          const SizedBox(height: 12),
          const Text(
            'No bus trips on weekends',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'The bus runs Monday to Friday only. Please pick a weekday.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            key: const Key('weekend-pick-date'),
            onPressed: () => _pickDate(store),
            child: const Text('Pick a date'),
          ),
        ],
      ),
    );
  }
}
