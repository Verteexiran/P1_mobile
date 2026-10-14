import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_card.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/friendly_error.dart';
import 'package:test_p1/design_system/components/status_pill.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/dev_server_check/server_check_controller.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Debug-only screen that calls `GET /health` and `GET /ready`.
///
/// Shows each result, its latency and its `X-Request-ID` with the design
/// system components. The route is only registered when `kDebugMode` is
/// true, so this file is unreachable in a release build.
class ServerCheckScreen extends ConsumerWidget {
  const ServerCheckScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ServerCheckState state = ref.watch(serverCheckProvider);
    return AppScaffold(
      title: context.l10n.serverCheckTitle,
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        children: <Widget>[
          Text(
            context.l10n.serverCheckBody,
            style: AppTypeScale.small.copyWith(
              color: context.tokens.textMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: context.l10n.serverCheckRun,
            icon: Icons.cloud_outlined,
            isLoading: state.running,
            onPressed: state.running
                ? null
                : () => ref.read(serverCheckProvider.notifier).check(),
          ),
          const SizedBox(height: AppSpacing.lg),
          _ProbeCard(
            label: context.l10n.serverCheckHealth,
            result: state.health,
            icon: Icons.favorite_outline,
          ),
          const SizedBox(height: AppSpacing.md),
          _ProbeCard(
            label: context.l10n.serverCheckReady,
            result: state.ready,
            icon: Icons.check_circle_outline,
          ),
          if (state.health != null && !state.health!.ok) ...<Widget>[
            const SizedBox(height: AppSpacing.lg),
            FriendlyError(
              title: context.l10n.errorTitle,
              message: context.l10n.serverCheckFailed,
              onRetry: state.running
                  ? null
                  : () => ref.read(serverCheckProvider.notifier).check(),
              retryLabel: context.l10n.errorRetry,
            ),
          ],
        ],
      ),
    );
  }
}

class _ProbeCard extends StatelessWidget {
  const _ProbeCard({
    required this.label,
    required this.result,
    required this.icon,
  });

  final String label;
  final ProbeResult? result;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final ProbeResult? probe = result;
    final StatusTone tone = probe == null
        ? StatusTone.neutral
        : probe.ok
        ? StatusTone.success
        : StatusTone.gentleError;
    final String stateWord = probe == null
        ? context.l10n.serverCheckNotRun
        : probe.ok
        ? context.l10n.serverCheckOk
        : context.l10n.serverCheckFailed;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text(label, style: AppTypeScale.bodyMedium)),
              StatusPill(label: stateWord, icon: icon, tone: tone),
            ],
          ),
          if (probe != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Text(
              probe.summary,
              style: AppTypeScale.small.copyWith(
                color: context.tokens.text,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              context.l10n.serverCheckLatency(
                PersianNumbers.toPersian(
                  probe.latency.inMilliseconds.toString(),
                ),
              ),
              style: AppTypeScale.caption,
            ),
            if (probe.requestId != null && probe.requestId!.isNotEmpty)
              Text(
                context.l10n.serverCheckRequestId(probe.requestId!),
                style: AppTypeScale.caption,
              ),
          ],
        ],
      ),
    );
  }
}
