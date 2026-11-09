import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/core/theme/app_theme.dart';
import 'package:test_p1/core/theme/app_tokens.dart';
import 'package:test_p1/core/theme/app_type_scale.dart';
import 'package:test_p1/features/home/components/timeline_item.dart';
import 'package:test_p1/l10n/app_localizations.dart';

/// Recent activity timeline section.
/// Vertically arranged recent activity items with small colored icons,
/// activity title, date/time, and supporting detail.
class RecentActivityList extends StatefulWidget {
  final List<String> kDashboardMetrics;
  final VoidCallback onSeeAll;

  const RecentActivityList({
    required this.kDashboardMetrics,
    required this.onSeeAll,
    super.key,
  });

  @override
  State<RecentActivityList> createState() => _RecentActivityListState();
}

class _RecentActivityListState extends ConsumerState<RecentActivityList> {
  @override
  void initState() {
    super.initState();
    // Load recent activity data on init
    Future.microtask(_loadActivity);
  }

  Future<void> _loadActivity() async {
    // TODO: Load from dashboard controller or health records
    // For now, data will be populated from the dashboard state
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.tokens;

    // Build recent activity items from dashboard metrics' latest records
    final List<TimelineItem> items = _buildActivityItems(context);

    return Container(
      margin: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Section heading with See-all action
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  l10n.recentActivity,
                  style: AppTypeScale.h4.copyWith(
                    color: tokens.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextButton(
                  onPressed: widget.onSeeAll,
                  child: Text(l10n.seeAll),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          // Vertically arranged recent activity items
          ...items.map((TimelineItem item) => item).toList(),
        ],
      ),
    );
  }

  List<TimelineItem> _buildActivityItems(BuildContext context) {
    // Generate sample activity items based on available metrics data
    // In production, these would come from the dashboard controller's state
    final List<TimelineItem> items = [];

    // Example activity items - will be populated from actual data
    final now = DateTime.now();

    // Heart rate activity
    items.add(TimelineItem(
      time: '${now.hour}:${now.minute.toString().padLeft(2, '0')} PM',
      label: l10n.heartRateActive,
      subtitle: l10n.heartRateNormal,
    ));

    // Sleep activity
    items.add(TimelineItem(
      time: '${now.day}/${now.month}',
      label: l10n.sleepUpdated,
      subtitle: l10n.sleepGood,
    ));

    // Water/steps activity
    items.add(TimelineItem(
      time: '${now.day} ${l10n.today}',
      label: l10n.stepsCompleted,
      subtitle: '10,000 steps',
    ));

    return items;
  }
}