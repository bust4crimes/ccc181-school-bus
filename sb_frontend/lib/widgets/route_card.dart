import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ROUTE $routeNumber',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              const Icon(
                Icons.circle,
                size: 11,
                color: AppColors.ok,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  departure,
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
            child: Icon(
              Icons.more_vert,
              color: AppColors.muted,
            ),
          ),
          Row(
            children: [
              const Icon(
                Icons.location_on,
                size: 17,
                color: AppColors.bad,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  destination,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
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
