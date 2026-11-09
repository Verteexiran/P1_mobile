import 'package:flutter/material.dart';

import '../tokens.dart';

/// A segmented selector for choosing between a set of options.
/// Uses warm neutral background with primary accent for the selected segment.
class SegmentedSelector extends StatefulWidget {
  const SegmentedSelector({
    super.key,
    required this.options,
    this.selectedIndex = 0,
    this.onSelected,
    this.direction = Axis.horizontal,
  });

  /// The list of option labels.
  final List<String> options;

  /// The currently selected index.
  final int selectedIndex;

  /// Called when the selection changes.
  final ValueChanged<int>? onSelected;

  /// Layout direction: Axis.horizontal (default) or Axis.vertical.
  final Axis direction;

  @override
  State<SegmentedSelector> createState() => _SegmentedSelectorState();
}

class _SegmentedSelectorState extends State<SegmentedSelector> {
  late int _selectedIndex;

  @override
  initState() {
    super.initState();
    _selectedIndex = widget.selectedIndex;
  }

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens tokens = context.tokens;
    final bool isRtl = Directionality.of(context) == TextDirection.rtl;

    return Wrap(
      direction: widget.direction,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: List.generate(widget.options.length, (index) {
        final isSelected = _selectedIndex == index;
        final Color fillColor = isSelected ? tokens.primary : tokens.surfaceElevated;
        final Color textColor = isSelected ? tokens.background : tokens.text;

        return FilterChip(
          label: Text(
            widget.options[index],
            style: AppTypeScale.bodySmall.copyWith(
              color: textColor,
            ),
          ),
          selected: isSelected,
          onSelected: (_) {
            setState(() {
              _selectedIndex = index;
            });
            widget.onSelected?.call(index);
          },
          selectedColor: tokens.primary,
          disabledColor: tokens.surfaceElevated,
          labelPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          backgroundColor: tokens.surfaceElevated,
          pressElevation: 0,
          visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
        );
      }),
    );
  }
}