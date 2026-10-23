/// Connected-devices screen: exactly two cards — phone and smartwatch —
/// reached from the Profile tab.
///
/// Screen -> [ConnectedDevicesController] -> [ConnectedDevicesRepository] ->
/// [DevicesRepository] + [PlatformHealthBridge] (rules layering).
/// Farsi only, RTL, theme tokens only, light and dark.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/features/connected_devices/connected_devices_controller.dart';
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

class _ConnectedDevicesScreenState
    extends ConsumerState<ConnectedDevicesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(connectedDevicesControllerProvider.notifier).refresh();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final ConnectedDevicesState st = ref.watch(
      connectedDevicesControllerProvider,
    );

    return AppScaffold(
      title: l.connectedDevicesTitle,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => Navigator.of(context).pop(),
      ),
      actions: <Widget>[
        _ConnectAction(l: l),
        const SizedBox(width: AppSpacing.md),
        _ImportAction(l: l),
      ],
      body: _body(l, st),
    );
  }

  Widget _body(AppLocalizations l, ConnectedDevicesState st) {
    return ListView(
      children: <Widget>[
        const SizedBox(height: AppSpacing.xl),
        if (st.connectError != null) ...<Widget>[
          _ErrorCard(l: l, code: st.connectError!),
          const SizedBox(height: AppSpacing.xl),
        ],
        if (st.importError != null) ...<Widget>[
          _ErrorCard(l: l, code: st.importError!),
          const SizedBox(height: AppSpacing.xl),
        ],
        if (st.disconnectError != null) ...<Widget>[
          _ErrorCard(l: l, code: st.disconnectError!),
          const SizedBox(height: AppSpacing.xl),
        ],
        if (st.importResult != null) ...<Widget>[
          _ImportResultCard(l: l, result: st.importResult!),
          const SizedBox(height: AppSpacing.xl),
        ],
        _IntroCard(l: l, platform: st.platform),
        const SizedBox(height: AppSpacing.xl),
        _PhoneCard(l: l, state: st),
        const SizedBox(height: AppSpacing.xl),
        _WatchCard(l: l, state: st, platform: st.platform),
        const SizedBox(height: AppSpacing.xl),
        _DisconnectCard(l: l, state: st),
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }
}

/// The connected-devices screen.
class ConnectedDevicesScreen extends ConsumerStatefulWidget {
  const ConnectedDevicesScreen({super.key});

  @override
  ConsumerState<ConnectedDevicesScreen> createState() =>
      _ConnectedDevicesScreenState();
}

/// The single connect action at the top of the screen (one per platform).
class _ConnectAction extends ConsumerWidget {
  const _ConnectAction({required this.l});

  final AppLocalizations l;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ConnectedDevicesState st = ref.watch(
      connectedDevicesControllerProvider,
    );
    return AppButton(
      label: st.phoneStatus == PhoneStatus.connected
          ? l.connectedAlreadyConnected
          : l.connectedConnect,
      icon: Icons.link,
      variant: AppButtonVariant.primary,
      expand: false,
      isLoading: st.connecting,
      onPressed: st.connecting ? null : () => _showConnectSheet(context, ref),
      semanticLabel: l.connectedConnectSemantic,
    );
  }

  Future<void> _showConnectSheet(BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.tokens.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(AppRadii.modal),
          topRight: Radius.circular(AppRadii.modal),
        ),
      ),
      builder: (_) => _ConnectBottomSheet(l: l),
    );
    if (!context.mounted) return;
    await ref.read(connectedDevicesControllerProvider.notifier).connect();
  }
}

/// The single import action at the top of the screen.
class _ImportAction extends ConsumerWidget {
  const _ImportAction({required this.l});

  final AppLocalizations l;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ConnectedDevicesState st = ref.watch(
      connectedDevicesControllerProvider,
    );
    return AppButton(
      label: l.connectedImportNow,
      icon: Icons.download,
      variant: AppButtonVariant.secondary,
      expand: false,
      isLoading: st.importing,
      onPressed: st.importing
          ? null
          : () => ref
                .read(connectedDevicesControllerProvider.notifier)
                .importNow(),
      semanticLabel: l.connectedImportNowSemantic,
    );
  }
}

