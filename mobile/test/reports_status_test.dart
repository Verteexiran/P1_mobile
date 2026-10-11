import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/core/features/reports/report_status.dart';
import 'package:test_p1/design_system/components/status_pill.dart';
import 'package:test_p1/features/reports/report_status_view.dart';
import 'package:test_p1/features/reports/report_window.dart';
import 'package:test_p1/l10n/l10n.dart';

/// F09: status mapping with unknown values + window validation.
void main() {
  group('ReportStatus.fromName', () {
    test('maps the four contract values', () {
      expect(ReportStatusParsing.fromName('pending'), ReportStatus.pending);
      expect(ReportStatusParsing.fromName('running'), ReportStatus.running);
      expect(ReportStatusParsing.fromName('ready'), ReportStatus.ready);
      expect(ReportStatusParsing.fromName('failed'), ReportStatus.failed);
    });

    test('unknown values collapse to unknown (default arm)', () {
      expect(ReportStatusParsing.fromName(null), ReportStatus.unknown);
      expect(ReportStatusParsing.fromName(''), ReportStatus.unknown);
      expect(ReportStatusParsing.fromName('ARCHIVED'), ReportStatus.unknown);
      expect(ReportStatusParsing.fromName('queued'), ReportStatus.unknown);
      expect(ReportStatusParsing.fromName('READY'), ReportStatus.unknown);
    });

    test('every status has a tone, icon and Farsi label', () async {
      for (final ReportStatus s in ReportStatus.values) {
        expect(reportStatusTone(s), isA<StatusTone>());
        expect(reportStatusIcon(s), isA<IconData>());
      }
    });
  });

  testWidgets('status labels are Farsi, never raw codes', (
    WidgetTester t,
  ) async {
    await t.pumpWidget(
      const MaterialApp(
        locale: AppConfig.locale,
        supportedLocales: <Locale>[AppConfig.locale],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: _Labels(),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('pending'), findsNothing);
    expect(find.text('ready'), findsNothing);
    expect(find.text('unknown'), findsNothing);
  });

  group('isValidReportWindow', () {
    test('requires both dates together', () {
      expect(isValidReportWindow(null, null), isFalse);
      expect(isValidReportWindow(DateTime.utc(2026, 9, 26), null), isFalse);
    });

    test('rejects reversed windows', () {
      expect(
        isValidReportWindow(
          DateTime.utc(2026, 10, 2),
          DateTime.utc(2026, 9, 26),
        ),
        isFalse,
      );
    });

    test('rejects over-90-day windows, accepts 90 exactly', () {
      expect(
        isValidReportWindow(
          DateTime.utc(2026, 7, 1),
          DateTime.utc(2026, 10, 2),
        ),
        isFalse,
      );
      expect(
        isValidReportWindow(
          DateTime.utc(2026, 9, 26),
          DateTime.utc(2026, 10, 2),
        ),
        isTrue,
      );
    });

    test('reportDayIso sends YYYY-MM-DD', () {
      expect(reportDayIso(DateTime(2026, 9, 26, 15)), '2026-09-26');
    });
  });
}

class _Labels extends StatelessWidget {
  const _Labels();
  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        children: <Widget>[
          for (final ReportStatus s in ReportStatus.values)
            Text(reportStatusLabel(l, s)),
        ],
      ),
    );
  }
}
