import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/core/theme/app_theme.dart';
import 'package:test_p1/core/theme/app_tokens.dart';
import 'package:test_p1/core/theme/app_type_scale.dart';
import 'package:test_p1/features/ai/ai_screen.dart';
import 'package:test_p1/features/home/dashboard_controller.dart';
import 'package:test_p1/features/home/components/daily_summary_card.dart';
import 'package:test_p1/features/home/components/health_metrics_grid.dart';
import 'package:test_p1/features/home/components/recent_activity_list.dart';
import 'package:test_p1/l10n/app_localizations.dart';

/// The main Home Dashboard screen — redesigned with the warm ivory, forest-green,
/// sage, teal, and gold design system.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
        () => ref.read(dashboardControllerProvider.notifier).refresh());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final DashboardState = ref.watch(dashboardControllerProvider);
    final AppThemeTokens tokens = context.tokens;

    return Scaffold(
      appBar: _buildAppBar(context, l10n, tokens),
      body: CustomScrollView(
        slivers: <Widget>[
          // Header / Persian date / greeting ---
          SliverToBoxAdapter(
            child: _LargePersianHeader(tokens: tokens),
          ),

          // Daily summary card ---
          SliverToBoxAdapter(
            child: DailySummaryCard(
              summary: DashboardState.summary,
              onQuickAction: _onQuickAction,
            ),
          ),

          // Health metrics grid (2 columns) ---
          SliverToBoxAdapter(
            child: HealthMetricsGrid(
              latestValues: DashboardState.latestValues,
              kDashboardMetrics: kDashboardMetrics,
            ),
          ),

          // AI Assistant entry ---
          SliverToBoxAdapter(
            child: AIEntryCard(
              title: l10n.aiAssistantTitle,
              subtitle: l10n.aiAssistantSubtitle,
              leading: const Icon(Icons.medical_services_outlined,
                  color: Color(0xFF8172D2)),
              onTap: _onAiTap,
            ),
          ),

          // Recent activity timeline ---
          RecentActivityList(
            kDashboardMetrics: kDashboardMetrics,
            onSeeAll: _onSeeAll,
          ),
        ],
      ),
    );
  }

  AppBar _buildAppBar(
    BuildContext context,
    AppLocalizations l10n,
    AppThemeTokens tokens,
  ) {
    return AppBar(
      automaticallyImplyLeading: false,
      toolbarHeight: 120,
      flexiblePadding: const EdgeInsets.only(bottom: AppSpacing.xl),
      title: const SizedBox.shrink(),
      actions: [
        // Notification icon
        NotificationButton(onTap: () => _onNotificationTap()),
        // Profile/avatar action
        const Padding(
          padding: EdgeInsets.only(right: AppSpacing.md),
          child: CircleAvatar(
            radius: 18,
            backgroundColor: Color(0xFFE2EFEB),
            child: Icon(Icons.person_outlined,
                size: 18, color: Color(0xFF5A7A7A)),
          ),
        ),
      ],
    );
  }

  void _onQuickAction() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Quick action triggered'),
        duration: Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _onAiTap() {
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AIScreen()),
    );
  }

  void _onNotificationTap() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Notifications tapped'),
        duration: Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _onSeeAll() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('See all activity'),
        duration: Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