/// Intro card: what is read, from which platform, read-only.
class _IntroCard extends StatelessWidget {
  const _IntroCard({required this.l, required this.platform});

  final AppLocalizations l;
  final HealthPlatform platform;

  @override
  Widget build(BuildContext context) {
    final String platformKey = platform == HealthPlatform.android
        ? l.connectedPlatformAndroid
        : l.connectedPlatformIos;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l.connectedIntroTitle,
            style: AppTypeScale.h4.copyWith(color: context.tokens.text),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l.connectedIntroBody(platformKey),
            style: AppTypeScale.body.copyWith(color: context.tokens.textMuted),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l.connectedIntroReadOnly,
            style: AppTypeScale.small.copyWith(
              color: context.tokens.textSubtle,
            ),
          ),
        ],
      ),
    );
  }
}

/// Phone card: status pill, origin label, allowed data chips, last import,
/// record count.
class _PhoneCard extends ConsumerWidget {
  const _PhoneCard({required this.l, required this.state});

  final AppLocalizations l;
  final ConnectedDevicesState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l.connectedPhoneTitle,
                  style: AppTypeScale.h4.copyWith(color: context.tokens.text),
                ),
              ),
              _PhonePill(l: l, status: state.phoneStatus),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (state.phoneOriginLabel != null &&
              state.phoneOriginLabel!.isNotEmpty) ...<Widget>[
            Text(
              l.connectedPhoneOrigin(state.phoneOriginLabel!),
              style: AppTypeScale.small.copyWith(
                color: context.tokens.textSubtle,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (state.phoneAllowedDataTypes.isNotEmpty) ...<Widget>[
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: <Widget>[
                for (final String type in state.phoneAllowedDataTypes)
                  _Chip(label: connectedMetricLabel(l, type)),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (state.phoneLastImportAt != null) ...<Widget>[
            Text(
              l.connectedPhoneLastImport(
                JalaliDates.dateTime(state.phoneLastImportAt!),
              ),
              style: AppTypeScale.small.copyWith(
                color: context.tokens.textMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          Text(
            l.connectedPhoneRecords(
              PersianNumbers.digits(state.phoneRecordCount),
            ),
            style: AppTypeScale.small.copyWith(color: context.tokens.textMuted),
          ),
        ],
      ),
    );
  }
}

/// Status pill with icon + word (color is never the only signal).
class _PhonePill extends StatelessWidget {
  const _PhonePill({required this.l, required this.status});

  final AppLocalizations l;
  final PhoneStatus status;

  @override
  Widget build(BuildContext context) {
    final ({String label, IconData icon, StatusTone tone}) conf = _pillConfig(
      l,
      status,
    );
    return StatusPill(label: conf.label, icon: conf.icon, tone: conf.tone);
  }

  ({String label, IconData icon, StatusTone tone}) _pillConfig(
    AppLocalizations l,
    PhoneStatus s,
  ) {
    return switch (s) {
      PhoneStatus.connected => (
        label: l.connectedStatusConnected,
        icon: Icons.check_circle_outlined,
        tone: StatusTone.success,
      ),
      PhoneStatus.notConnected => (
        label: l.connectedStatusNotConnected,
        icon: Icons.link_off_outlined,
        tone: StatusTone.neutral,
      ),
      PhoneStatus.needsPermission => (
        label: l.connectedStatusNeedsPermission,
        icon: Icons.error_outline,
        tone: StatusTone.primary,
      ),
      PhoneStatus.unavailable => (
        label: l.connectedStatusUnavailable,
        icon: Icons.block_outlined,
        tone: StatusTone.gentleError,
      ),
    };
  }
}

/// Small chip for an allowed data type.
class _Chip extends StatelessWidget {
  const _Chip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: context.tokens.surfaceSunken,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(
          color: context.tokens.outline,
          width: AppSizes.borderWidth,
        ),
      ),
      child: Text(
        label,
        style: AppTypeScale.caption.copyWith(color: context.tokens.textMuted),
      ),
    );
  }
}

