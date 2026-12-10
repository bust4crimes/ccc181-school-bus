import 'package:flutter/material.dart';
import '../theme/clay_theme.dart';
import '../widgets/clay_widgets.dart';

class RouteCard extends StatelessWidget {
  final String routeNumber;
  final String departure;
  final String destination;

  const RouteCard({
    super.key,
    required this.routeNumber,
    required this.departure,
    required this.destination,
  });

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClayBadge(
            label: 'ROUTE $routeNumber',
            color: ClayColors.primary,
            backgroundColor: ClayColors.primarySoft,
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              const Icon(Icons.circle, size: 11, color: ClayColors.ok),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  departure,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: ClayColors.text,
                  ),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.only(left: 3),
            child: Icon(Icons.more_vert, color: ClayColors.muted),
          ),
          Row(
            children: [
              const Icon(Icons.location_on, size: 17, color: ClayColors.bad),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  destination,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: ClayColors.text,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
