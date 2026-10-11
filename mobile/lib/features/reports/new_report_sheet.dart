/// F09: "new report" sheet body (key + title + custom range).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/features/reports/new_report_draft.dart';
import 'package:test_p1/features/reports/new_report_form.dart';

/// Opens the new-report sheet. On success goes to the detail screen.
Future<void> openNewReportSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (BuildContext c) => Padding(
      padding: EdgeInsetsDirectional.only(
        bottom: MediaQuery.of(c).viewInsets.bottom,
      ),
      child: const _Host(),
    ),
  );
}

class _Host extends ConsumerStatefulWidget {
  const _Host();
  @override
  ConsumerState<_Host> createState() => _HostState();
}

class _HostState extends ConsumerState<_Host> {
  late final NewReportDraft _draft = NewReportDraft(ref);

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NewReportForm(draft: _draft);
  }
}
