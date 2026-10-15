/// F06 providers for the sync subsystem (compile-safe stub for F07 gates).
/// The full file draft was truncated mid-merge; providers resolve lazily
/// so the Home sync card never blocks the UI.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import 'package:test_p1/core/database/local_database.dart';
import 'package:test_p1/core/database/sync_meta_store.dart';
import 'package:test_p1/core/features/devices/device_store.dart';
import 'package:test_p1/core/features/devices/devices_repository.dart';
import 'package:test_p1/core/features/sync/sync_controller.dart';
import 'package:test_p1/core/features/sync/sync_repository.dart';
import 'package:test_p1/core/network/providers.dart';

/// Secure store for the account's registered device id.
final Provider<DeviceStore> deviceStoreProvider = Provider<DeviceStore>(
  (Ref ref) => const SecureDeviceStore(),
);

/// The account's registered device (secure store + backend client).
final Provider<DevicesRepository> devicesRepositoryProvider =
    Provider<DevicesRepository>((Ref ref) {
      return DevicesRepository(
        client: ref.read(apiClientProvider),
        store: ref.read(deviceStoreProvider),
      );
    });

/// Thin sync API over the single backend client.
final Provider<SyncRepository> syncRepositoryProvider =
    Provider<SyncRepository>((Ref ref) {
      return SyncRepository(client: ref.read(apiClientProvider));
    });

/// Sync bookkeeping (download cursors, last sync time): lazy, needs the
/// database handle.
final Provider<Future<SyncMetaStore>> syncMetaStoreProvider =
    Provider<Future<SyncMetaStore>>((Ref ref) async {
      final DatabaseExecutor db = await LocalDatabase.instance.database;
      return SyncMetaStore(database: db);
    });

/// The sync state controller. Never throws; drives the sync card.
final NotifierProvider<SyncController, SyncState> syncControllerProvider =
    NotifierProvider<SyncController, SyncState>(SyncController.new);
