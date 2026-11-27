import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'package:test_p1/core/features/connected_devices/connected_devices_providers.dart';
import 'package:test_p1/core/features/connected_devices/connected_devices_state.dart';
import 'package:test_p1/core/network/profile_dtos.dart';
import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_card.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/empty_state.dart';
import 'package:test_p1/design_system/components/friendly_error.dart';
import 'package:test_p1/design_system/components/status_pill.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/auth/session_controller.dart';
import 'package:test_p1/features/profile/change_password_screen.dart';
import 'package:test_p1/features/home/sync_status_card.dart';
import 'package:test_p1/features/profile/connected_devices_screen.dart';
import 'package:test_p1/features/profile/profile_controller.dart';
import 'package:test_p1/features/profile/profile_edit_screen.dart';
import 'package:test_p1/features/profile/profile_avatar.dart';
import 'package:test_p1/features/profile/profile_image_controller.dart';
import 'package:test_p1/features/profile/theme_toggle_button.dart';
import 'package:test_p1/l10n/l10n.dart';

/// The Profile tab: reads `GET /profile`, shows the contract's fields
/// with Persian digits and a Jalali timestamp, and offers the three F04
/// actions - edit, change password, sign out. Signing out always clears
/// the local tokens, even when the server-side revoke fails.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    // Load on first frame: the provider may still hold a previous
    // state, which is fine - a refresh replaces it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(profileControllerProvider.notifier).load();
    });
  }

  Future<void> _openEdit(ProfileDto profile) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ProfileEditScreen(
          profile: profile,
          // The save already refreshed the controller's state; the tab
          // only needs to return from the pushed edit screen.
          onSaved: (_) {
            if (mounted) Navigator.of(context).pop();
          },
        ),
      ),
    );
  }

  void _openChangePassword() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const ChangePasswordScreen()),
    );
  }

  void _openConnectedDevices() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const ConnectedDevicesScreen()),
    );
  }

  Future<void> _manageProfilePhoto(ProfileDto profile) async {
    final ProfileImageController images = ref.read(
      profileImageControllerProvider.notifier,
    );
    await images.load(profile.userId);
    if (!mounted) return;

    final bool hasPhoto =
        ref.read(profileImageControllerProvider).userId == profile.userId &&
        ref.read(profileImageControllerProvider).path != null;
    final _ProfilePhotoAction? action =
        await showModalBottomSheet<_ProfilePhotoAction>(
          context: context,
          backgroundColor: context.tokens.surfaceElevated,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadii.modal),
            ),
          ),
          builder: (BuildContext sheetContext) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: Text(sheetContext.l10n.profileImageChoose),
                  onTap: () =>
                      Navigator.of(sheetContext)
                          .pop(_ProfilePhotoAction.choose),
                ),
                if (hasPhoto)
                  ListTile(
                    leading: const Icon(Icons.delete_outline),
                    title: Text(sheetContext.l10n.profileImageRemove),
                    onTap: () =>
                        Navigator.of(sheetContext)
                            .pop(_ProfilePhotoAction.remove),
                  ),
              ],
            ),
          ),
        );
    if (action == null || !mounted) return;
    if (action == _ProfilePhotoAction.remove) {
      await _removeProfilePhoto(profile, images);
    } else {
      await _pickProfilePhoto(profile, images);
    }
  }

  Future<void> _pickProfilePhoto(
    ProfileDto profile,
    ProfileImageController images,
  ) async {
    XFile? picked;
    try {
      picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
        maxWidth: 1600,
      );
    } catch (_) {
      if (mounted) _showPhotoMessage(context.l10n.profileImagePickError);
      return;
    }
    if (picked == null || !mounted) return;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: dialogContext.tokens.surfaceElevated,
        title: Text(dialogContext.l10n.profileImagePreview),
        content: SizedBox(
          width: 260,
          height: 260,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.card),
            child: Image.file(
              File(picked!.path),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  Center(child: Text(dialogContext.l10n.profileImagePickError)),
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(dialogContext.l10n.buttonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(dialogContext.l10n.authSave),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await images.save(profile.userId, picked.path);
      if (mounted) _showPhotoMessage(context.l10n.profileImageSaved);
    } catch (_) {
      if (mounted) _showPhotoMessage(context.l10n.profileImageSaveError);
    }
  }

  Future<void> _removeProfilePhoto(
    ProfileDto profile,
    ProfileImageController images,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: dialogContext.tokens.surfaceElevated,
        title: Text(dialogContext.l10n.profileImageRemove),
        content: Text(dialogContext.l10n.profileImageRemoveConfirm),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(dialogContext.l10n.buttonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(dialogContext.l10n.profileImageRemove),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await images.remove(profile.userId);
      if (mounted) _showPhotoMessage(context.l10n.profileImageRemoved);
    } catch (_) {
      if (mounted) _showPhotoMessage(context.l10n.profileImageRemoveError);
    }
  }

  void _showPhotoMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmSignOut() async {
    final AppLocalizations l10n = context.l10n;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: dialogContext.tokens.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.modal),
        ),
        title: Text(
          l10n.profileLogoutTitle,
          style: AppTypeScale.h3.copyWith(color: dialogContext.tokens.text),
        ),
        content: Text(
          l10n.profileLogoutBody,
          style: AppTypeScale.body.copyWith(color: dialogContext.tokens.text),
        ),
        actions: <Widget>[
          AppButton(
            label: l10n.buttonSecondary,
            variant: AppButtonVariant.text,
            expand: false,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          AppButton(
            label: l10n.profileLogoutConfirm,
            expand: false,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    // Local-first: `signOut` clears the tokens even when
    // `POST /auth/logout` fails (transport errors are swallowed there).
    await ref.read(sessionControllerProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final ProfileState status = ref.watch(profileControllerProvider);
    final ConnectedDevicesState devices = ref.watch(
      connectedDevicesControllerProvider,
    );
    final ProfileImageState imageState = ref.watch(
      profileImageControllerProvider,
    );
    final ProfileDto? profile = status.profile;

    return AppScaffold(
      title: l10n.profileTitle,
      // RTL: `actions` lands top-left, the spec'd toggle spot.
      actions: const <Widget>[ThemeToggleButton()],
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (profile == null &&
                (status.status == ProfileStatus.initial ||
                    status.status == ProfileStatus.loading))
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (profile == null && status.failure != null)
              FriendlyError(
                title: l10n.errorTitle,
                message: status.failure!.message(l10n),
                onRetry: () =>
                    ref.read(profileControllerProvider.notifier).load(),
                retryLabel: l10n.errorRetry,
              )
            else if (profile == null)
              EmptyState(
                icon: Icons.person_outline,
                title: l10n.profileEmptyTitle,
                message: l10n.profileEmptyBody,
              )
            else ...<Widget>[
              _ProfileHeader(
                profile: profile,
                savingPhoto:
                    imageState.userId == profile.userId &&
                    imageState.status == ProfileImageStatus.saving,
                onPhotoTap: () => _manageProfilePhoto(profile),
              ),
              if (imageState.userId == profile.userId &&
                  imageState.error != null) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _imageErrorMessage(l10n, imageState.error!),
                  textAlign: TextAlign.center,
                  style: AppTypeScale.caption.copyWith(
                    color: context.tokens.error,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _row(l10n, l10n.profileAge, _numberOrNull(profile.age)),
                    _row(
                      l10n,
                      l10n.profileGender,
                      profile.gender == null
                          ? null
                          : _genderLabel(l10n, profile.gender!),
                    ),
                    _row(
                      l10n,
                      l10n.profileHeight,
                      profile.height == null
                          ? null
                          : '${_numText(profile.height!)} '
                                '${profile.heightUnit ?? ''}',
                    ),
                    _row(
                      l10n,
                      l10n.profileWeight,
                      profile.weight == null
                          ? null
                          : '${_numText(profile.weight!)} '
                                '${profile.weightUnit ?? ''}',
                    ),
                    _row(l10n, l10n.profileEmail, profile.email),
                    _row(l10n, l10n.profilePhone, profile.phone),
                    _row(
                      l10n,
                      l10n.profileUpdated,
                      profile.updatedAt.isEmpty
                          ? null
                          : JalaliDates.fromIso(profile.updatedAt),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: l10n.profileEdit,
                icon: Icons.edit_outlined,
                onPressed: () => _openEdit(profile),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: l10n.profileChangePassword,
                icon: Icons.lock_outline,
                variant: AppButtonVariant.secondary,
                onPressed: _openChangePassword,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                onTap: _openConnectedDevices,
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            l10n.connectedDevicesTitle,
                            style: AppTypeScale.bodyMedium.copyWith(
                              color: context.tokens.text,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            _connectedStatusLabel(l10n, devices.phoneStatus),
                            style: AppTypeScale.small.copyWith(
                              color: context.tokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    _connectedStatusPill(l10n, devices.phoneStatus),
                  ],
                ),
              ),
              const SyncStatusCard(),
              const SizedBox(height: AppSpacing.sm),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: l10n.authLogout,
                icon: Icons.logout,
                variant: AppButtonVariant.text,
                onPressed: _confirmSignOut,
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _imageErrorMessage(AppLocalizations l10n, String code) =>
      switch (code) {
        'loadFailed' => l10n.profileImageLoadError,
        'cleanupFailed' => l10n.profileImageCleanupError,
        'removeFailed' => l10n.profileImageRemoveError,
        _ => l10n.profileImageSaveError,
      };

  /// One compact label/value row: label on the start side, value on the end
  /// side, separated by a thin divider.  No empty vertical padding, so the
  /// card is as short as possible (rules 9: theme tokens only, light+dark,
  /// RTL).
  Widget _row(AppLocalizations l10n, String label, String? value) {
    final String text = value == null || value.isEmpty
        ? l10n.profileNotSet
        : value;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: AppTypeScale.small.copyWith(
                color: context.tokens.textSubtle,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const VerticalDivider(width: AppSizes.borderWidth, thickness: 1),
          Expanded(
            child: Text(
              text,
              style: AppTypeScale.bodyMedium.copyWith(
                color: context.tokens.text,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  String? _numberOrNull(int? value) =>
      value == null ? null : PersianNumbers.digits(value);

  /// Latin [value] as the screen's Persian digits, without a whole
  /// double's `.0` (175.0 -> ۱۷۵, 72.5 -> ۷۲.۵).
  String _numText(num value) {
    final String latin = value is int || value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toString();
    return PersianNumbers.toPersian(latin);
  }

  String _genderLabel(AppLocalizations l10n, String value) => switch (value) {
    'female' => l10n.genderFemale,
    'male' => l10n.genderMale,
    _ => value,
  };

  /// Farsi status label for the connected devices card (icon + word, never
  /// color alone).
  String _connectedStatusLabel(AppLocalizations l10n, PhoneStatus status) =>
      switch (status) {
        PhoneStatus.connected => l10n.connectedStatusConnected,
        PhoneStatus.notConnected => l10n.connectedStatusNotConnected,
        PhoneStatus.needsPermission => l10n.connectedStatusNeedsPermission,
        PhoneStatus.unavailable => l10n.connectedStatusUnavailable,
      };

  /// Status pill for the connected devices card: icon + Farsi word.
  Widget _connectedStatusPill(AppLocalizations l10n, PhoneStatus status) {
    final config = switch (status) {
      PhoneStatus.connected => (
        label: l10n.connectedStatusConnected,
        icon: Icons.check_circle_outlined,
        tone: StatusTone.success,
      ),
      PhoneStatus.notConnected => (
        label: l10n.connectedStatusNotConnected,
        icon: Icons.link_off_outlined,
        tone: StatusTone.neutral,
      ),
      PhoneStatus.needsPermission => (
        label: l10n.connectedStatusNeedsPermission,
        icon: Icons.error_outline,
        tone: StatusTone.primary,
      ),
      PhoneStatus.unavailable => (
        label: l10n.connectedStatusUnavailable,
        icon: Icons.block_outlined,
        tone: StatusTone.gentleError,
      ),
    };
    return StatusPill(
      label: config.label,
      icon: config.icon,
      tone: config.tone,
    );
  }
}

enum _ProfilePhotoAction { choose, remove }

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.profile,
    required this.savingPhoto,
    required this.onPhotoTap,
  });

  final ProfileDto profile;
  final bool savingPhoto;
  final VoidCallback onPhotoTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: context.tokens.primary,
        borderRadius: BorderRadius.circular(AppRadii.largeCard),
      ),
      child: Column(
        children: <Widget>[
          Semantics(
            button: true,
            label: context.l10n.profileImageChoose,
            child: InkWell(
              onTap: onPhotoTap,
              customBorder: const CircleBorder(),
              child: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  ProfileAvatar(
                    userId: profile.userId,
                    name: profile.name,
                    size: 100,
                  ),
                  PositionedDirectional(
                    bottom: 0,
                    end: -2,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: context.tokens.accentGold,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: context.tokens.primary,
                          width: 2,
                        ),
                      ),
                      child: savingPhoto
                          ? const Padding(
                              padding: EdgeInsets.all(7),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF172923),
                              ),
                            )
                          : const Icon(
                              Icons.edit_outlined,
                              size: 17,
                              color: Color(0xFF172923),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            profile.name?.trim().isNotEmpty == true
                ? profile.name!.trim()
                : context.l10n.profileNotSet,
            textAlign: TextAlign.center,
            style: AppTypeScale.h3.copyWith(color: Colors.white),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            context.l10n.profileImageLocalOnly,
            textAlign: TextAlign.center,
            style: AppTypeScale.caption.copyWith(
              color: Colors.white.withValues(alpha: 0.84),
            ),
          ),
        ],
      ),
    );
  }
}
