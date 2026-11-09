import 'package:flutter/material.dart';
import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_card.dart';
import 'package:test_p1/design_system/components/app_progress_bar.dart';
import 'package:test_p1/design_system/components/app_text_field.dart';
import 'package:test_p1/design_system/components/empty_state.dart';
import 'package:test_p1/design_system/components/friendly_error.dart';
import 'package:test_p1/design_system/components/status_pill.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Every component in every state, stacked for inspection.
class GallerySections extends StatefulWidget {
  const GallerySections({super.key});

  @override
  State<GallerySections> createState() => _GallerySectionsState();
}

class _GallerySectionsState extends State<GallerySections> {
  final TextEditingController _controller = TextEditingController(
    text: 'گزارش هفته',
  );
  String? _fieldError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _section(context, context.l10n.gallerySectionColors, _colors(context)),
        _section(
          context,
          context.l10n.gallerySectionTypography,
          _typography(context),
        ),
        _section(
          context,
          context.l10n.gallerySectionButtons,
          _buttons(context),
        ),
        _section(context, context.l10n.gallerySectionCards, _cards(context)),
        _section(context, context.l10n.gallerySectionInputs, _inputs(context)),
        _section(
          context,
          context.l10n.gallerySectionFeedback,
          _feedback(context),
        ),
        _section(
          context,
          context.l10n.gallerySectionEmptyState,
          _emptyState(context),
        ),
        _section(
          context,
          context.l10n.gallerySectionFormatters,
          _formatters(context),
        ),
        _section(
          context,
          context.l10n.gallerySectionNewComponents,
          _newComponents(context),
        ),
      ],
    );
  }

  Widget _section(BuildContext context, String title, List<Widget> children) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(title, style: AppTypeScale.h3),
          const SizedBox(height: AppSpacing.md),
          for (final Widget child in children) ...<Widget>[
            child,
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ),
    );
  }

  List<Widget> _colors(BuildContext context) {
    final AppThemeTokens tokens = context.tokens;
    return <Widget>[
      AppCard(
        child: Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: <Widget>[
            _Swatch(color: tokens.background, name: 'background'),
            _Swatch(color: tokens.surface, name: 'surface'),
            _Swatch(color: tokens.surfaceElevated, name: 'surfaceElevated'),
            _Swatch(color: tokens.surfaceSunken, name: 'surfaceSunken'),
            _Swatch(color: tokens.outline, name: 'outline'),
            _Swatch(color: tokens.outlineStrong, name: 'outlineStrong'),
            _Swatch(color: tokens.text, name: 'text'),
            _Swatch(color: tokens.textMuted, name: 'textMuted'),
            _Swatch(color: tokens.textSubtle, name: 'textSubtle'),
            _Swatch(color: tokens.disabled, name: 'disabled'),
            _Swatch(color: tokens.primary, name: 'primary'),
            _Swatch(color: tokens.primaryPressed, name: 'primaryPressed'),
            _Swatch(color: tokens.primarySoft, name: 'primarySoft'),
            _Swatch(color: tokens.success, name: 'success'),
            _Swatch(color: tokens.successSoft, name: 'successSoft'),
            _Swatch(color: tokens.error, name: 'error'),
            _Swatch(color: tokens.errorSoft, name: 'errorSoft'),
            _Swatch(color: tokens.berry, name: 'berry'),
            _Swatch(color: tokens.berrySoft, name: 'berrySoft'),
          ],
        ),
      ),
    ];
  }

  List<Widget> _typography(BuildContext context) {
    return <Widget>[
      const AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('H1 40/48', style: AppTypeScale.h1),
            SizedBox(height: AppSpacing.sm),
            Text('H2 32/40', style: AppTypeScale.h2),
            SizedBox(height: AppSpacing.sm),
            Text('H3 24/32', style: AppTypeScale.h3),
            SizedBox(height: AppSpacing.sm),
            Text('body 18/28', style: AppTypeScale.body),
            SizedBox(height: AppSpacing.sm),
            Text('small 16/24', style: AppTypeScale.small),
            SizedBox(height: AppSpacing.sm),
            Text('caption 14/20', style: AppTypeScale.caption),
          ],
        ),
      ),
    ];
  }

  List<Widget> _buttons(BuildContext context) {
    return <Widget>[
      AppButton(label: context.l10n.buttonPrimary, onPressed: () {}),
      AppButton(
        label: context.l10n.buttonPrimary,
        onPressed: () {},
        isLoading: true,
      ),
      AppButton(label: context.l10n.buttonPrimary, onPressed: null),
      AppButton(
        label: context.l10n.buttonSecondary,
        onPressed: () {},
        variant: AppButtonVariant.secondary,
      ),
      AppButton(
        label: context.l10n.buttonSecondary,
        onPressed: null,
        variant: AppButtonVariant.secondary,
      ),
      AppButton(
        label: context.l10n.buttonText,
        onPressed: () {},
        variant: AppButtonVariant.text,
      ),
      AppButton(
        label: context.l10n.buttonText,
        onPressed: () {},
        variant: AppButtonVariant.text,
        icon: Icons.chevron_left,
        expand: false,
      ),
    ];
  }

  List<Widget> _cards(BuildContext context) {
    return <Widget>[
      const AppCard(
        child: Text(
          'AppCard — radius 20, 1 px outline',
          style: AppTypeScale.body,
        ),
      ),
      AppCard(
        color: context.tokens.surfaceElevated,
        borderColor: context.tokens.primary,
        onTap: () {},
        child: const Text(
          'AppCard — tappable, elevated surface, primary border',
          style: AppTypeScale.body,
        ),
      ),
    ];
  }

  List<Widget> _inputs(BuildContext context) {
    return <Widget>[
      AppTextField(
        label: context.l10n.fieldLabel,
        hint: context.l10n.fieldHint,
        helperText: context.l10n.fieldHelper,
        controller: _controller,
        onChanged: (String value) => setState(() {
          _fieldError = value.trim().isEmpty ? context.l10n.fieldError : null;
        }),
        errorText: _fieldError,
      ),
      AppTextField(
        label: context.l10n.fieldLabel,
        hint: context.l10n.fieldHint,
        controller: _controller,
        enabled: false,
      ),
    ];
  }

  List<Widget> _feedback(BuildContext context) {
    return <Widget>[
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(context.l10n.progressLabel, style: AppTypeScale.small),
            const SizedBox(height: AppSpacing.sm),
            const AppProgressBar(value: 0.5, semanticLabel: 'میزان تکمیل'),
            const SizedBox(height: AppSpacing.lg),
            const AppProgressBar(value: 0.0),
            const SizedBox(height: AppSpacing.lg),
            const AppProgressBar(value: 1.0),
            const SizedBox(height: AppSpacing.lg),
            const AppProgressBar(value: 3, total: 7),
            const SizedBox(height: AppSpacing.lg),
            AppProgressBar(
              value: 0.6,
              color: context.tokens.primary,
              trackColor: context.tokens.surfaceSunken,
            ),
          ],
        ),
      ),
      AppCard(
        child: Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: <Widget>[
            StatusPill(
              label: context.l10n.statusSynced,
              icon: Icons.cloud_done_outlined,
              tone: StatusTone.success,
            ),
            StatusPill(
              label: context.l10n.statusPending,
              icon: Icons.schedule,
              tone: StatusTone.primary,
            ),
            StatusPill(
              label: context.l10n.statusFailed,
              icon: Icons.error_outline,
              tone: StatusTone.gentleError,
            ),
            StatusPill(
              label: context.l10n.statusPaused,
              icon: Icons.pause_circle_outline,
              tone: StatusTone.neutral,
            ),
            const StatusPill(
              label: 'هوش مصنوعی',
              icon: Icons.auto_awesome,
              tone: StatusTone.berry,
            ),
          ],
        ),
      ),
      FriendlyError(
        title: context.l10n.errorTitle,
        message: context.l10n.errorBody,
        retryLabel: context.l10n.errorRetry,
        onRetry: () {},
      ),
    ];
  }

  List<Widget> _emptyState(BuildContext context) {
    return <Widget>[
      AppCard(
        padding: EdgeInsets.zero,
        child: SizedBox(
          height: 320,
          child: EmptyState(
            icon: Icons.inbox_outlined,
            title: context.l10n.emptyGenericTitle,
            message: context.l10n.emptyGenericBody,
          ),
        ),
      ),
    ];
  }

  List<Widget> _formatters(BuildContext context) {
    // Fixed reference date: the gallery must look the same every time.
    final DateTime reference = DateTime.utc(2025, 10, 6, 6, 30);
    return <Widget>[
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              '${context.l10n.gallerySampleDate} — ${JalaliDates.long(reference)}',
              style: AppTypeScale.body,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(JalaliDates.dateTime(reference), style: AppTypeScale.small),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${context.l10n.gallerySampleNumber} — '
              '${PersianNumbers.format(1250)}',
              style: AppTypeScale.body,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              PersianNumbers.format(12.345, fractionDigits: 1),
              style: AppTypeScale.small,
            ),
          ],
        ),
      ),
    ];
  }
}

