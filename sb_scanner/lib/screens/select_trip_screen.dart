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
      Provider.of<ScannerStore>(context, listen: false).loadTrips();
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = Provider.of<ScannerStore>(context);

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
        child: Column(
          children: [
            if (store.errorMessage != null)
              if (store.offlineError)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  child: OfflineNoticeCard(
                    margin: EdgeInsets.zero,
                    onRetry: store.isLoading ? null : () => store.loadTrips(),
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
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'Select the bus trip you are currently staffing. Fully booked trips can also be selected.',
                style: TextStyle(color: AppColors.muted),
              ),
            ),
            Expanded(
              child: store.trips.isEmpty
                  ? _buildTripsPlaceholder(store)
                  : RadioGroup<Trip>(
                      groupValue: selectedTrip,
                      onChanged: (value) =>
                          setState(() => selectedTrip = value),
                      child: _buildTripList(store.trips),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: selectedTrip == null || store.isLoading
                      ? null
                      : () {
                          store.setStaffTrip(selectedTrip);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ScannerHomeScreen(),
                            ),
                          );
                        },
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
            ),
          ],
        ),
      ),
    );
  }

  /// Scrollable list of the selected day's trips, split into Morning and
  /// Afternoon sections. The [RadioGroup] is shared by both sections so the
  /// selection stays mutually exclusive across shifts.
  Widget _buildTripList(List<Trip> trips) {
    final morning = trips
        .where((t) => t.shift == 'morning')
        .toList(growable: false);
    final afternoon = trips
        .where((t) => t.shift == 'afternoon')
        .toList(growable: false);

    final children = <Widget>[];
    if (morning.isNotEmpty) {
      children.add(
        _SectionHeader(title: 'Morning', subtitle: _sectionSubtitle(morning)),
      );
      children.addAll(
        morning.map(
          (t) => _TripCard(
            trip: t,
            isSelected: selectedTrip == t,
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
            isSelected: selectedTrip == t,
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

  /// Subtitle for a shift section, e.g. 'M1 – M5 · 8:00 AM – 11:30 AM'.
  String _sectionSubtitle(List<Trip> trips) {
    final first = trips.first;
    final last = trips.last;
    final windowEnd = last.departure.add(
      Duration(minutes: last.durationMinutes),
    );
    final range = first.label == last.label
        ? first.label
        : '${first.label} – ${last.label}';
    return '$range · ${Trip.formatTime(first.departure)} – ${Trip.formatTime(windowEnd)}';
  }

  /// Placeholder shown while trips are loading or when there is nothing to
  /// select today (weekend / no trips).
  Widget _buildTripsPlaceholder(ScannerStore store) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: [
        const SizedBox(height: 140),
        if (store.isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 60),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (store.errorMessage == null)
          _buildEmptyState(isWeekend: store.isWeekendToday)
        else
          const SizedBox.shrink(),
        const SizedBox(height: 140),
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
        ],
      ),
    );
  }
}

/// Section header for a group of trips, e.g. 'Morning' + 'M1 – M5 · 8:00 AM – 11:30 AM'.
class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeader({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            softWrap: true,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            softWrap: true,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

/// A single selectable bus trip card with its shift radio button.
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
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    trip.scheduleTitle,
                    softWrap: true,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    trip.scheduleLine,
                    softWrap: true,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${trip.from} → ${trip.to}',
                    softWrap: true,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _TripStatusBadge(trip: trip),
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

/// Compact status pill showing whether a trip is scheduled, in progress, or
/// already ended. Uses full date+time status flags from the backend.
class _TripStatusBadge extends StatelessWidget {
  final Trip trip;

  const _TripStatusBadge({required this.trip});

  @override
  Widget build(BuildContext context) {
    final label = trip.hasEnded
        ? 'Trip Ended'
        : trip.hasStarted
            ? 'In Progress'
            : 'Scheduled';
    final color = trip.hasEnded
        ? AppColors.bad
        : trip.hasStarted
            ? AppColors.primary
            : AppColors.ok;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
          fontSize: 11,
        ),
      ),
    );
  }
}