/// The single explanation bottom sheet shown before the OS permission
/// dialog: what is read, that nothing is written, and where data lives.
class _ConnectBottomSheet extends StatelessWidget {
  const _ConnectBottomSheet({required this.l});

  final AppLocalizations l;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: AppSpacing.xl,
          end: AppSpacing.xl,
          top: AppSpacing.xl,
          bottom: AppSpacing.xxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l.connectedSheetTitle,
              style: AppTypeScale.h4.copyWith(color: context.tokens.text),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              l.connectedSheetBody,
              style: AppTypeScale.body.copyWith(
                color: context.tokens.textMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              l.connectedSheetLocalNote,
              style: AppTypeScale.small.copyWith(
                color: context.tokens.textSubtle,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: l.connectedSheetConfirm,
              icon: Icons.verified_user_outlined,
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: l.buttonCancel,
              variant: AppButtonVariant.text,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Smartwatch card: one row per brand from the M1 capability matrix. A row
/// appears "with data" only when samples with that brand's origin exist —
/// the app never claims a watch it cannot see.
class _WatchCard extends StatelessWidget {
  const _WatchCard({
    required this.l,
    required this.state,
    required this.platform,
  });

  final AppLocalizations l;
  final ConnectedDevicesState state;
  final HealthPlatform platform;

  @override
  Widget build(BuildContext context) {
    final List<WatchBrandRow> withData = <WatchBrandRow>[
      for (final WatchBrandRow row in state.watchRows)
        if (row.originLabel != null || row.lastImportAt != null) row,
    ];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l.connectedWatchTitle,
            style: AppTypeScale.h4.copyWith(color: context.tokens.text),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l.connectedWatchIntro,
            style: AppTypeScale.small.copyWith(
              color: context.tokens.textSubtle,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (withData.isEmpty)
            Text(
              l.devicesEmptyBody,
              style: AppTypeScale.body.copyWith(
                color: context.tokens.textMuted,
              ),
            )
          else
            for (final WatchBrandRow row in withData) _WatchRow(l: l, row: row),
        ],
      ),
    );
  }
}

/// One visible watch brand: Farsi brand name, capability pill, origin and
/// last-import lines when known.
class _WatchRow extends StatelessWidget {
  const _WatchRow({required this.l, required this.row});

  final AppLocalizations l;
  final WatchBrandRow row;

  @override
  Widget build(BuildContext context) {
    final ({String label, IconData icon, StatusTone tone}) conf = _capConf(
      l,
      row.capability,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  _brandLabel(l, row.brand),
                  style: AppTypeScale.bodyMedium.copyWith(
                    color: context.tokens.text,
                  ),
                ),
              ),
              StatusPill(label: conf.label, icon: conf.icon, tone: conf.tone),
            ],
          ),
          if (row.originLabel != null && row.originLabel!.isNotEmpty)
            Text(
              l.connectedWatchOrigin(row.originLabel!),
              style: AppTypeScale.small.copyWith(
                color: context.tokens.textSubtle,
              ),
            ),
          if (row.lastImportAt != null)
            Text(
              l.connectedWatchLastImport(
                JalaliDates.dateTime(row.lastImportAt!),
              ),
              style: AppTypeScale.small.copyWith(
                color: context.tokens.textSubtle,
              ),
            ),
        ],
      ),
    );
  }

  String _brandLabel(AppLocalizations l, WatchBrand b) => switch (b) {
    WatchBrand.samsung => l.connectedBrandSamsung,
    WatchBrand.apple => l.connectedBrandApple,
    WatchBrand.xiaomi => l.connectedBrandXiaomi,
    WatchBrand.unknown => l.connectedBrandUnknown,
  };

  ({String label, IconData icon, StatusTone tone}) _capConf(
    AppLocalizations l,
    WatchCapability cap,
  ) {
    return switch (cap) {
      WatchCapability.supported => (
        label: l.connectedCapSupported,
        icon: Icons.check_circle_outlined,
        tone: StatusTone.success,
      ),
      WatchCapability.dependsOnWatchApp => (
        label: l.connectedCapDependsOnWatchApp,
        icon: Icons.watch_later_outlined,
        tone: StatusTone.primary,
      ),
      WatchCapability.unverified => (
        label: l.connectedCapUnverified,
        icon: Icons.help_outline,
        tone: StatusTone.neutral,
      ),
      WatchCapability.notPossibleOnPlatform => (
        label: l.connectedCapNotPossible,
        icon: Icons.block_outlined,
        tone: StatusTone.gentleError,
      ),
    };
  }
}

