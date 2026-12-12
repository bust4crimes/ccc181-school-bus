import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../data/scanner_store.dart';
import '../models/scan_history.dart';
import '../theme/clay_theme.dart';
import '../widgets/clay_widgets.dart';

/// Screen showing the history of confirmed boardings, stored locally via
/// SharedPreferences. Uses the 3D Sculpted White & Magenta Clay UI design.
class ScanHistoryScreen extends StatefulWidget {
  const ScanHistoryScreen({super.key});

  @override
  State<ScanHistoryScreen> createState() => _ScanHistoryScreenState();
}

class _ScanHistoryScreenState extends State<ScanHistoryScreen> {
  final ScrollController _scrollController = ScrollController();

  /// Handles the user selecting "Clear History"
  Future<void> _clearHistory() async {
    final store = context.read<ScannerStore>();
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (ctx) => ClayDialog(
        title: const Text('Clear Scan History'),
        content: const Text(
          'Are you sure you want to clear all confirmed boardings from history?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
              foregroundColor: ClayColors.bad,
            ),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (shouldClear == true) {
      await store.clearHistory();
      if (mounted) {
        setState(() {});
      }
      if (mounted) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ScannerStore>();
    // Only confirmed boardings are shown; legacy scanned-only/invalid entries
    // persisted by older app versions stay hidden.
    final history = store.boardingHistory;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan History'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back to scanner',
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: TextButton(
              // Clear all persisted entries, including hidden legacy ones.
              onPressed: store.scanHistory.isNotEmpty ? _clearHistory : null,
              child: const Text(
                'Clear History',
                style: TextStyle(
                  color: ClayColors.bad,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          controller: _scrollController,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (history.isEmpty)
                const _EmptyState()
              else ...history.map((item) => _HistoryItem(item: item)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Empty state shown when there are no scanned tickets yet.
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.history_outlined,
          size: 64,
          color: ClayColors.cushionBottom,
        ),
        const SizedBox(height: 16),
        const Text(
          'No Confirmed Boardings Yet',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: ClayColors.text,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Confirmed boardings will appear here.',
          style: TextStyle(
            color: ClayColors.muted,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

/// Individual history item card with 3D clay styling.
class _HistoryItem extends StatelessWidget {
  final ScanHistoryItem item;

  const _HistoryItem({required this.item});

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reference: ${item.reference}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: ClayColors.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Passenger: ${item.passengerName}',
                      style: TextStyle(
                        fontSize: 12,
                        color: ClayColors.muted,
                      ),
                    ),
                    Text(
                      'Student ID: ${item.studentId}',
                      style: TextStyle(
                        fontSize: 12,
                        color: ClayColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.receipt_outlined,
                color: ClayColors.primary,
                size: 24,
              ),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Trip/Route: ${item.tripRoute}',
                      style: TextStyle(
                        fontSize: 12,
                        color: ClayColors.muted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Boarded: ${_formatDate(item.timestamp)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: ClayColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              ClayChip(
                label: item.status,
                selected: false,
                onTap: null,
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.schedule,
                size: 16,
                color: ClayColors.muted,
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final formatter = DateFormat('yyyy-MM-dd HH:mm');
    return formatter.format(date);
  }
}