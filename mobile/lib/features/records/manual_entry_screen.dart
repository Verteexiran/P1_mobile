import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:test_p1/core/utils/jalali_date_picker.dart';
import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/app_text_field.dart';
import 'package:test_p1/design_system/theme.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/home/domain/metric_ranges.dart';
import 'package:test_p1/features/records/manual_entry_controller.dart';
import 'package:test_p1/features/records/records_catalog.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/features/records/records_validators.dart';
import 'package:test_p1/l10n/l10n.dart';

/// F05: hand entry of one health record, stored locally only. No network,
/// no unit conversion, no clinical judgement - technical validation only.
class ManualEntryScreen extends ConsumerStatefulWidget {
  const ManualEntryScreen({super.key});

  @override
  ConsumerState<ManualEntryScreen> createState() => _ManualEntryScreenState();
}

class _ManualEntryScreenState extends ConsumerState<ManualEntryScreen> {
  final TextEditingController _value = TextEditingController();
  final TextEditingController _hours = TextEditingController();
  final TextEditingController _minutes = TextEditingController();
  final TextEditingController _secondary = TextEditingController();
  final TextEditingController _unit = TextEditingController();
  final TextEditingController _note = TextEditingController();

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  /// Local wall-clock time of the measurement, sent to storage as UTC.
  DateTime _when = DateTime.now();

  /// Ensures the unit field follows the selected metric's default exactly once.
  String? _unitSyncedFor;

  @override
  void dispose() {
    _value.dispose();
    _hours.dispose();
    _minutes.dispose();
    _secondary.dispose();
    _unit.dispose();
    _note.dispose();
    super.dispose();
  }

  /// Maps a controller error code to a localized sentence.
  String _error(AppLocalizations l, String? code) {
    switch (code) {
      case 'required':
        return l.recordsErrorRequired;
      case 'tooLong':
        return l.recordsErrorTooLong;
      case 'invalidNumber':
        return l.recordsErrorInvalidNumber;
      case 'needsValue':
        return l.recordsErrorNeedsValue;
      case 'saveFailed':
        return l.recordsErrorSaveFailed;
      default:
        return code ?? '';
    }
  }

  String _metricLabel(AppLocalizations l, String key) {
    switch (key) {
      case 'heart_rate':
        return l.metricHeartRate;
      case 'blood_pressure':
        return l.metricBloodPressure;
      case 'glucose':
        return l.metricGlucose;
      case 'weight':
        return l.metricWeight;
      case 'spo2':
        return l.metricSpo2;
      case 'temperature':
        return l.metricTemperature;
      case 'steps':
        return l.metricSteps;
      case 'sleep':
        return l.metricSleep;
      default:
        return key;
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final String metricKey = _manualMetric.key;
    String valueRaw = _value.text;
    if (metricKey == 'sleep') {
      final int h = int.tryParse(PersianNumbers.toLatin(_hours.text.trim())) ?? 0;
      final int m = int.tryParse(PersianNumbers.toLatin(_minutes.text.trim())) ?? 0;
      valueRaw = (h * 60 + m).toString();
    }
    final formError = _validate();
    if (formError != null) {
      setState(() => _formError = formError);
      return;
    }
    if (!mounted) return;
    final bool ok = await ref
        .read(manualEntryControllerProvider.notifier)
        .save(
          valueRaw: valueRaw,
          secondaryRaw: _secondary.text,
          unitRaw: _unit.text,
          noteRaw: _note.text,
          measuredAt: _when,
        );
    if (ok) Navigator.of(context).pop();
  }

  String? _validate() {
    final unitErr = RecordsValidators.unit(_unit.text);
    final noteErr = RecordsValidators.note(_note.text);
    if (unitErr != null || noteErr != null) {
      return unitErr ?? noteErr;
    }
    if (_manualMetric.needsSecondary) {
      if (_secondary.text.isEmpty) {
        return l.recordsErrorNeedsValue;
      }
    } else if (_value.text.isEmpty) {
      return l.recordsErrorRequired;
    }
    return null;
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showJalaliDatePicker(
      context: context,
      initialDate: _when,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) {
      setState(() {
        _when = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _when.hour,
          _when.minute,
        );
      });
    }
  }

