import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/profile/profile_image_controller.dart';

class ProfileAvatar extends ConsumerStatefulWidget {
  const ProfileAvatar({
    super.key,
    required this.userId,
    required this.name,
    required this.size,
  });

  final int userId;
  final String? name;
  final double size;

  @override
  ConsumerState<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends ConsumerState<ProfileAvatar> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        ref.read(profileImageControllerProvider.notifier).load(widget.userId),
      );
    });
  }

  @override
  void didUpdateWidget(ProfileAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(
          ref.read(profileImageControllerProvider.notifier).load(widget.userId),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ProfileImageState state = ref.watch(profileImageControllerProvider);
    final String? imagePath = state.userId == widget.userId ? state.path : null;
    final bool loading =
        state.userId == widget.userId &&
        state.status == ProfileImageStatus.loading;

    return Container(
      width: widget.size,
      height: widget.size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: context.tokens.surface,
        shape: BoxShape.circle,
        border: Border.all(color: context.tokens.outline, width: 1.5),
      ),
      child: ClipOval(
        child: imagePath != null
            ? Image.file(
                File(imagePath),
                key: ValueKey<String>(imagePath),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _fallback(context),
              )
            : loading
            ? Center(
                child: SizedBox(
                  width: widget.size * 0.32,
                  height: widget.size * 0.32,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: context.tokens.primary,
                  ),
                ),
              )
            : _fallback(context),
      ),
    );
  }

  Widget _fallback(BuildContext context) {
    final String trimmed = widget.name?.trim() ?? '';
    final String? initial = trimmed.isEmpty
        ? null
        : String.fromCharCode(trimmed.runes.first);
    return ColoredBox(
      color: context.tokens.primarySoft,
      child: Center(
        child: initial == null
            ? Icon(
                Icons.person_outline,
                size: widget.size * 0.52,
                color: context.tokens.primary,
              )
            : Text(
                initial,
                style: AppTypeScale.h3.copyWith(
                  fontSize: widget.size * 0.42,
                  color: context.tokens.primary,
                ),
              ),
      ),
    );
  }
}
