import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

enum ProfileImageStatus { initial, loading, loaded, saving }

class ProfileImageState {
  const ProfileImageState({
    this.userId,
    this.path,
    this.status = ProfileImageStatus.initial,
    this.error,
  });

  final int? userId;
  final String? path;
  final ProfileImageStatus status;
  final String? error;

  bool get isLoading =>
      status == ProfileImageStatus.loading ||
      status == ProfileImageStatus.saving;
}

abstract class ProfileImageStore {
  Future<String?> readPath(int userId);
  Future<String> save(int userId, String sourcePath);
  Future<void> remove(int userId);
  Future<void> removeFile(String path);
}

class PersistentProfileImageStore implements ProfileImageStore {
  PersistentProfileImageStore({
    FlutterSecureStorage? storage,
    this.readTimeout = const Duration(seconds: 2),
    this.writeTimeout = const Duration(seconds: 5),
  }) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  final Duration readTimeout;
  final Duration writeTimeout;

  static String _key(int userId) => 'profile_image_path_$userId';

  @override
  Future<String?> readPath(int userId) async {
    final String? path = await _storage
        .read(key: _key(userId))
        .timeout(readTimeout);
    if (path == null || path.isEmpty) return null;
    if (await File(path).exists()) return path;
    await _storage.delete(key: _key(userId)).timeout(writeTimeout);
    return null;
  }

  @override
  Future<String> save(int userId, String sourcePath) async {
    final Directory supportDirectory = await getApplicationSupportDirectory();
    final Directory imageDirectory = Directory(
      p.join(supportDirectory.path, 'profile_images'),
    );
    await imageDirectory.create(recursive: true);
    final String extension = p.extension(sourcePath).isEmpty
        ? '.jpg'
        : p.extension(sourcePath);
    final String destination = p.join(
      imageDirectory.path,
      'profile_$userId${DateTime.now().microsecondsSinceEpoch}$extension',
    );
    await File(sourcePath).copy(destination);
    try {
      await _storage
          .write(key: _key(userId), value: destination)
          .timeout(writeTimeout);
    } catch (_) {
      await File(destination).delete();
      rethrow;
    }
    return destination;
  }

  @override
  Future<void> remove(int userId) async {
    final String? previousPath = await _storage
        .read(key: _key(userId))
        .timeout(readTimeout);
    await _storage.delete(key: _key(userId)).timeout(writeTimeout);
    if (previousPath != null && previousPath.isNotEmpty) {
      await removeFile(previousPath);
    }
  }

  @override
  Future<void> removeFile(String path) async {
    final File file = File(path);
    if (await file.exists()) await file.delete();
  }
}

class ProfileImageController extends Notifier<ProfileImageState> {
  int _loadVersion = 0;
  Future<void>? _loadFuture;

  @override
  ProfileImageState build() => const ProfileImageState();

  Future<void> load(int userId) {
    if (state.userId == userId && state.status == ProfileImageStatus.loaded) {
      return Future<void>.value();
    }
    if (state.userId == userId &&
        state.status == ProfileImageStatus.loading &&
        _loadFuture != null) {
      return _loadFuture!;
    }
    final int version = ++_loadVersion;
    state = ProfileImageState(
      userId: userId,
      status: ProfileImageStatus.loading,
    );
    final Future<void> pending = _readPath(userId, version);
    _loadFuture = pending;
    return pending;
  }

  Future<void> _readPath(int userId, int version) async {
    try {
      final String? path = await ref
          .read(profileImageStoreProvider)
          .readPath(userId);
      if (version != _loadVersion) return;
      state = ProfileImageState(
        userId: userId,
        path: path,
        status: ProfileImageStatus.loaded,
      );
    } catch (_) {
      if (version != _loadVersion) return;
      state = ProfileImageState(
        userId: userId,
        status: ProfileImageStatus.loaded,
        error: 'loadFailed',
      );
    } finally {
      if (version == _loadVersion) _loadFuture = null;
    }
  }

  Future<void> save(int userId, String sourcePath) async {
    ++_loadVersion;
    _loadFuture = null;
    state = ProfileImageState(
      userId: userId,
      path: state.userId == userId ? state.path : null,
      status: ProfileImageStatus.saving,
    );
    try {
      final ProfileImageStore store = ref.read(profileImageStoreProvider);
      final String? previousPath = state.path;
      final String path = await store.save(userId, sourcePath);
      state = ProfileImageState(
        userId: userId,
        path: path,
        status: ProfileImageStatus.loaded,
      );
      if (previousPath != null && previousPath != path) {
        try {
          await store.removeFile(previousPath);
        } catch (_) {
          state = ProfileImageState(
            userId: userId,
            path: path,
            status: ProfileImageStatus.loaded,
            error: 'cleanupFailed',
          );
        }
      }
    } catch (_) {
      state = ProfileImageState(
        userId: userId,
        path: state.userId == userId ? state.path : null,
        status: ProfileImageStatus.loaded,
        error: 'saveFailed',
      );
      rethrow;
    }
  }

  Future<void> remove(int userId) async {
    ++_loadVersion;
    _loadFuture = null;
    state = ProfileImageState(
      userId: userId,
      path: state.userId == userId ? state.path : null,
      status: ProfileImageStatus.saving,
    );
    try {
      await ref.read(profileImageStoreProvider).remove(userId);
      state = ProfileImageState(
        userId: userId,
        status: ProfileImageStatus.loaded,
      );
    } catch (_) {
      state = ProfileImageState(
        userId: userId,
        path: state.userId == userId ? state.path : null,
        status: ProfileImageStatus.loaded,
        error: 'removeFailed',
      );
      rethrow;
    }
  }
}

final Provider<ProfileImageStore> profileImageStoreProvider =
    Provider<ProfileImageStore>((Ref ref) => PersistentProfileImageStore());

final NotifierProvider<ProfileImageController, ProfileImageState>
profileImageControllerProvider =
    NotifierProvider<ProfileImageController, ProfileImageState>(
      ProfileImageController.new,
    );
