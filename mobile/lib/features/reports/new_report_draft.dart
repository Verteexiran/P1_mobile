/// F09: mutable state behind the new-report form (testable, no modal).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/features/reports/report_dtos.dart';
import 'package:test_p1/features/reports/report_window.dart';
import 'package:test_p1/features/reports/reports_controller.dart';

/// Mutable holder for the sheet fields. Widgets call [submit]; tests set
/// fields directly and call [submit] without pumping a modal.
class NewReportDraft extends ChangeNotifier {
  NewReportDraft(this.ref);

  final WidgetRef ref;

  String reportKey = ReportKeys.weekly;
  final TextEditingController title = TextEditingController();
  DateTime? start;
  DateTime? end;
  bool badWindow = false;

  void setKey(String k) {
    reportKey = k;
    badWindow = false;
    notifyListeners();
  }

  void setStart(DateTime? d) {
    start = d;
    badWindow = false;
    notifyListeners();
  }

  void setEnd(DateTime? d) {
    end = d;
    badWindow = false;
    notifyListeners();
  }

  /// Validates (custom range only) then posts. Returns the new report id.
  Future<int?> submit() async {
    final bool need = reportKey == ReportKeys.custom;
    if (need && !isValidReportWindow(start, end)) {
      badWindow = true;
      notifyListeners();
      return null;
    }
    final String t = title.text.trim();
    return ref
        .read(reportsListControllerProvider.notifier)
        .request(
          key: reportKey,
          title: t.isEmpty ? null : t,
          start: need ? reportDayIso(start!) : null,
          end: need ? reportDayIso(end!) : null,
        );
  }

  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }
}
