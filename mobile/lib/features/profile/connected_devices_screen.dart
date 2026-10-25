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
      children: <Widget>[_PhoneSection(l: l, state: st), const SizedBox(height: AppSpacing.xl), _WatchSection(l: l, state: st, platform: st.platform), const SizedBox(height: AppSpacing.xxl), _DisconnectCard(l: l, state: st)],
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

/// Phone connection status section.
Widget _PhoneSection({required AppLocalizations l, required ConnectedDevicesState state}) {
  return AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[_StatusRow(l: l, phoneStatus: state.phoneStatus), const SizedBox(height: AppSpacing.xs), _OriginLabel(l: l, originLabel: state.phoneOriginLabel), const SizedBox(height: AppSpacing.xs), _AllowedTypesRow(l: l, allowedTypes: state.phoneAllowedDataTypes), const SizedBox(height: AppSpacing.md), _ImportStatsRow(l: l, lastImportAt: state.phoneLastImportAt(), recordCount: state.phoneRecordCount),],
    ),
  );
}

/// Watch brand section with three tiles.
Widget _WatchSection({required AppLocalizations l, required ConnectedDevicesState state, required HealthPlatform platform}) {
  return AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[for (final brand in WatchBrand.values) _WatchBrandTile(l: l, brand: brand, capability: watchCapability(brand, platform), onRegister: () => _onRegisterBrand(brand, platform))],
    ),
  );
}

/// Row showing phone connection status pill.
Widget _StatusRow({required AppLocalizations l, required PhoneStatus phoneStatus}) {
  final config = switch (phoneStatus) {
    PhoneStatus.connected => (label: l.connectedStatusConnected, icon: Icons.check_circle_outlined, tone: StatusTone.success),
    PhoneStatus.notConnected => (label: l.connectedStatusNotConnected, icon: Icons.link_off_outlined, tone: StatusTone.neutral),
    PhoneStatus.needsPermission => (label: l.connectedStatusNeedsPermission, icon: Icons.error_outline, tone: StatusTone.primary),
    PhoneStatus.unavailable => (label: l.connectedStatusUnavailable, icon: Icons.block_outlined, tone: StatusTone.gentleError),
  };
  return StatusPill(label: config.label, icon: config.icon, tone: config.tone);
}

/// Row showing the data source/origin label.
Widget _OriginLabel({required AppLocalizations l, required String? originLabel}) {
  return originLabel != null
      ? Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            children: <Widget>[Expanded(child: Text(l.connectedPhoneOrigin + ': ' + originLabel, style: AppTypeScale.small.copyWith(color: context.tokens.textSubtle)))],
          ),
        )
      : const SizedBox.shrink();
}

/// Row showing allowed data types chips.
Widget _AllowedTypesRow({required AppLocalizations l, required List<String> allowedTypes}) {
  if (allowedTypes.isEmpty) return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
    child: Wrap(
      spacing: AppSpacing.xs,
      children: <Widget>[for (final type in allowedTypes) _DataTypeChip(l: l, key: type)],
    ),
  );
}

/// Chip for one allowed data type.
Widget _DataTypeChip({required AppLocalizations l, required String key}) {
  return FilterChip(
    label: Text(connectedMetricLabel(l, key), style: AppTypeScale.small),
    selected: true,
    onSelected: (_) {},
  );
}

/// Row showing import statistics (last import time + record count).
Widget _ImportStatsRow({required AppLocalizations l, required DateTime? lastImportAt, required int recordCount}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
    child: Row(
      children: <Widget>[Text(l.connectedPhoneLastImport.replaceAll('{when}', lastImportAt != null ? JalaliDates.toJalaliString(lastImportAt!) : l.connectedNever), style: AppTypeScale.body.copyWith(color: context.tokens.textSubtle)), const Spacer(), Text(l.connectedPhoneRecords.replaceAll('{count}', PersianNumbers.digits(recordCount)), style: AppTypeScale.body.copyWith(color: context.tokens.textSubtle)),],
    ),
  );
}

