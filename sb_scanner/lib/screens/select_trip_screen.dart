import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/scanner_store.dart';
import '../models/trip.dart';
import '../theme/clay_theme.dart';
import '../widgets/clay_widgets.dart';
import 'scanner_home_screen.dart';
import 'scan_history_screen.dart';
import '../widgets/offline_notice_card.dart';

class SelectTripScreen extends StatefulWidget {
  const SelectTripScreen({super.key});

  @override
  State<SelectTripScreen> createState() => _SelectTripScreenState();
}

class _SelectTripScreenState extends State<SelectTripScreen> {
  Trip? selectedTrip;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final store = Provider.of<ScannerStore>(context, listen: false);
      if (!store.hasLoadedOnce) {
        store.loadTrips();
      }
    });
  }

  void _openScanner(ScannerStore store, Trip? trip) {
    if (trip == null && store.trips.isNotEmpty) {
      _showNoTripSelectedDialog(context);
      return;
    }
    store.setStaffTrip(trip);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ScannerHomeScreen()),
    );
  }

  void _showNoTripSelectedDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => ClayDialog(
        title: const Text('No Trip Selected'),
        content: const Text('Please select a trip first.'),
        actions: [
          ClayButton(
            variant: ClayButtonVariant.primary,
            height: 36,
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
        contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      ),
    );
  }

  void _navigateToHistory(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ScanHistoryScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = Provider.of<ScannerStore>(context);
    final hasSelectableTrips = store.trips.isNotEmpty;
    final currentSelection =
        selectedTrip != null && store.trips.any((t) => t.id == selectedTrip!.id)
            ? selectedTrip
            : null;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Flexible(
              child: Text(
                'Select Trip for Boarding',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: ClayColors.text,
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
        ),
        actions: [
          Row(
            children: [
              ClayContainer(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                color: ClayColors.primary,
                borderRadius: 16,
                child: const Text(
                  'BUS STAFF',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ClayButton(
                variant: ClayButtonVariant.outline,
                height: 32,
                onPressed: () => _navigateToHistory(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.history_rounded,
                        size: 15,
                        color: Color(0xFFD81E68),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'History',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                          color: Color(0xFF1F191C),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => store.loadTrips(),
        child: Stack(
          children: [
            Column(
              children: [
                if (store.errorMessage != null)
                  if (store.offlineError)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                      child: OfflineNoticeCard(
                        margin: EdgeInsets.zero,
                        onRetry:
                            store.isLoading ? null : () => store.loadTrips(),
                      ),
                    )
                  else
                    ClayContainer(
                      margin: const EdgeInsets.all(20),
                      padding: const EdgeInsets.all(16),
                      color: ClayColors.badTint,
                      borderRadius: 16,
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, color: ClayColors.bad),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              store.errorMessage!,
                              style: const TextStyle(color: ClayColors.bad),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: ClayColors.bad),
                            onPressed: () => store.clearError(),
                          ),
                        ],
                      ),
                    ),
                // Unified status banner: no-trips notice + next available info
                if (!store.isLoading &&
                    store.errorMessage == null &&
                    !store.hasTripsToday &&
                    store.isShowingUpcoming)
                  _buildUnifiedStatusBanner(store),
                // Compact helper subtitle (replaces the verbose paragraph)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: Text(
                    hasSelectableTrips
                        ? store.isShowingNextWeek
                            ? "Showing next week's weekday trips. Tap a trip to select it, then press Open Scanner."
                            : 'Tap a trip to select it, then press Open Scanner.'
                        : store.isWeekendToday
                            ? 'No upcoming weekday trips to select — scanner opens in general verification mode.'
                            : 'No trips to select — scanner opens in general verification mode.',
                    style: const TextStyle(
                      color: ClayColors.muted,
                      fontSize: 13,
                      height: 1.3,
                    ),
                  ),
                ),
                // Trip list / placeholder
                Expanded(
                  child: store.trips.isEmpty
                      ? _buildTripsPlaceholder(store)
                      : RadioGroup<Trip>(
                          groupValue: currentSelection,
                          onChanged: (value) =>
                              setState(() => selectedTrip = value),
                          child: _buildTripList(store, currentSelection),
                        ),
                ),
              ],
            ),
            // Sticky bottom bar with Open Scanner button
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: ClayContainer(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  color: ClayColors.surface,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 12,
                      offset: const Offset(0, -4),
                    ),
                  ],
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: ClayButton(
                          variant: ClayButtonVariant.primary,
                          height: 54,
                          onPressed: () =>
                              _openScanner(store, currentSelection),
                          child: store.isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Open Scanner'),
                        ),
                      ),
                      if (!store.isLoading) ...[
                        const SizedBox(height: 8),
                        Text(
                          hasSelectableTrips && currentSelection == null
                              ? 'Select a trip above to enable the scanner.'
                              : hasSelectableTrips
                                  ? 'Scanning will only accept tickets for the selected trip.'
                                  : 'No trips available — scanner opens in general verification mode.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: ClayColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Unified status banner combining the no-trips notice + upcoming schedule.
  Widget _buildUnifiedStatusBanner(ScannerStore store) {
    final nextDate = store.upcomingDate;
    final endDate = store.upcomingEndDate;
    final rangeLabel = nextDate == null
        ? null
        : endDate != null && !_isSameDate(endDate, nextDate)
            ? '${Trip.formatDateLabel(nextDate)} – '
                '${Trip.formatDateLabel(endDate)}'
            : Trip.formatDateLabel(nextDate);
    return ClayContainer(
      margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      padding: const EdgeInsets.all(14),
      color: ClayColors.primary.withValues(alpha: 0.08),
      borderRadius: 20,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.calendar_month_outlined,
              color: ClayColors.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  store.isShowingNextWeek
                      ? "No trips today — showing next week's weekday trips"
                      : 'No trips scheduled for today',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: ClayColors.text,
                    fontSize: 14,
                  ),
                ),
                if (rangeLabel != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    store.isShowingNextWeek
                        ? 'Upcoming weekday trips: $rangeLabel.'
                        : 'Showing next available trips for $rangeLabel.',
                    style: const TextStyle(
                      color: ClayColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static bool _isSameDate(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Widget _buildTripList(ScannerStore store, Trip? currentSelection) {
    final trips = store.trips;
    final morning = trips.where((t) => t.shift == 'morning').toList();
    final afternoon = trips.where((t) => t.shift == 'afternoon').toList();

    final children = <Widget>[];
    if (morning.isNotEmpty) {
      children.add(
        _SectionHeader(title: 'Morning', subtitle: _sectionSubtitle(morning)),
      );
      children.addAll(
        morning.map(
          (t) => _TripCard(
            trip: t,
            isSelected: currentSelection == t,
            showDate: store.isShowingUpcoming,
            onTap: () => setState(() => selectedTrip = t),
          ),
        ),
      );
    }
    if (afternoon.isNotEmpty) {
      children.add(
        _SectionHeader(
          title: 'Afternoon',
          subtitle: _sectionSubtitle(afternoon),
        ),
      );
      children.addAll(
        afternoon.map(
          (t) => _TripCard(
            trip: t,
            isSelected: currentSelection == t,
            showDate: store.isShowingUpcoming,
            onTap: () => setState(() => selectedTrip = t),
          ),
        ),
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: children.length,
      itemBuilder: (context, index) => children[index],
    );
  }

  String _sectionSubtitle(List<Trip> trips) {
    final first = trips.first;
    final last = trips.last;
    final windowEnd = last.departure.add(Duration(minutes: last.durationMinutes));
    final range = first.label == last.label
        ? first.label
        : '${first.label} – ${last.label}';
    return '$range · ${Trip.formatTime(first.departure)} – ${Trip.formatTime(windowEnd)}';
  }

  Widget _buildTripsPlaceholder(ScannerStore store) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: [
        const SizedBox(height: 120),
        if (store.isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 60),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (store.errorMessage == null)
          _buildEmptyState(isWeekend: store.isWeekendToday)
        else
          const SizedBox.shrink(),
        const SizedBox(height: 120),
      ],
    );
  }

  Widget _buildEmptyState({required bool isWeekend}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Icon(Icons.calendar_month_outlined, size: 56, color: ClayColors.muted),
          const SizedBox(height: 16),
          Text(
            isWeekend
                ? 'No upcoming weekday trips scheduled'
                : 'No trips scheduled for today',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: ClayColors.text,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Please check back later or contact the dispatch team.',
            textAlign: TextAlign.center,
            style: TextStyle(color: ClayColors.muted, fontSize: 14),
          ),
          const SizedBox(height: 12),
          const Text(
            'You can still open the scanner to verify any e-ticket.',
            textAlign: TextAlign.center,
            style: TextStyle(color: ClayColors.muted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

/// Section header for a group of trips.
class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeader({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: ClayColors.text,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: ClayColors.muted),
          ),
        ],
      ),
    );
  }
}

/// Trip card with emphasized departure time window.
class _TripCard extends StatelessWidget {
  final Trip trip;
  final bool isSelected;
  final bool showDate;
  final VoidCallback onTap;

  const _TripCard({
    required this.trip,
    required this.isSelected,
    required this.showDate,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClayCard(
        padding: const EdgeInsets.all(14),
        margin: const EdgeInsets.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: ClayContainer(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          color: ClayColors.primary.withValues(alpha: 0.08),
                          borderRadius: 20,
                          child: Text(
                            trip.scheduleTitle,
                            softWrap: true,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: ClayColors.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _TripStatusBadge(trip: trip),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (showDate) ...[
                    Text(
                      trip.dateLabel,
                      style: const TextStyle(
                        color: ClayColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                  ],
                  // Emphasized departure time window
                  Text(
                    trip.windowLabel,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                      color: ClayColors.text,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${trip.from} → ${trip.to}',
                    style: const TextStyle(
                      color: ClayColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Radio<Trip>(
              value: trip,
              activeColor: ClayColors.primary,
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact status pill showing whether a trip is scheduled, in progress, or ended.
class _TripStatusBadge extends StatelessWidget {
  final Trip trip;

  const _TripStatusBadge({required this.trip});

  @override
  Widget build(BuildContext context) {
    final label = trip.hasEnded
        ? 'Ended'
        : trip.hasStarted
            ? 'In Progress'
            : 'Scheduled';

    return ClayChip(
      label: label,
      selected: false,
      onTap: null,
    );
  }
}