  Future<void> _pickTime() async {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_when),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: buildAppTheme(isDarkMode: isDark),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked != null && mounted) {
      setState(() {
        _when = DateTime(
          _when.year,
          _when.month,
          _when.day,
          picked.hour,
          picked.minute,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: context.tokens.background,
      appBar: AppBar(
        title: Text(l.measurementEntry),
        backgroundColor: context.tokens.background,
        foregroundColor: context.tokens.text,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Metric selector
              _MetricDropdown(
                metricKey: st.metricKey,
                onMetricSelected: (String key) {
                  ref.read(manualEntryControllerProvider.notifier).selectMetric(key);
                  setState(() {});
                },
                metrics: ManualMetrics.keys,
                metricLabel: _metricLabel,
              ),
              const SizedBox(height: AppSpacing.xl),

              // Value input card
              _ValueInputCard(
                metricKey: st.metricKey,
                valueController: _value,
                secondaryController: _secondary,
                unitController: _unit,
                onUnitChanged: (String unit) {
                  setState(() {
                    _unitSyncedFor = unit;
                  });
                },
                needsSecondary: metric.needsSecondary,
              ),
              const SizedBox(height: AppSpacing.xl),

              // Date and time
              _WhenRow(
                when: when,
                onDateSelected: onDate,
                onTimeSelected: onTime,
              ),
              const SizedBox(height: AppSpacing.xl),

              // Note field
              _NoteField(controller: _note),
              const SizedBox(height: AppSpacing.xl),

              // Save button
              _SaveButton(
                onSave: onSave,
                isSaving: st.saving,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The form itself: metric picker, values, unit, when, note, save.
class _Body extends ConsumerWidget {
  const _Body();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final ManualEntryState st = ref.watch(manualEntryControllerProvider);
    final ManualMetric metric = ManualMetrics.byKey(st.metricKey);
    final controller = ref.read(manualEntryControllerProvider);

    // Sync unit on metric change
    if (_unitSyncedFor != st.metricKey) {
      _unitSyncedFor = st.metricKey;
      controller.selectMetric(st.metricKey);
    }

    return Scaffold(
      backgroundColor: context.tokens.background,
      appBar: AppBar(
        title: Text(l.measurementEntry),
        backgroundColor: context.tokens.background,
        foregroundColor: context.tokens.text,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Metric selector
              _MetricDropdown(
                metricKey: st.metricKey,
                onMetricSelected: (String key) {
                  ref.read(manualEntryControllerProvider.notifier).selectMetric(key);
                  setState(() {});
                },
                metrics: ManualMetrics.keys,
                metricLabel: _metricLabel,
              ),
              const SizedBox(height: AppSpacing.xl),

              // Value input card
              _ValueInputCard(
                metricKey: st.metricKey,
                valueController: _value,
                secondaryController: _secondary,
                unitController: _unit,
                onUnitChanged: (String unit) {
                  setState(() {
                    _unitSyncedFor = unit;
                  });
                },
                needsSecondary: metric.needsSecondary,
              ),
              const SizedBox(height: AppSpacing.xl),

              // Date and time
              _WhenRow(
                when: _when,
                onDateSelected: _onDateSelected,
                onTimeSelected: _onTimeSelected,
              ),
              const SizedBox(height: AppSpacing.xl),

              // Note field
              _NoteField(controller: _note),
              const SizedBox(height: AppSpacing.xl),

              // Save button
              _SaveButton(
                onSave: _save,
                isSaving: st.saving,
              ),
            ],
          ),
        ),
      ),
    );
  }
                DropdownMenuItem<String>(
                  value: m.key,
                  child: Text(metricLabel(m.key)),
                ),
            ],
            onChanged: (String? key) {
              if (key != null) onMetric(key);
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          if (st.metricKey == 'sleep') ...<Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: AppTextField(
                    label: 'ساعت',
                    controller: hoursCtrl,
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: AppTextField(
                    label: 'دقیقه',
                    controller: minutesCtrl,
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'شروع: ${JalaliDates.dateTime(when.subtract(Duration(minutes: (int.tryParse(PersianNumbers.toLatin(hoursCtrl.text.trim())) ?? 0) * 60 + (int.tryParse(PersianNumbers.toLatin(minutesCtrl.text.trim())) ?? 0))).toUtc())}',
              style: AppTypeScale.small,
            ),
            if (st.valueError != null) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Text(
                error(st.valueError),
                style: AppTypeScale.small.copyWith(color: context.tokens.error),
              ),
            ],
          ] else
            AppTextField(
              label: metric.needsSecondary ? l.recordsSystolic : l.recordsValue,
              controller: valueCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              errorText: st.valueError == null ? null : error(st.valueError),
            ),
          if (metric.needsSecondary) ...<Widget>[
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              label: l.recordsDiastolic,
              controller: secondaryCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              errorText: st.secondaryError == null
                  ? null
                  : error(st.secondaryError),
            ),
          ],
          _ImplausibleHint(
            metricKey: st.metricKey,
            valueCtrl: valueCtrl,
            secondaryCtrl: secondaryCtrl,
            unitCtrl: unitCtrl,
            text: l.recordsImplausibleHint,
          ),
          const SizedBox(height: AppSpacing.lg),
          InputDecorator(
            decoration: InputDecoration(labelText: l.recordsUnit),
            child: Text(metric.defaultUnit),
          ),
          const SizedBox(height: AppSpacing.lg),
          _WhenRow(
            when: when,
            onDate: onDate,
            onTime: onTime,
            pickDate: l.recordsPickDate,
            pickTime: l.recordsPickTime,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: l.recordsNote,
            hint: l.recordsNoteHint,
            controller: noteCtrl,
            maxLines: 2,
          ),
          if (st.formError != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Text(
              error(st.formError),
              style: AppTypeScale.small.copyWith(color: context.tokens.error),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          if (st.saving)
            const Center(child: CircularProgressIndicator())
          else
            SizedBox(
              height: AppSizes.buttonMinHeight,
              child: ElevatedButton(
                onPressed: st.saving ? null : onSave,
                child: Text(l.recordsSave),
              ),
            ),
        ],
      ),
    );
  }
}

