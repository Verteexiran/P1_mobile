import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/features/reports/presentation/report_screen.dart';

/// Reports tab widget showing the on-screen Report.
/// Keeps the same class name and route for unchanged navigation.
class ReportsTab extends ConsumerWidget {
  const ReportsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const ReportScreen();
  }
}