/// A colour chip with its token name. Token names are code, not UI copy,
/// so they stay in Latin: this screen exists to inspect the palette.
class _Swatch extends StatelessWidget {
  const _Swatch({required this.color, required this.name});

  final Color color;
  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: context.tokens.surfaceElevated,
        borderRadius: BorderRadius.circular(AppRadii.chip),
        border: Border.all(color: context.tokens.outline),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppRadii.chip),
              border: Border.all(color: context.tokens.outlineStrong),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypeScale.caption.copyWith(
                color: context.tokens.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
List<Widget> _newComponents(BuildContext context) {
    final AppThemeTokens tokens = context.tokens;
    return <Widget>[
      // SectionHeader
      SectionHeader(
        title: context.l10n.sectionHeaderTitle,
        trailing: AppButton(
          label: context.l10n.buttonSecondary,
          onPressed: () {},
          variant: AppButtonVariant.secondary,
          expand: false,
        ),
      ),
      const SizedBox(height: AppSpacing.md),

      // MetricCard
      MetricCard(
        label: 'Heart Rate',
        value: '72',
        unit: 'bpm',
        status: 'normal',
        icon: Icons.favorite,
      ),
      const SizedBox(height: AppSpacing.md),

      // MetricGrid
      MetricGrid(
        metrics: const MetricCardData[
          MetricCardData(
            label: 'Steps',
            value: '3,421',
            unit: 'steps',
            status: 'active',
            icon: Icons.directions_walk,
          ),
          MetricCardData(
            label: 'Calories',
            value: '2,345',
            unit: 'kcal',
            status: 'burned',
            icon: Icons.fire,
          ),
          MetricCardData(
            label: 'Sleep',
            value: '7h 3m',
            status: 'restful',
            icon: Icons.sleep,
          ),
        ],
        crossAxisCount: 3,
      ),
      const SizedBox(height: AppSpacing.md),

      // TrendChartCard
      TrendChartCard(
        title: 'Heart Rate Trend',
        values: [65, 67, 70, 72, 68, 71, 69, 73, 70, 66],
        onTap: () {},
      ),
      const SizedBox(height: AppSpacing.md),

      // InsightCard
      InsightCard(
        title: 'Sleep Quality',
        insight: 'Deep sleep increased by 23% this week',
        trailingIcon: Icons.arrow_upward,
      ),
      const SizedBox(height: AppSpacing.md),

      // TimelineItem
      TimelineItem(
        time: '2:30 PM',
        label: 'Medication taken',
        subtitle: 'Morning dose',
        isSelected: true,
      ),
      const TimelineItem(
        time: '8:00 AM',
        label: 'Breakfast logged',
        subtitle: 'Oatmeal with berries',
      ),
      const SizedBox(height: AppSpacing.md),

      // ProfileMenuItem
      ProfileMenuItem(
        title: 'Account',
        leading: const Icon(Icons.account_circle),
        subtitle: 'john.doe@example.com',
        onTap: () {},
        tone: StatusTone.primary,
      ),
      const ProfileMenuItem(
        title: 'Settings',
        leading: Icon(Icons.settings),
        onTap: () {},
        tone: StatusTone.neutral,
      ),
      const SizedBox(height: AppSpacing.md),

      // SegmentedSelector
      SegmentedSelector(
        options: ['Heart Rate', 'Steps', 'Calories', 'Sleep'],
        selectedIndex: 0,
        onSelected: (index) {},
      ),
      const SizedBox(height: AppSpacing.md),

      // NotificationButton
      NotificationButton(
        icon: Icons.notifications_outlined,
        label: 'Notifications',
        badgeCount: 3,
        onPressed: () {},
      ),
      const SizedBox(height: AppSpacing.md),

      // AIEntryCard
      AIEntryCard(
        title: 'AI Health Insights',
        subtitle: 'Your heart rate variability shows improvement',
        trailing: Icon(Icons.arrow_forward_ios, size: 16, color: tokens.textSubtle),
      ),
    ];
  }
}