/// Measured-at row: Jalali date + local time pickers.
class _WhenRow extends StatelessWidget {
  const _WhenRow({
    required this.when,
    required this.onDate,
    required this.onTime,
    required this.pickDate,
    required this.pickTime,
  });

  final DateTime when;
  final VoidCallback onDate;
  final VoidCallback onTime;
  final String pickDate;
  final String pickTime;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: context.tokens.surfaceSunken,
        borderRadius: BorderRadius.circular(AppRadii.textField),
        border: Border.all(
          color: context.tokens.outline,
          width: AppSizes.borderWidth,
        ),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.event_outlined, color: context.tokens.textSubtle),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              JalaliDates.dateTime(when.toUtc()),
              style: AppTypeScale.small.copyWith(color: context.tokens.text),
            ),
          ),
          TextButton(onPressed: onDate, child: Text(pickDate)),
          TextButton(onPressed: onTime, child: Text(pickTime)),
        ],
      ),
    );
  }
}

/// Non-blocking calm warning shown when typed values fall outside the
/// plausible envelope (rule 7: never blocks saving, never diagnoses).
/// Rebuilds on any edit of the value, secondary or unit field.
class _ImplausibleHint extends StatelessWidget {
  const _ImplausibleHint({
    required this.metricKey,
    required this.valueCtrl,
    required this.secondaryCtrl,
    required this.unitCtrl,
    required this.text,
  });

  final String metricKey;
  final TextEditingController valueCtrl;
  final TextEditingController secondaryCtrl;
  final TextEditingController unitCtrl;
  final String text;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        valueCtrl,
        secondaryCtrl,
        unitCtrl,
      ]),
      builder: (BuildContext context, Widget? _) {
        final double? v = RecordsValidators.number(
          valueCtrl.text,
          required: false,
        ).value;
        final double? s = RecordsValidators.number(
          secondaryCtrl.text,
          required: false,
        ).value;
        final String unit = unitCtrl.text.trim();
        final bool show =
            v != null &&
            MetricRanges.isImplausible(
              metricKey,
              v,
              s,
              unit.isEmpty ? null : unit,
            );
        if (!show) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                Icons.info_outline,
                size: 18,
                color: context.tokens.textMuted,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  text,
                  style: AppTypeScale.caption.copyWith(
                    color: context.tokens.textMuted,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
