import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_fa.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('fa')];

  /// No description provided for @appTitle.
  ///
  /// In fa, this message translates to:
  /// **'Test-P1'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In fa, this message translates to:
  /// **'خانه'**
  String get navHome;

  /// No description provided for @navInsights.
  ///
  /// In fa, this message translates to:
  /// **'بینش‌ها'**
  String get navInsights;

  /// No description provided for @navAi.
  ///
  /// In fa, this message translates to:
  /// **'هوش مصنوعی'**
  String get navAi;

  /// No description provided for @navReports.
  ///
  /// In fa, this message translates to:
  /// **'گزارش‌ها'**
  String get navReports;

  /// No description provided for @navProfile.
  ///
  /// In fa, this message translates to:
  /// **'پروفایل'**
  String get navProfile;

  /// No description provided for @homeTitle.
  ///
  /// In fa, this message translates to:
  /// **'خانه'**
  String get homeTitle;

  /// No description provided for @homeEmptyTitle.
  ///
  /// In fa, this message translates to:
  /// **'هنوز داده‌ای ثبت نشده'**
  String get homeEmptyTitle;

  /// No description provided for @homeEmptyBody.
  ///
  /// In fa, this message translates to:
  /// **'به‌محض ثبت اولین داده، خلاصه‌ی آن اینجا نمایش داده می‌شود.'**
  String get homeEmptyBody;

  /// No description provided for @insightsTitle.
  ///
  /// In fa, this message translates to:
  /// **'بینش‌ها'**
  String get insightsTitle;

  /// No description provided for @insightsEmptyTitle.
  ///
  /// In fa, this message translates to:
  /// **'بینشی برای نمایش نیست'**
  String get insightsEmptyTitle;

  /// No description provided for @insightsEmptyBody.
  ///
  /// In fa, this message translates to:
  /// **'برای دیدن الگوها و روندها، چند روز داده ثبت کنید.'**
  String get insightsEmptyBody;

  /// No description provided for @aiTitle.
  ///
  /// In fa, this message translates to:
  /// **'هوش مصنوعی'**
  String get aiTitle;

  /// No description provided for @aiEmptyTitle.
  ///
  /// In fa, this message translates to:
  /// **'هنوز پرسشی نپرسیده‌اید'**
  String get aiEmptyTitle;

  /// No description provided for @aiEmptyBody.
  ///
  /// In fa, this message translates to:
  /// **'می‌توانید درباره‌ی داده‌های خودتان بپرسید؛ پاسخ‌ها فقط بر پایه‌ی همین داده‌هاست.'**
  String get aiEmptyBody;

  /// No description provided for @reportsTitle.
  ///
  /// In fa, this message translates to:
  /// **'گزارش‌ها'**
  String get reportsTitle;

  /// No description provided for @reportsEmptyTitle.
  ///
  /// In fa, this message translates to:
  /// **'گزارشی آماده نیست'**
  String get reportsEmptyTitle;

  /// No description provided for @reportsEmptyBody.
  ///
  /// In fa, this message translates to:
  /// **'گزارش‌های دوره‌ای پس از جمع‌آوری داده‌های کافی ساخته می‌شوند.'**
  String get reportsEmptyBody;

  /// No description provided for @profileTitle.
  ///
  /// In fa, this message translates to:
  /// **'پروفایل'**
  String get profileTitle;

  /// No description provided for @profileEmptyTitle.
  ///
  /// In fa, this message translates to:
  /// **'پروفایلی تنظیم نشده'**
  String get profileEmptyTitle;

  /// No description provided for @profileEmptyBody.
  ///
  /// In fa, this message translates to:
  /// **'برای شروع، نام و چند اطلاعات پایه را وارد کنید.'**
  String get profileEmptyBody;

  /// No description provided for @galleryTitle.
  ///
  /// In fa, this message translates to:
  /// **'گالری طراحی'**
  String get galleryTitle;

  /// No description provided for @galleryBack.
  ///
  /// In fa, this message translates to:
  /// **'بازگشت'**
  String get galleryBack;

  /// No description provided for @gallerySectionColors.
  ///
  /// In fa, this message translates to:
  /// **'رنگ‌ها'**
  String get gallerySectionColors;

  /// No description provided for @gallerySectionButtons.
  ///
  /// In fa, this message translates to:
  /// **'دکمه‌ها'**
  String get gallerySectionButtons;

  /// No description provided for @gallerySectionCards.
  ///
  /// In fa, this message translates to:
  /// **'کارت‌ها'**
  String get gallerySectionCards;

  /// No description provided for @gallerySectionInputs.
  ///
  /// In fa, this message translates to:
  /// **'ورودی‌ها'**
  String get gallerySectionInputs;

  /// No description provided for @gallerySectionFeedback.
  ///
  /// In fa, this message translates to:
  /// **'بازخورد و وضعیت'**
  String get gallerySectionFeedback;

  /// No description provided for @gallerySectionEmptyState.
  ///
  /// In fa, this message translates to:
  /// **'حالت خالی'**
  String get gallerySectionEmptyState;

  /// No description provided for @gallerySectionTypography.
  ///
  /// In fa, this message translates to:
  /// **'متن‌ها'**
  String get gallerySectionTypography;

  /// No description provided for @gallerySectionFormatters.
  ///
  /// In fa, this message translates to:
  /// **'قالب‌بندی اعداد و تاریخ'**
  String get gallerySectionFormatters;

  /// No description provided for @buttonPrimary.
  ///
  /// In fa, this message translates to:
  /// **'ادامه'**
  String get buttonPrimary;

  /// No description provided for @buttonSecondary.
  ///
  /// In fa, this message translates to:
  /// **'انصراف'**
  String get buttonSecondary;

  /// No description provided for @buttonText.
  ///
  /// In fa, this message translates to:
  /// **'جزئیات بیشتر'**
  String get buttonText;

  /// No description provided for @fieldLabel.
  ///
  /// In fa, this message translates to:
  /// **'عنوان گزارش'**
  String get fieldLabel;

  /// No description provided for @fieldHint.
  ///
  /// In fa, this message translates to:
  /// **'مثلاً خلاصه‌ی هفته'**
  String get fieldHint;

  /// No description provided for @fieldHelper.
  ///
  /// In fa, this message translates to:
  /// **'می‌توانید بعداً این عنوان را تغییر دهید.'**
  String get fieldHelper;

  /// No description provided for @fieldError.
  ///
  /// In fa, this message translates to:
  /// **'لطفاً عنوانی بنویسید.'**
  String get fieldError;

  /// No description provided for @statusSynced.
  ///
  /// In fa, this message translates to:
  /// **'همگام‌سازی‌شده'**
  String get statusSynced;

  /// No description provided for @statusPending.
  ///
  /// In fa, this message translates to:
  /// **'در انتظار'**
  String get statusPending;

  /// No description provided for @statusFailed.
  ///
  /// In fa, this message translates to:
  /// **'نیازمند بررسی'**
  String get statusFailed;

  /// No description provided for @statusPaused.
  ///
  /// In fa, this message translates to:
  /// **'متوقف'**
  String get statusPaused;

  /// No description provided for @statusAi.
  ///
  /// In fa, this message translates to:
  /// **'هوش مصنوعی'**
  String get statusAi;

  /// No description provided for @progressLabel.
  ///
  /// In fa, this message translates to:
  /// **'میزان تکمیل'**
  String get progressLabel;

  /// No description provided for @errorTitle.
  ///
  /// In fa, this message translates to:
  /// **'مشکلی پیش آمد'**
  String get errorTitle;

  /// No description provided for @errorBody.
  ///
  /// In fa, this message translates to:
  /// **'اطلاعات این بخش بارگذاری نشد. بیایید دوباره تلاش کنیم.'**
  String get errorBody;

  /// No description provided for @errorRetry.
  ///
  /// In fa, this message translates to:
  /// **'تلاش دوباره'**
  String get errorRetry;

  /// No description provided for @emptyGenericTitle.
  ///
  /// In fa, this message translates to:
  /// **'هنوز چیزی اینجا نیست'**
  String get emptyGenericTitle;

  /// No description provided for @emptyGenericBody.
  ///
  /// In fa, this message translates to:
  /// **'وقتی داده‌ای اضافه شود، همین‌جا نمایش داده می‌شود.'**
  String get emptyGenericBody;

  /// No description provided for @routeNotFoundTitle.
  ///
  /// In fa, this message translates to:
  /// **'این صفحه پیدا نشد'**
  String get routeNotFoundTitle;

  /// No description provided for @routeNotFoundBody.
  ///
  /// In fa, this message translates to:
  /// **'شاید نشانی عوض شده باشد. از خانه دوباره شروع کنیم.'**
  String get routeNotFoundBody;

  /// No description provided for @backToHome.
  ///
  /// In fa, this message translates to:
  /// **'بازگشت به خانه'**
  String get backToHome;

  /// No description provided for @gallerySampleDate.
  ///
  /// In fa, this message translates to:
  /// **'۱۴ مهر ۱۴۰۴'**
  String get gallerySampleDate;

  /// No description provided for @gallerySampleNumber.
  ///
  /// In fa, this message translates to:
  /// **'۱٬۲۵۰'**
  String get gallerySampleNumber;

  /// No description provided for @errorNetwork.
  ///
  /// In fa, this message translates to:
  /// **'ارتباط با سرور برقرار نشد.'**
  String get errorNetwork;

  /// No description provided for @errorTimeout.
  ///
  /// In fa, this message translates to:
  /// **'پاسخی به‌موقع نرسید.'**
  String get errorTimeout;

  /// No description provided for @errorUnauthorized.
  ///
  /// In fa, this message translates to:
  /// **'نشست شما منقضی شده است.'**
  String get errorUnauthorized;

  /// No description provided for @errorForbidden.
  ///
  /// In fa, this message translates to:
  /// **'به این بخش دسترسی ندارید.'**
  String get errorForbidden;

  /// No description provided for @errorNotFound.
  ///
  /// In fa, this message translates to:
  /// **'موردی که دنبالش بودید پیدا نشد.'**
  String get errorNotFound;

  /// No description provided for @errorValidation.
  ///
  /// In fa, this message translates to:
  /// **'بعضی اطلاعات کامل نیست.'**
  String get errorValidation;

  /// No description provided for @errorConflict.
  ///
  /// In fa, this message translates to:
  /// **'این اطلاعات با نسخه‌ی دیگری هماهنگ نیست.'**
  String get errorConflict;

  /// No description provided for @errorRateLimited.
  ///
  /// In fa, this message translates to:
  /// **'درخواست‌ها بیش از حد بود؛ کمی بعد دوباره تلاش کنید.'**
  String get errorRateLimited;

  /// No description provided for @errorServer.
  ///
  /// In fa, this message translates to:
  /// **'خطایی در سرور رخ داد.'**
  String get errorServer;

  /// No description provided for @errorUnknown.
  ///
  /// In fa, this message translates to:
  /// **'خطای ناشناخته‌ای رخ داد.'**
  String get errorUnknown;

  /// No description provided for @errorOffline.
  ///
  /// In fa, this message translates to:
  /// **'دستگاه آفلاین است.'**
  String get errorOffline;

  /// No description provided for @serverCheckTitle.
  ///
  /// In fa, this message translates to:
  /// **'بررسی اتصال به سرور'**
  String get serverCheckTitle;

  /// No description provided for @serverCheckBody.
  ///
  /// In fa, this message translates to:
  /// **'وضعیت سرور و آمادگی پایگاه داده را بررسی می‌کند. این صفحه فقط برای توسعه است.'**
  String get serverCheckBody;

  /// No description provided for @serverCheckRun.
  ///
  /// In fa, this message translates to:
  /// **'بررسی اتصال'**
  String get serverCheckRun;

  /// No description provided for @serverCheckHealth.
  ///
  /// In fa, this message translates to:
  /// **'وضعیت سرور'**
  String get serverCheckHealth;

  /// No description provided for @serverCheckReady.
  ///
  /// In fa, this message translates to:
  /// **'آمادگی'**
  String get serverCheckReady;

  /// No description provided for @serverCheckOk.
  ///
  /// In fa, this message translates to:
  /// **'سالم'**
  String get serverCheckOk;

  /// No description provided for @serverCheckFailed.
  ///
  /// In fa, this message translates to:
  /// **'ناموفق'**
  String get serverCheckFailed;

  /// No description provided for @serverCheckNotRun.
  ///
  /// In fa, this message translates to:
  /// **'اجرا نشده'**
  String get serverCheckNotRun;

  /// No description provided for @serverCheckLatency.
  ///
  /// In fa, this message translates to:
  /// **'زمان پاسخ: {ms} میلی‌ثانیه'**
  String serverCheckLatency(String ms);

  /// No description provided for @serverCheckRequestId.
  ///
  /// In fa, this message translates to:
  /// **'شناسه درخواست: {id}'**
  String serverCheckRequestId(String id);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['fa'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'fa':
      return AppLocalizationsFa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
