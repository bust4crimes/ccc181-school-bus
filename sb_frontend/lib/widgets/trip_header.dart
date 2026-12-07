import 'package:flutter/material.dart';
import '../models/trip.dart';
import '../theme/app_theme.dart';

/// Overflow-safe trip summary: label + shift, date + time window, and the
/// from → to route. Every text sits inside an [Expanded] or wraps, so long
/// campus names never cause a RenderFlex overflow.
class TripHeader extends StatelessWidget {
  final Trip trip;
  final Widget? trailing;

  /// When true the schedule title renders as a compact pill badge and the
  /// schedule line (date + departure window) renders as the bold primary
  /// headline used on trip cards.
  final bool emphasizeDeparture;

  const TripHeader({
    super.key,
    required this.trip,
    this.trailing,
    this.emphasizeDeparture = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: emphasizeDeparture
                  ? Text(
                      trip.scheduleLine, // e.g. 'Tue, Dec 1, 2026 · 8:00 AM – 8:30 AM'
                      softWrap: true,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.bold,
                        fontSize: 22,
                        height: 1.2,
                      ),
                    )
                  : Text(
                      trip.scheduleTitle, // e.g. 'M1 · Morning'
                      softWrap: true,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ],
            if (emphasizeDeparture && trailing != null) ...[
              const SizedBox(width: 8),
              // Schedule pill badge (M1 · Morning)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.bg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  trip.scheduleTitle, // e.g. 'M1 · Morning'
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ],
        ),
        if (!emphasizeDeparture) ...[
          const SizedBox(height: 4),
          Text(
            trip.scheduleLine,
            softWrap: true,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 14),
        ] else ...[
          const SizedBox(height: 8),
        ],
        Row(
          children: [
            const Icon(Icons.circle, color: AppColors.ok, size: 12),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                trip.from,
                softWrap: true,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
            ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.only(left: 3),
          child: Icon(Icons.more_vert, color: AppColors.muted, size: 18),
        ),
        Row(
          children: [
            const Icon(Icons.location_on, color: AppColors.bad, size: 17),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                trip.to,
                softWrap: true,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
