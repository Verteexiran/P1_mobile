import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/core/theme/app_theme.dart';
import 'package:test_p1/core/theme/app_tokens.dart';
import 'package:test_p1/core/theme/app_type_scale.dart';
import 'package:test_p1/l10n/app_localizations.dart';

/// Health Overview screen — dedicated screen for viewing vitals and health metrics.
class HealthOverviewScreen extends ConsumerfulWidget {
  const HealthOverviewScreen({super.key});

  @override
  ConsumerState<HealthOverviewScreen> createState() =>
      _HealthOverviewScreenState();
}

class _HealthOverviewScreenState extends ConsumerState<HealthOverviewScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
        () => ref.read(healthOverviewControllerProvider.notifier).loadData());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final HealthOverviewState state =
        ref.watch(healthOverviewControllerProvider);
    final AppThemeTokens tokens = context.tokens;

    return Scaffold(
      appBar: _buildAppBar(context, l10n, tokens),
      body: CustomScrollView(
        slivers: const <Widget>[_HealthHeader(), _HealthMetricsGrid()],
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
      toolbarHeight: kToolbarHeight,
      title: const SizedBox.shrink(),
      actions: [
        IconButton(
          icon: const Icon(Icons.notifications_outlined),
          onPressed: _onNotification,
          tooltip: l10n.notifications,
        ),
      ],
    );
  }

  void _onNotification() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Notifications'),
        duration: Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}