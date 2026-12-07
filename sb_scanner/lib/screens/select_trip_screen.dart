import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/scanner_store.dart';
import '../models/trip.dart';
import '../theme/app_theme.dart';
import '../widgets/offline_notice_card.dart';
import 'scanner_home_screen.dart';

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
    store.setStaffTrip(trip);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ScannerHomeScreen()),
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
    final canOpenScanner =
        !store.isLoading && (!hasSelectableTrips || currentSelection != null);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Trip for Boarding'),
        actions: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primaryDark,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'BUS STAFF',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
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
                    Container(
                      margin: const EdgeInsets.all(20),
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
                // Unified status banner: weekend notice + next available info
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
                        ? 'Tap a trip to select it, then press Open Scanner.'
                        : 'No trips to select — scanner opens in general verification mode.',
                    style: const TextStyle(
                      color: AppColors.muted,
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
                child: Container(
                  padding:
                      const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 12,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: canOpenScanner
                              ? () => _openScanner(store, currentSelection)
                              : null,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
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
                            color: AppColors.muted,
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

  /// Single compact banner combining weekend notice + next available date info.
  Widget _buildUnifiedStatusBanner(ScannerStore store) {
    final nextDate = store.upcomingDate;
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.calendar_month_outlined,
              color: AppColors.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  store.isWeekendToday
                      ? 'No trips today (weekend)'
                      : 'No trips scheduled for today',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.text,
                    fontSize: 14,
                  ),
                ),
                if (nextDate != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Showing next available trips for ${Trip.formatDateLabel(nextDate)}.',
                    style: const TextStyle(
                      color: AppColors.muted,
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
          Icon(Icons.calendar_month_outlined, size: 56, color: AppColors.muted),
          const SizedBox(height: 16),
          const Text(
            'No trips scheduled for today',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isWeekend
                ? 'The campus bus does not run on Saturdays or Sundays.'
                : 'Please check back later or contact the dispatch team.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, fontSize: 14),
          ),
          const SizedBox(height: 12),
          const Text(
            'You can still open the scanner to verify any e-ticket.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 13),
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
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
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
  final VoidCallback onTap;

  const _TripCard({
    required this.trip,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
        ),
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
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Text(
                            trip.scheduleTitle,
                            softWrap: true,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.primary,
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
                  // Emphasized departure time window
                  Text(
                    trip.windowLabel,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                      color: AppColors.text,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${trip.from} → ${trip.to}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Radio<Trip>(value: trip, activeColor: AppColors.primary),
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
    final color = trip.hasEnded
        ? AppColors.bad
        : trip.hasStarted
            ? AppColors.primary
            : AppColors.ok;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 10,
        ),
      ),
    );
  }
}