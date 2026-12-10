import 'package:flutter/material.dart';
import '../models/trip.dart';
import '../theme/app_theme.dart';
import '../theme/clay_theme.dart';
import '../widgets/clay_widgets.dart';
import 'trip_header.dart';

class TripCard extends StatelessWidget {
  final Trip trip;
  final VoidCallback onBook;

  const TripCard({super.key, required this.trip, required this.onBook});

  @override
  Widget build(BuildContext context) {
    final progress = trip.booked / trip.capacityInstance;
    final statusLabel = trip.hasEnded
        ? 'TRIP ENDED'
        : trip.isFull
        ? 'FULLY BOOKED'
        : trip.hasStarted
        ? 'IN PROGRESS'
        : 'AVAILABLE';
    final statusColor = trip.hasEnded || trip.isFull
        ? AppColors.bad
        : trip.hasStarted
        ? AppColors.primary
        : AppColors.ok;
    final statusTint = trip.hasEnded || trip.isFull
        ? AppColors.badTint
        : ClayColors.primarySoft;

    return ClayCard(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TripHeader(
            trip: trip,
            emphasizeDeparture: true,
            trailing: ClayBadge(
              label: statusLabel,
              color: statusColor,
              backgroundColor: statusTint,
            ),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(ClayRadii.control),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: AppColors.border,
              valueColor: AlwaysStoppedAnimation<Color>(
                trip.isFull ? AppColors.bad : ClayColors.primary,
              ),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  '${trip.booked} / ${trip.capacityInstance} booked',
                  softWrap: true,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                trip.isFull
                    ? '0 spots available'
                    : '${trip.spotsLeft} spots available',
                style: TextStyle(
                  color: trip.isFull ? AppColors.bad : ClayColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ClayButton(
              onPressed: trip.isFull || trip.hasStarted || trip.hasEnded
                  ? null
                  : onBook,
              variant: ClayButtonVariant.primary,
              height: 48,
              child: Text(
                trip.hasEnded
                    ? 'Trip Ended'
                    : trip.isFull
                    ? 'Fully Booked'
                    : trip.hasStarted
                    ? 'Trip Started'
                    : 'Book Trip',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
