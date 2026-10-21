/// F06 device registry screen: the account's registered devices (name,
/// source, server status) plus a register form for this device.
///
/// Screen -> [DevicesController] -> [DevicesRepository] -> [ApiClient]
/// (rules layering). Widgets never call Dio or the database directly.
/// Farsi only, RTL, theme-aware tokens; color is never the only signal.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/features/devices/device_status.dart';
import 'package:test_p1/core/features/devices/devices_controller.dart';
import 'package:test_p1/core/features/devices/devices_repository.dart';
import 'package:test_p1/core/network/sync_dtos.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_card.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/app_text_field.dart';
import 'package:test_p1/design_system/components/empty_state.dart';
import 'package:test_p1/design_system/components/friendly_error.dart';
import 'package:test_p1/design_system/components/status_pill.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/l10n/l10n.dart';

/// The device registry screen.
class DevicesScreen extends ConsumerStatefulWidget {
  const DevicesScreen({super.key});

  @override
  ConsumerState<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends ConsumerState<DevicesScreen> {
  final TextEditingController _nameController = TextEditingController();
  String _sourceKey = 'manual';

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final DevicesState st = ref.watch(devicesControllerProvider);
    return AppScaffold(
      title: l.devicesTitle,
      leading: IconButton(
        icon: const Icon(Icons.arrow_forward),
        onPressed: () => Navigator.of(context).pop(),
      ),
      body: _body(l, st),
    );
  }

  Widget _body(AppLocalizations l, DevicesState st) {
    if (st.loading && st.devices.isEmpty && st.errorCode == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (st.errorCode != null && st.devices.isEmpty) {
      return Center(
        child: FriendlyError(
          title: l.errorTitle,
          message: AppFailure.fromCode(st.errorCode!).message(l),
          onRetry: () => ref.read(devicesControllerProvider.notifier).refresh(),
          retryLabel: l.devicesRetry,
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () => ref.read(devicesControllerProvider.notifier).refresh(),
      child: ListView(
        children: <Widget>[
          const SizedBox(height: AppSpacing.md),
          if (st.devices.isEmpty)
            EmptyState(
              icon: Icons.devices_outlined,
              title: l.devicesEmptyTitle,
              message: l.devicesEmptyBody,
            )
          else
            for (final DeviceRead device in st.devices) ...<Widget>[
              _DeviceCard(
                device: device,
                status: st.statusOf(device.id),
                statusLabel: _statusLabel(l, st.statusOf(device.id)),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          if (st.sources.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            _SourcesCard(l: l, sources: st.sources),
          ],
          const SizedBox(height: AppSpacing.lg),
          _RegisterCard(
            l: l,
            sources: st.sources,
            sourceKey: _sourceKey,
            nameController: _nameController,
            registering: st.registering,
            formError: _formErrorText(l, st.formError),
            onSourceChanged: (String? value) {
              if (value != null) setState(() => _sourceKey = value);
            },
            onRegister: () => ref
                .read(devicesControllerProvider.notifier)
                .register(name: _nameController.text, sourceKey: _sourceKey),
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  String _statusLabel(AppLocalizations l, DeviceStatus status) {
    return switch (status) {
      DeviceStatus.neverSynced => l.syncNeverSynced,
      DeviceStatus.synced => l.syncDeviceStatusSynced,
      DeviceStatus.stale => l.syncDeviceStatusStale,
      DeviceStatus.error => l.syncDeviceStatusError,
      DeviceStatus.unknown => l.syncDeviceStatusUnknown,
    };
  }

  String? _formErrorText(AppLocalizations l, String? code) {
    return switch (code) {
      'required' => l.devicesNameRequired,
      'conflict' => l.devicesRegisterConflict,
      _ => null,
    };
  }
}

/// One registered device: name, source key, server status pill (icon + word).
class _DeviceCard extends StatelessWidget {
  const _DeviceCard({
    required this.device,
    required this.status,
    required this.statusLabel,
  });

  final DeviceRead device;
  final DeviceStatus status;
  final String statusLabel;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  device.name.isEmpty ? l.syncDevice : device.name,
                  style: AppTypeScale.h4,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              StatusPill(
                label: statusLabel,
                icon: DeviceStatusLabels.icons[status]!,
                tone: _toneOf(status),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            device.source.isEmpty ? 'manual' : device.source,
            style: AppTypeScale.small.copyWith(
              color: context.tokens.textSubtle,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${l.devicesStatusLabel}: $statusLabel',
            style: AppTypeScale.caption,
          ),
        ],
      ),
    );
  }

  StatusTone _toneOf(DeviceStatus status) {
    return switch (status) {
      DeviceStatus.synced => StatusTone.success,
      DeviceStatus.stale => StatusTone.primary,
      DeviceStatus.error => StatusTone.gentleError,
      DeviceStatus.neverSynced => StatusTone.neutral,
      DeviceStatus.unknown => StatusTone.neutral,
    };
  }
}

/// Known data origins (GET /devices/sources, small fixed list).
class _SourcesCard extends StatelessWidget {
  const _SourcesCard({required this.l, required this.sources});

  final AppLocalizations l;
  final List<HealthSourceRef> sources;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l.devicesSourcesTitle, style: AppTypeScale.h4),
          const SizedBox(height: AppSpacing.sm),
          for (final HealthSourceRef source in sources)
            Padding(
              padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.xs),
              child: Text(
                source.displayName.isEmpty ? source.key : source.displayName,
                style: AppTypeScale.small,
              ),
            ),
        ],
      ),
    );
  }
}

/// Register form for this device (name + source key).
class _RegisterCard extends StatelessWidget {
  const _RegisterCard({
    required this.l,
    required this.sources,
    required this.sourceKey,
    required this.nameController,
    required this.registering,
    required this.formError,
    required this.onSourceChanged,
    required this.onRegister,
  });

  final AppLocalizations l;
  final List<HealthSourceRef> sources;
  final String sourceKey;
  final TextEditingController nameController;
  final bool registering;
  final String? formError;
  final ValueChanged<String?> onSourceChanged;
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    final List<String> keys = <String>[
      for (final HealthSourceRef s in sources)
        if (s.key.isNotEmpty) s.key,
    ];
    if (!keys.contains(sourceKey)) keys.add(sourceKey);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l.devicesRegisterTitle, style: AppTypeScale.h4),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: l.devicesNameLabel,
            hint: l.devicesNameHint,
            controller: nameController,
            errorText: formError,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => onRegister(),
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String>(
            initialValue: sourceKey,
            dropdownColor: context.tokens.surfaceElevated,
            decoration: InputDecoration(
              labelText: l.devicesSourceLabel,
              filled: true,
              fillColor: context.tokens.surfaceSunken,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadii.textField),
              ),
            ),
            items: <DropdownMenuItem<String>>[
              for (final String key in keys)
                DropdownMenuItem<String>(value: key, child: Text(key)),
            ],
            onChanged: onSourceChanged,
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: l.devicesRegisterAction,
            icon: Icons.add,
            isLoading: registering,
            onPressed: registering ? null : onRegister,
          ),
        ],
      ),
    );
  }
}
