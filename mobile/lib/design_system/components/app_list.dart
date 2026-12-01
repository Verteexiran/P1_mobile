import 'package:flutter/material.dart';

import '../tokens.dart';

class AppSectionLabel extends StatelessWidget {
  const AppSectionLabel({
    super.key,
    required this.label,
    this.trailing,
  });

  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(label, style: AppTypeScale.label.copyWith(color: tokens.textSubtle)),
          if (trailing != null) ...<Widget>[
            const SizedBox(width: AppSpacing.sm),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class AppListGroup extends StatelessWidget {
  const AppListGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens tokens = context.tokens;
    final List<Widget> entries = <Widget>[];
    for (int i = 0; i < children.length; i++) {
      if (i > 0) {
        entries.add(Divider(
          height: 1, thickness: 1, indent: AppSpacing.lg, endIndent: AppSpacing.lg,
          color: tokens.outline,
        ));
      }
      entries.add(children[i]);
    }
    return Material(
      color: tokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
        side: BorderSide(color: tokens.outline, width: AppSizes.borderWidth),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: entries,
      ),
    );
  }
}

class AppListRow extends StatelessWidget {
  const AppListRow({
    super.key,
    required this.onTap,
    this.leading,
    required this.title,
    this.subtitle,
    this.subtitleWidget,
    this.trailing,
    this.showChevron = false,
  }) : assert(subtitle == null || subtitleWidget == null,
      'subtitle and subtitleWidget cannot both be set');

  final VoidCallback? onTap;
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool showChevron;
  final Widget? subtitleWidget;

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens tokens = context.tokens;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          child: Row(
            children: <Widget>[
              if (leading != null) ...<Widget>[leading!, const SizedBox(width: AppSpacing.sm)],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(title, style: AppTypeScale.smallMedium.copyWith(color: tokens.text)),
                    if (subtitleWidget != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.xs),
                      subtitleWidget!,
                    ] else if (subtitle != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.xs),
                      Text(subtitle!, style: AppTypeScale.caption.copyWith(color: tokens.textSubtle)),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...<Widget>[const SizedBox(width: AppSpacing.sm), trailing!],
              if (showChevron) ...<Widget>[
                const SizedBox(width: AppSpacing.sm),
                Icon(Icons.chevron_right, size: 20, color: tokens.textSubtle),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class AppSegment<T> extends StatelessWidget {
  const AppSegment({
    super.key,
    required this.value,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final T value;
  final String label;
  final bool selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens tokens = context.tokens;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: () => onSelected(value),
        child: AnimatedContainer(
          duration: AppMotion.durationOf(context),
          decoration: BoxDecoration(
            color: selected ? tokens.primarySoft : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
          child: Center(
            child: Text(
              label,
              style: AppTypeScale.smallMedium.copyWith(
                color: selected ? tokens.primary : tokens.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AppSegmented<T> extends StatelessWidget {
  const AppSegmented({
    super.key,
    required this.segments,
    required this.selectedValue,
    required this.onChanged,
  });

  final List<AppSegment<T>> segments;
  final T selectedValue;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens tokens = context.tokens;
    return Container(
      height: AppSizes.minTapTarget,
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: tokens.surfaceElevated,
        borderRadius: BorderRadius.circular(AppRadii.card),
      ),
      child: Row(
        children: segments
            .map<Widget>((segment) => Expanded(
                  child: AppSegment<T>(
                    value: segment.value, label: segment.label,
                    selected: segment.value == selectedValue, onSelected: onChanged,
                  ),
                ))
            .toList(),
      ),
    );
  }
}

class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.color, this.size = 8});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.fromSize(
      size: Size.square(size),
      child: DecoratedBox(
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}