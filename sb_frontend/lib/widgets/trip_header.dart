import 'package:flutter/material.dart';
import '../models/trip.dart';
import '../theme/clay_theme.dart';
import '../widgets/clay_widgets.dart';

/// Overflow-safe trip summary: label + shift, date + time window, and the
/// from → to route. Every text sits inside an [Expanded] or wraps, so long
/// campus names never cause a RenderFlex overflow.
class TripHeader extends StatelessWidget {
  final Trip trip;
  final Widget? trailing;

  /// When true the schedule title renders as a compact pill badge and the
  /// date (bold) with the departure window beneath it become the headline
  /// used on trip cards.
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
        if (emphasizeDeparture) ...[
          // Meta row: schedule pill on the left, status chip on the right.
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: ClayBadge(
                  label: trip.scheduleTitle, // e.g. 'A1 · Afternoon'
                  color: ClayColors.primary,
                  backgroundColor: ClayColors.primarySoft,
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ],
          ),
          const SizedBox(height: 10),
          // Full-width headline: the date sits on its own line and the
          // departure window directly underneath it, so the range never wraps
          // in the middle and the date stays the prominent anchor.
          _ScheduleLines(trip: trip, emphasized: true),
          const SizedBox(height: 8),
        ] else ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  trip.scheduleTitle, // e.g. 'M1 · Morning'
                  softWrap: true,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: ClayColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ],
          ),
          const SizedBox(height: 4),
          _ScheduleLines(trip: trip, emphasized: false),
          const SizedBox(height: 14),
        ],
        Row(
          children: [
            const Icon(Icons.circle, color: ClayColors.ok, size: 12),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                trip.from,
                softWrap: true,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: ClayColors.text,
                ),
              ),
            ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.only(left: 3),
          child: Icon(Icons.more_vert, color: ClayColors.muted, size: 18),
        ),
        Row(
          children: [
            const Icon(Icons.location_on, color: ClayColors.bad, size: 17),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                trip.to,
                softWrap: true,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: ClayColors.text,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Date on line one and departure window on line two.
///
/// Both lines are stacked in a [Column] so the date reads as the anchor and the
/// time range never wraps in the middle. The emphasized variant is the trip-card
/// headline; the standard variant is used in booking, history and e-ticket
/// headers.
class _ScheduleLines extends StatelessWidget {
  final Trip trip;
  final bool emphasized;

  const _ScheduleLines({required this.trip, required this.emphasized});

  @override
  Widget build(BuildContext context) {
    if (emphasized) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            trip.dateLabel, // e.g. 'Wed, Dec 9, 2026'
            softWrap: true,
            style: TextStyle(
              color: ClayColors.text,
              fontWeight: FontWeight.bold,
              fontSize: 22,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 5),
          // Scale down instead of wrapping or ellipsizing, so the whole range
          // stays on one line even on very narrow surfaces.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              trip.windowLabel, // e.g. '8:00 AM – 8:30 AM'
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                color: ClayColors.muted,
                fontWeight: FontWeight.w600,
                fontSize: 17,
                height: 1.2,
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          trip.dateLabel,
          softWrap: true,
          style: TextStyle(
            color: ClayColors.text,
            fontWeight: FontWeight.w600,
            fontSize: 13,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          trip.windowLabel,
          softWrap: true,
          style: TextStyle(
            color: ClayColors.muted,
            fontWeight: FontWeight.w500,
            fontSize: 13,
            height: 1.3,
          ),
        ),
      ],
    );
  }
}