/// Watch brand tile showing capability status and register button.
Widget _WatchBrandTile({required AppLocalizations l, required WatchBrand brand, required WatchCapability capability, required VoidCallback onRegister}) {
  final String brandName;
  switch (brand) {
    case WatchBrand.samsung:
      brandName = l.connectedBrandSamsung;
      break;
    case WatchBrand.apple:
      brandName = l.connectedBrandApple;
      break;
    case WatchBrand.xiaomi:
      brandName = l.connectedBrandXiaomi;
      break;
    case WatchBrand.unknown:
      brandName = l.connectedBrandUnknown;
      break;
  }
  final String? disabledReason = platformBrandDisabledReason(platform, brand);
  final bool isEnabled = capability != WatchCapability.notPossibleOnPlatform;
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
    child: AppCard(
      child: ListTile(
        title: Text(brandName, style: AppTypeScale.body),
        trailing: switch (capability) {
          WatchCapability.supported => _EnabledStatus(l: l),
          WatchCapability.dependsOnWatchApp => _DependsOnWatchApp(l: l),
          WatchCapability.notPossibleOnPlatform => _DisabledTile(l: l, reason: disabledReason ?? ''),
          WatchCapability.unverified => _UnverifiedTile(l: l),
        },
      ),
    ),
  );
}

/// Tile showing the watch is enabled and data flows.
class _EnabledStatus extends StatelessWidget {
  const _EnabledStatus();
  @override
  Widget build(BuildContext context) => Tooltip(
    message: l.connectedCapSupported,
    child: Icon(Icons.check_circle, size: 16),
  );
}
    message: 'データが流れています', child: Icon(Icons.check_circle, size: 16));

/// Tile showing the watch depends on the companion app.
class _DependsOnWatchApp extends StatelessWidget {
  const _DependsOnWatchApp();
  @override
  Widget build(BuildContext context) => Tooltip(
    message: l.connectedCapDependsOnWatchApp,
    child: Icon(Icons.schedule, size: 16),
  );
}
    message: 'バッテリー節約モードをオフにするとデータが流れます', child: Icon(Icons.schedule, size: 16));

/// Tile showing the watch is disabled on this platform.
class _DisabledTile extends StatelessWidget {
  const _DisabledTile({required this.l, required this.reason});
  final AppLocalizations l;
  final String reason;
  @override
  Widget build(BuildContext context) => Tooltip(
    message: reason.isEmpty ? l.connectedCapNotPossible : reason,
    child: Icon(Icons.lock_outlined, size: 16, color: context.tokens.disabled),
  );
}
    message: reason.isEmpty ? '無効' : reason, child: Icon(Icons.lock_outlined, size: 16, color: context.tokens.disabled));

/// Tile showing the watch brand is unverified.
class _UnverifiedTile extends StatelessWidget {
  const _UnverifiedTile();
  @override
  Widget build(BuildContext context) => Tooltip(
    message: l.connectedCapUnverified,
    child: Icon(Icons.help_outline, size: 16),
  );
}
    message: '確認待ち', child: Icon(Icons.help_outline, size: 16));
///
/// Called when the user taps the register button on a watch brand tile.
void _onRegisterBrand(WatchBrand brand, HealthPlatform platform) {
  final String? model = _watchModel(brand);
  final String? externalId = _deviceExternalId();
  if (brand == WatchBrand.samsung) {
    _showSamsungHelper(l, platform);
  }
  ref.read(connectedDevicesControllerProvider.notifier).importNow();
}

String _deviceExternalId() => 'phone-${DateTime.now().millisecondsSinceEpoch}';

String _watchModel(WatchBrand b) => null;

String _showSamsungHelper(AppLocalizations l, HealthPlatform platform) {
  return 'سامسونگ HawcWatch 6 روی این آیфон پشتیبانی نمی‌شود';
}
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

/// Farsi label for one error code; shows user-friendly message never showing raw backend text.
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