/// Disconnect card: stops future imports (records already imported stay on
/// the phone) and offers opening the system settings to revoke permission.
class _DisconnectCard extends ConsumerWidget {
  const _DisconnectCard({required this.l, required this.state});

  final AppLocalizations l;
  final ConnectedDevicesState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l.connectedDisconnectTitle,
            style: AppTypeScale.h4.copyWith(color: context.tokens.text),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l.connectedDisconnectBody,
            style: AppTypeScale.body.copyWith(color: context.tokens.textMuted),
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: l.connectedDisconnectAction,
            icon: Icons.link_off_outlined,
            variant: AppButtonVariant.secondary,
            isLoading: state.disconnecting,
            onPressed: state.disconnecting
                ? null
                : () => ref
                      .read(connectedDevicesControllerProvider.notifier)
                      .disconnect(),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: l.connectedOpenSettings,
            icon: Icons.settings_outlined,
            variant: AppButtonVariant.text,
            onPressed: () => ref
                .read(connectedDevicesControllerProvider.notifier)
                .openSystemSettings(),
          ),
        ],
      ),
    );
  }
}

/// One Farsi error sentence per known code; unknown codes collapse to a
/// generic retry sentence (never raw backend text — rule 5).
String connectedErrorText(AppLocalizations l, String code) {
  return switch (code) {
    'healthConnectNotInstalled' => l.connectedErrNotInstalled,
    'permissionDenied' => l.connectedErrPermissionDenied,
    'permissionPartial' => l.connectedErrPermissionPartial,
    'importFailed' => l.connectedErrImportFailed,
    'signedOut' => l.connectedErrSignedOut,
    'offline' => l.errorOffline,
    'network' => l.errorNetwork,
    'timeout' => l.errorTimeout,
    _ => l.connectedErrUnknown,
  };
}

/// Farsi label for one granted data type chip; unknown keys show the raw
/// contract key (never invented, always readable).
String connectedMetricLabel(AppLocalizations l, String key) {
  return switch (key) {
    'heart_rate' => l.metricHeartRate,
    'steps' => l.metricSteps,
    'sleep' => l.metricSleep,
    'spo2' => l.metricSpo2,
    'weight' => l.metricWeight,
    'temperature' => l.metricTemperature,
    'blood_pressure' => l.metricBloodPressure,
    'glucose' => l.metricGlucose,
    _ => key,
  };
}

/// One error box with an icon and the already-localized Farsi sentence for
/// [code]. Never shows raw backend text.
class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.l, required this.code});

  final AppLocalizations l;
  final String code;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: <Widget>[
          Icon(Icons.error_outline, color: context.tokens.error),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              connectedErrorText(l, code),
              style: AppTypeScale.body.copyWith(color: context.tokens.text),
            ),
          ),
        ],
      ),
    );
  }
}

/// The result of a completed import: how many new records were added, or a
/// quiet "nothing new" sentence. Never a medical interpretation — just a
/// count (rule 7).
class _ImportResultCard extends StatelessWidget {
  const _ImportResultCard({required this.l, required this.result});

  final AppLocalizations l;
  final HealthImportResult result;

  @override
  Widget build(BuildContext context) {
    final String sentence = result.newRecordCount > 0
        ? l.connectedImportDone(PersianNumbers.digits(result.newRecordCount))
        : l.connectedImportNone;
    return AppCard(
      child: Row(
        children: <Widget>[
          Icon(Icons.download_done_outlined, color: context.tokens.success),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              sentence,
              style: AppTypeScale.body.copyWith(color: context.tokens.text),
            ),
          ),
        ],
      ),
    );
  }
}
