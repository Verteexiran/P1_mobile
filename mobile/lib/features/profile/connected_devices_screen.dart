import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/features/connected_devices/connected_devices_providers.dart';
import 'package:test_p1/core/features/connected_devices/connected_devices_state.dart';
import 'package:test_p1/core/features/health/health_platform.dart';
import 'package:test_p1/core/features/health/platform_health_bridge.dart';
import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_card.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/status_pill.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Shows phone health-store access and the available smartwatch brands.
class ConnectedDevicesScreen extends ConsumerWidget {
  const ConnectedDevicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final ConnectedDevicesState state = ref.watch(
      connectedDevicesControllerProvider,
    );

    return AppScaffold(
      title: l10n.connectedDevicesTitle,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _buildPhoneCard(context, ref, l10n, state),
            const SizedBox(height: AppSpacing.xl),
            _buildWatchCard(context, ref, l10n, state),
            const SizedBox(height: AppSpacing.xl),
            _buildDisconnectButton(context, ref, l10n, state),
          ],
        ),
      ),
    );
  }

  Widget _buildPhoneCard(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    ConnectedDevicesState state,
  ) {
    final String platformLabel = state.platform == HealthPlatform.android
        ? l10n.connectedPlatformAndroid
        : l10n.connectedPlatformIos;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.connectedPhoneTitle,
            style: AppTypeScale.h3.copyWith(color: context.tokens.text),
          ),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: StatusPill(
              label: _phoneStatusLabel(l10n, state.phoneStatus),
              icon: _phoneStatusIcon(state.phoneStatus),
              tone: _phoneStatusTone(state.phoneStatus),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            platformLabel,
            style: AppTypeScale.small.copyWith(color: context.tokens.textMuted),
          ),
          if (state.phoneOriginLabel case final String origin) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.connectedPhoneOrigin(origin),
              style: AppTypeScale.small.copyWith(
                color: context.tokens.textMuted,
              ),
            ),
          ],
          if (state.phoneLastImportAt
              case final DateTime lastImport) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.connectedPhoneLastImport(
                JalaliDates.dateTime(lastImport.toUtc()),
              ),
              style: AppTypeScale.small.copyWith(
                color: context.tokens.textMuted,
              ),
            ),
          ],
          if (state.phoneRecordCount > 0) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.connectedPhoneRecords(
                PersianNumbers.toPersian(state.phoneRecordCount.toString()),
              ),
              style: AppTypeScale.small.copyWith(
                color: context.tokens.textMuted,
              ),
            ),
          ],
          if (state.connectError case final String error) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            _errorText(context, _connectErrorMessage(l10n, error)),
          ],
          if (state.importError case final String error) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            _errorText(context, _importErrorMessage(l10n, error)),
          ],
          if (state.importResult
              case final HealthImportResult result) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Text(
              result.newRecordCount > 0
                  ? l10n.connectedImportDone(
                      PersianNumbers.toPersian(
                        result.newRecordCount.toString(),
                      ),
                    )
                  : l10n.connectedImportNone,
              style: AppTypeScale.small.copyWith(color: context.tokens.success),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: state.phoneStatus == PhoneStatus.connected
                ? l10n.connectedAlreadyConnected
                : l10n.connectedConnect,
            semanticLabel: l10n.connectedConnectSemantic,
            icon: Icons.link,
            isLoading: state.connecting,
            onPressed: state.connecting
                ? null
                : () => _confirmConnect(context, ref, l10n, state.platform),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: l10n.connectedImportNow,
            semanticLabel: l10n.connectedImportNowSemantic,
            icon: Icons.download,
            variant: AppButtonVariant.secondary,
            isLoading: state.importing,
            onPressed: state.importing
                ? null
                : () => ref
                      .read(connectedDevicesControllerProvider.notifier)
                      .importNow(),
          ),
        ],
      ),
    );
  }

  Widget _buildWatchCard(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    ConnectedDevicesState state,
  ) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.connectedWatchTitle,
            style: AppTypeScale.h3.copyWith(color: context.tokens.text),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.connectedWatchIntro,
            style: AppTypeScale.small.copyWith(color: context.tokens.textMuted),
          ),
          for (final WatchBrandRow row in state.watchRows) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            _buildWatchRow(context, ref, l10n, state.platform, row),
          ],
        ],
      ),
    );
  }

  Widget _buildWatchRow(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    HealthPlatform platform,
    WatchBrandRow row,
  ) {
    final bool available = row.enabled;
    final String capabilityLabel = switch (row.capability) {
      WatchCapability.supported => l10n.connectedCapSupported,
      WatchCapability.dependsOnWatchApp => l10n.connectedCapDependsOnWatchApp,
      WatchCapability.notPossibleOnPlatform => l10n.connectedCapNotPossible,
      WatchCapability.unverified => l10n.connectedCapUnverified,
    };
    final String? disabledReason = available
        ? null
        : platformBrandDisabledReason(platform, row.brand);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(_brandIcon(row.brand), color: context.tokens.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  _brandLabel(l10n, row.brand),
                  style: AppTypeScale.bodyMedium.copyWith(
                    color: context.tokens.text,
                  ),
                ),
              ),
              StatusPill(
                label: capabilityLabel,
                icon: available ? Icons.check_circle_outline : Icons.block,
                tone: available ? StatusTone.primary : StatusTone.neutral,
              ),
            ],
          ),
          if (disabledReason != null) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Text(
              disabledReason,
              style: AppTypeScale.small.copyWith(
                color: context.tokens.textMuted,
              ),
            ),
          ],
          if (row.originLabel case final String origin) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.connectedWatchOrigin(origin),
              style: AppTypeScale.small.copyWith(
                color: context.tokens.textMuted,
              ),
            ),
          ],
          if (row.lastImportAt case final DateTime lastImport) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.connectedWatchLastImport(
                JalaliDates.dateTime(lastImport.toUtc()),
              ),
              style: AppTypeScale.small.copyWith(
                color: context.tokens.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDisconnectButton(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    ConnectedDevicesState state,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (state.disconnectError != null) ...<Widget>[
          _errorText(context, _genericErrorMessage(l10n)),
          const SizedBox(height: AppSpacing.sm),
        ],
        AppButton(
          label: l10n.connectedDisconnectAction,
          icon: Icons.link_off,
          variant: AppButtonVariant.secondary,
          isLoading: state.disconnecting,
          onPressed: state.disconnecting
              ? null
              : () => ref
                    .read(connectedDevicesControllerProvider.notifier)
                    .disconnect(),
        ),
      ],
    );
  }

  Future<void> _confirmConnect(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    HealthPlatform platform,
  ) async {
    final String platformLabel = platform == HealthPlatform.android
        ? l10n.connectedPlatformAndroid
        : l10n.connectedPlatformIos;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(l10n.connectedSheetTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(l10n.connectedIntroBody(platformLabel)),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.connectedIntroReadOnly),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.connectedSheetLocalNote),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.buttonSecondary),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.connectedSheetConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await ref.read(connectedDevicesControllerProvider.notifier).connect();
  }

  Widget _errorText(BuildContext context, String message) {
    return Text(
      message,
      style: AppTypeScale.small.copyWith(color: context.tokens.error),
    );
  }

  String _phoneStatusLabel(AppLocalizations l10n, PhoneStatus status) {
    return switch (status) {
      PhoneStatus.connected => l10n.connectedStatusConnected,
      PhoneStatus.notConnected => l10n.connectedStatusNotConnected,
      PhoneStatus.needsPermission => l10n.connectedStatusNeedsPermission,
      PhoneStatus.unavailable => l10n.connectedStatusUnavailable,
    };
  }

  IconData _phoneStatusIcon(PhoneStatus status) {
    return switch (status) {
      PhoneStatus.connected => Icons.check_circle_outline,
      PhoneStatus.notConnected => Icons.link_off,
      PhoneStatus.needsPermission => Icons.lock_outline,
      PhoneStatus.unavailable => Icons.cloud_off,
    };
  }

  StatusTone _phoneStatusTone(PhoneStatus status) {
    return switch (status) {
      PhoneStatus.connected => StatusTone.success,
      PhoneStatus.notConnected => StatusTone.neutral,
      PhoneStatus.needsPermission => StatusTone.berry,
      PhoneStatus.unavailable => StatusTone.gentleError,
    };
  }

  String _brandLabel(AppLocalizations l10n, WatchBrand brand) {
    return switch (brand) {
      WatchBrand.samsung => l10n.connectedBrandSamsung,
      WatchBrand.apple => l10n.connectedBrandApple,
      WatchBrand.xiaomi => l10n.connectedBrandXiaomi,
      WatchBrand.unknown => l10n.connectedBrandUnknown,
    };
  }

  IconData _brandIcon(WatchBrand brand) {
    return switch (brand) {
      WatchBrand.samsung => Icons.android,
      WatchBrand.apple => Icons.watch,
      WatchBrand.xiaomi => Icons.watch,
      WatchBrand.unknown => Icons.help_outline,
    };
  }

  String _connectErrorMessage(AppLocalizations l10n, String error) {
    return switch (error) {
      'healthConnectNotInstalled' => l10n.connectedErrNotInstalled,
      'permissionDenied' => l10n.connectedErrPermissionDenied,
      'permissionPartial' => l10n.connectedErrPermissionPartial,
      _ => _genericErrorMessage(l10n),
    };
  }

  String _importErrorMessage(AppLocalizations l10n, String error) {
    return switch (error) {
      'signedOut' => l10n.connectedErrSignedOut,
      'importFailed' => l10n.connectedErrImportFailed,
      'permissionDenied' => l10n.connectedErrPermissionDenied,
      'permissionPartial' => l10n.connectedErrPermissionPartial,
      _ => _genericErrorMessage(l10n),
    };
  }

  String _genericErrorMessage(AppLocalizations l10n) {
    return l10n.connectedErrUnknown;
  }
}
