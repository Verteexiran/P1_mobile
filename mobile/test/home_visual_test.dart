import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/app/app_shell.dart';
import 'package:test_p1/app/compact_icon_nav_bar.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/core/network/profile_dtos.dart';
import 'package:test_p1/design_system/theme.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/home/dashboard_controller.dart';
import 'package:test_p1/features/home/home_screen.dart';
import 'package:test_p1/features/profile/profile_controller.dart';
import 'package:test_p1/features/profile/profile_image_controller.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/l10n/l10n.dart';

class _VisualDashboard extends DashboardController {
  @override
  DashboardState build() => DashboardState(
    loading: false,
    latestValues: <HealthRecordLocal>[
      _record('weight', 68.5, 'kg', 'weight'),
      _record('heart_rate', 72, 'bpm', 'heart_rate'),
      _record('glucose', 98, 'mg/dL', 'glucose'),
    ],
    todayRecords: <HealthRecordLocal>[
      _record('blood_pressure', 120, 'mmHg', 'today-bp', secondary: 80),
      _record('weight', 68.5, 'kg', 'today-weight'),
    ],
  );
}

HealthRecordLocal _record(
  String metric,
  double value,
  String unit,
  String id, {
  double? secondary,
}) {
  final DateTime now = DateTime.now().toUtc();
  return HealthRecordLocal(
    ownerKey: 'screenshot',
    clientRecordId: id,
    metricType: metric,
    valueNum: value,
    valueNumSecondary: secondary,
    unit: unit,
    measuredAtUtc: now,
    createdAtUtc: now,
    updatedAtUtc: now,
  );
}

class _VisualProfile extends ProfileController {
  @override
  ProfileState build() => const ProfileState(
    status: ProfileStatus.loaded,
    profile: ProfileDto(
      userId: 7,
      email: null,
      phone: null,
      name: 'سارا',
      age: null,
      gender: null,
      height: null,
      heightUnit: null,
      weight: null,
      weightUnit: null,
      locale: 'fa-IR',
      timezone: null,
      createdAt: '',
      updatedAt: '',
    ),
  );
}

class _VisualProfileImage extends ProfileImageController {
  @override
  ProfileImageState build() =>
      const ProfileImageState(userId: 7, status: ProfileImageStatus.loaded);
}

void main() {
  testWidgets('renders the redesigned Home screen', (
    WidgetTester tester,
  ) async {
    final FontLoader fontLoader = FontLoader(AppTypeScale.fontFamily)
      ..addFont(rootBundle.load('assets/fonts/Vazirmatn-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Vazirmatn-Medium.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Vazirmatn-Bold.ttf'));
    await fontLoader.load();
    final String flutterSdkRoot = File(Platform.resolvedExecutable)
        .parent
        .parent
        .parent
        .parent
        .parent
        .parent
        .path;
    final File materialIconsFont = File(
      '$flutterSdkRoot${Platform.pathSeparator}bin'
      '${Platform.pathSeparator}cache${Platform.pathSeparator}artifacts'
      '${Platform.pathSeparator}material_fonts'
      '${Platform.pathSeparator}materialicons-regular.otf',
    );
    final FontLoader materialIconsLoader = FontLoader('MaterialIcons')
      ..addFont(
        Future<ByteData>.value(
          ByteData.sublistView(materialIconsFont.readAsBytesSync()),
        ),
      );
    await materialIconsLoader.load();

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardControllerProvider.overrideWith(_VisualDashboard.new),
          profileControllerProvider.overrideWith(_VisualProfile.new),
          profileImageControllerProvider.overrideWith(_VisualProfileImage.new),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          locale: AppConfig.locale,
          supportedLocales: const <Locale>[AppConfig.locale],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Directionality(
            textDirection: AppConfig.textDirection,
            child: AppShell(
              currentIndex: 0,
              onDestinationSelected: (_) {},
              child: const HomeScreen(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('امروز در یک نگاه'), findsOneWidget);
    expect(find.text('آخرین مقادیر'), findsOneWidget);
    expect(find.text('از هوش مصنوعی بپرس'), findsOneWidget);
    expect(find.byType(CompactIconNavBar), findsOneWidget);
  });
}
