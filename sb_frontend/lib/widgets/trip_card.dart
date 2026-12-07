import 'package:flutter/material.dart';
import '../models/trip.dart';
import '../theme/app_theme.dart';
import 'trip_header.dart';

class TripCard extends StatelessWidget {
  final Trip trip;
  final VoidCallback onBook;

  const TripCard({
    super.key,
    required this.trip,
    required this.onBook,
  });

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
        : AppColors.bg;
    final statusBorder = trip.hasEnded || trip.isFull
        ? AppColors.bad
        : AppColors.border;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TripHeader(
            trip: trip,
            emphasizeDeparture: true,
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: statusTint,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: statusBorder),
              ),
              child: Text(
                statusLabel,
                style: TextStyle(
                  color: statusColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: AppColors.border,
              valueColor: AlwaysStoppedAnimation<Color>(
                trip.isFull ? AppColors.bad : AppColors.primary,
              ),
              minHeight: 6,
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
                  color: trip.isFull ? AppColors.bad : AppColors.primary,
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
            child: ElevatedButton(
              onPressed: trip.isFull || trip.hasStarted || trip.hasEnded
                  ? null
                  : onBook,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                disabledBackgroundColor: AppColors.muted.withValues(alpha: 0.2),
              ),
              child: Text(
                trip.hasEnded
                    ? 'Trip Ended'
                    : trip.isFull
                        ? 'Fully Booked'
                        : trip.hasStarted
                            ? 'Trip Started'
                            : 'Book Trip',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
