import 'package:flutter/material.dart';

import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/components/value_text.dart';
import 'package:test_p1/design_system/tokens.dart';

/// Identity block for the Profile screen: avatar, camera button, name, email
/// and phone. No card and no accent fill (DESIGN.md v2).
///
/// [avatar] is an optional existing avatar widget; it is laid out in a
/// 72 x 72 box. Without it, a circle with the name's initial is drawn.
class ProfileIdentity extends StatelessWidget {
  const ProfileIdentity({
    super.key,
    required this.name,
    required this.onPhotoTap,
    this.avatar,
    this.email,
    this.phone,
    this.photoLabel,
  });

  final String name;
  final String? email;
  final String? phone;
  final Widget? avatar;
  final VoidCallback onPhotoTap;

  /// Already-localized label for the camera button (semantics only).
  final String? photoLabel;

  static const double _avatarSize = 72;
  static const double _badgeVisual = 32;
  static const double _badgeTap = 56;
  static const double _stackSize = 90;
  // Puts the badge centre on the avatar rim at the bottom end corner.
  static const double _badgeOffset = 33.5;

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens tokens = context.tokens;
    final String trimmedName = name.trim();
    final String mail = (email ?? '').trim();
    final String tel = (phone ?? '').trim();
    final String initial =
        trimmedName.isEmpty ? '' : trimmedName.substring(0, 1);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: _stackSize,
          height: _stackSize,
          child: Stack(
            children: <Widget>[
              PositionedDirectional(
                start: 0,
                top: 0,
                width: _avatarSize,
                height: _avatarSize,
                child: avatar ??
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: tokens.outline,
                          width: AppSizes.borderWidth,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          initial,
                          style: AppTypeScale.h3.copyWith(color: tokens.text),
                        ),
                      ),
                    ),
              ),
              PositionedDirectional(
                start: _badgeOffset,
                top: _badgeOffset,
                width: _badgeTap,
                height: _badgeTap,
                child: Semantics(
                  button: true,
                  label: photoLabel,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onPhotoTap,
                    child: Center(
                      child: Container(
                        width: _badgeVisual,
                        height: _badgeVisual,
                        decoration: BoxDecoration(
                          color: tokens.surface,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: tokens.outline,
                            width: AppSizes.borderWidth,
                          ),
                        ),
                        child: Icon(
                          Icons.photo_camera_outlined,
                          size: 18,
                          color: tokens.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _avatarSize),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (trimmedName.isNotEmpty)
                  Text(
                    trimmedName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypeScale.h3.copyWith(color: tokens.text),
                  ),
                if (mail.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  LtrText(
                    mail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypeScale.bodyMedium
                        .copyWith(color: tokens.textMuted),
                  ),
                ],
                if (tel.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  LtrText(
                    PersianNumbers.toPersian(tel),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypeScale.bodyMedium
                        .copyWith(color: tokens.textMuted),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}