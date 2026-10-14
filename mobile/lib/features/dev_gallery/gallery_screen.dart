import 'package:flutter/material.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/l10n/l10n.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/design_system/gallery/gallery_sections.dart';

/// Debug-only screen that shows every component in every state so the
/// look can be checked on a real phone.
///
/// The route is only registered when `kDebugMode` is true, so this file
/// is unreachable in a release build.
class GalleryScreen extends StatelessWidget {
  const GalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      showAppBar: false,
      padded: false,
      body: Column(
        children: <Widget>[
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageHorizontal,
                AppSpacing.lg,
                AppSpacing.pageHorizontal,
                AppSpacing.lg,
              ),
              child: Row(
                children: <Widget>[
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_forward, size: 24),
                    tooltip: context.l10n.galleryBack,
                    style: IconButton.styleFrom(
                      minimumSize: const Size.square(AppSizes.minTapTarget),
                      foregroundColor: context.tokens.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      context.l10n.galleryTitle,
                      style: AppTypeScale.h3,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: AppSizes.borderWidth),
          const Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.pageHorizontal,
                vertical: AppSpacing.lg,
              ),
              child: GallerySections(),
            ),
          ),
        ],
      ),
    );
  }
}
