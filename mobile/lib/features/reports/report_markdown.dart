/// F09: dark-theme, RTL-safe Markdown rendering of a report body.
///
/// Thin wrapper over `flutter_markdown_plus` (the maintained continuation
/// of the discontinued `flutter_markdown`). Uses `MarkdownBody` inside the
/// parent scroll view (`noScroll` equivalent): one RTL scroll, with the
/// limitations card staying above the body. Tables scroll horizontally so
/// wide reports never overflow a narrow phone.
library;

import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import 'package:test_p1/design_system/tokens.dart';

/// Renders [data] (the report's factual Markdown body) in the dark theme.
class ReportMarkdown extends StatelessWidget {
  const ReportMarkdown({super.key, required this.data});

  final String data;

  @override
  Widget build(BuildContext context) {
    final MarkdownStyleSheet base = MarkdownStyleSheet.fromTheme(
      Theme.of(context),
    );
    final MarkdownStyleSheet sheet = base.copyWith(
      p: AppTypeScale.small.copyWith(color: AppColors.text),
      h1: AppTypeScale.h3.copyWith(color: AppColors.text),
      h2: AppTypeScale.bodyMedium.copyWith(color: AppColors.text),
      h3: AppTypeScale.smallMedium.copyWith(color: AppColors.text),
      listBullet: AppTypeScale.small.copyWith(color: AppColors.textMuted),
      blockquote: AppTypeScale.small.copyWith(color: AppColors.textMuted),
      code: AppTypeScale.small.copyWith(
        color: AppColors.text,
        backgroundColor: AppColors.surfaceSunken,
      ),
      tableBody: AppTypeScale.small.copyWith(color: AppColors.text),
      tableHead: AppTypeScale.smallMedium.copyWith(color: AppColors.text),
      tableBorder: TableBorder.all(
        color: AppColors.outline,
        width: AppSizes.borderWidth,
      ),
      tableColumnWidth: const IntrinsicColumnWidth(),
    );
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SelectionArea(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.maybeOf(context)?.size.width ?? 360,
            ),
            child: MarkdownBody(
              data: data,
              selectable: false,
              styleSheet: sheet,
            ),
          ),
        ),
      ),
    );
  }
}
