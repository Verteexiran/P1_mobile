/// F06: devices state for the registry screen. Thin UI state over
/// [DevicesRepository]; never throws — failures become [errorCode] and the
/// screen renders the Farsi message.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/features/devices/device_status.dart';
import 'package:test_p1/core/features/devices/devices_repository.dart';
import 'package:test_p1/core/features/sync/sync_providers.dart';
import 'package:test_p1/core/network/sync_dtos.dart';

/// Immutable UI state of the devices registry screen.
class DevicesState {
  const DevicesState({
    this.loading = true,
    this.refreshing = false,
    this.registering = false,
    this.devices = const <DeviceRead>[],
    this.sources = const <HealthSourceRef>[],
    this.statusById = const <int, DeviceStatusInfo>{},
    this.errorCode,
    this.formError,
    this.justRegisteredId,
  });

  final bool loading;
  final bool refreshing;
  final bool registering;
  final List<DeviceRead> devices;
  final List<HealthSourceRef> sources;
  final Map<int, DeviceStatusInfo> statusById;
  final String? errorCode;
  final String? formError;
  final int? justRegisteredId;

  DeviceStatus statusOf(int deviceId) {
    return statusById[deviceId]?.parsed ?? DeviceStatus.unknown;
  }

  DevicesState copyWith({
    bool? loading,
    bool? refreshing,
    bool? registering,
    List<DeviceRead>? devices,
    List<HealthSourceRef>? sources,
    Map<int, DeviceStatusInfo>? statusById,
    String? Function()? errorCode,
    String? Function()? formError,
    int? Function()? justRegisteredId,
  }) {
    return DevicesState(
      loading: loading ?? this.loading,
      refreshing: refreshing ?? this.refreshing,
      registering: registering ?? this.registering,
      devices: devices ?? this.devices,
      sources: sources ?? this.sources,
      statusById: statusById ?? this.statusById,
      errorCode: errorCode != null ? errorCode() : this.errorCode,
      formError: formError != null ? formError() : this.formError,
      justRegisteredId: justRegisteredId != null
          ? justRegisteredId()
          : this.justRegisteredId,
    );
  }
}

/// Loads `GET /devices` + `GET /devices/sources` and registers new devices
/// through `POST /devices`. Identity rides on the bearer token — no user_id.
class DevicesController extends Notifier<DevicesState> {
  @override
  DevicesState build() {
    Future.microtask(refresh);
    return const DevicesState();
  }

  Future<void> refresh() async {
    if (state.refreshing) return;
    state = state.copyWith(
      refreshing: true,
      errorCode: () => null,
      formError: () => null,
    );
    final DevicesRepository repo = ref.read(devicesRepositoryProvider);
    List<DeviceRead> devices = state.devices;
    List<HealthSourceRef> sources = state.sources;
    String? errorCode;
    try {
      devices = await repo.listDevices();
    } on AppFailure catch (failure) {
      errorCode = failure.resolvedCode;
    } catch (_) {
      errorCode = AppErrorCode.unknown;
    }
    try {
      sources = await repo.getSources();
    } on AppFailure catch (failure) {
      errorCode ??= failure.resolvedCode;
    } catch (_) {
      errorCode ??= AppErrorCode.unknown;
    }
    final Map<int, DeviceStatusInfo> statuses = <int, DeviceStatusInfo>{};
    for (final DeviceRead device in devices) {
      try {
        statuses[device.id] = await repo.getDeviceStatusFor(device.id);
      } on AppFailure {
        // Status is advisory; the row stays with an unknown pill.
      } catch (_) {
        // Status is advisory; the row stays with an unknown pill.
      }
    }
    if (!ref.mounted) return;
    state = state.copyWith(
      loading: false,
      refreshing: false,
      devices: devices,
      sources: sources,
      statusById: statuses,
      errorCode: () => errorCode,
    );
  }

  /// Registers one device. Returns true when the list was refreshed.
  /// Empty names are rejected client-side; a 409 surfaces as the Farsi
  /// `devicesRegisterConflict` form note (not the generic envelope text).
  Future<bool> register({
    required String name,
    required String sourceKey,
  }) async {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      state = state.copyWith(formError: () => 'required');
      return false;
    }
    if (state.registering) return false;
    state = state.copyWith(
      registering: true,
      formError: () => null,
      errorCode: () => null,
    );
    final DevicesRepository repo = ref.read(devicesRepositoryProvider);
    try {
      final String? id = await repo.registerDevice(
        name: trimmed,
        sourceKey: sourceKey,
      );
      if (!ref.mounted) return false;
      if (id == null) {
        // 409: external_id already registered — calm Farsi note, list kept.
        state = state.copyWith(registering: false, formError: () => 'conflict');
        return false;
      }
      state = state.copyWith(
        registering: false,
        justRegisteredId: () => int.tryParse(id),
      );
      await refresh();
      return true;
    } on AppFailure catch (failure) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        registering: false,
        errorCode: () => failure.resolvedCode,
      );
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        registering: false,
        errorCode: () => AppErrorCode.unknown,
      );
      return false;
    }
  }
}

final NotifierProvider<DevicesController, DevicesState>
devicesControllerProvider = NotifierProvider<DevicesController, DevicesState>(
  DevicesController.new,
);
