import 'package:flutter/material.dart';
import '../models/trip.dart';
import '../theme/app_theme.dart';

/// Overflow-safe trip summary: label + shift, date + time window, and the
/// from → to route. Every text sits inside an [Expanded] or wraps, so long
/// campus names never cause a RenderFlex overflow.
class TripHeader extends StatelessWidget {
  final Trip trip;
  final Widget? trailing;

  const TripHeader({
    super.key,
    required this.trip,
    this.trailing,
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
              child: Text(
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
          ],
        ),
        const SizedBox(height: 4),
        Text(
          trip.scheduleLine, // e.g. 'Tue, Dec 1, 2026 · 8:00 AM – 8:30 AM'
          softWrap: true,
          style: const TextStyle(color: AppColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 14),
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
