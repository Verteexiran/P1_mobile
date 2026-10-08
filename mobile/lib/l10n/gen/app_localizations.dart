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

  /// No description provided for @authWelcomeTitle.
  ///
  /// In fa, this message translates to:
  /// **'خوش آمدید'**
  String get authWelcomeTitle;

  /// No description provided for @authWelcomeBody.
  ///
  /// In fa, this message translates to:
  /// **'برای ادامه وارد شوید یا حساب جدید بسازید.'**
  String get authWelcomeBody;

  /// No description provided for @authSignUpButton.
  ///
  /// In fa, this message translates to:
  /// **'ایجاد حساب'**
  String get authSignUpButton;

  /// No description provided for @authLoginButton.
  ///
  /// In fa, this message translates to:
  /// **'ورود'**
  String get authLoginButton;

  /// No description provided for @authOrContinueWith.
  ///
  /// In fa, this message translates to:
  /// **'یا ادامه با'**
  String get authOrContinueWith;

  /// No description provided for @authGoogle.
  ///
  /// In fa, this message translates to:
  /// **'گوگل'**
  String get authGoogle;

  /// No description provided for @authApple.
  ///
  /// In fa, this message translates to:
  /// **'اپل'**
  String get authApple;

  /// No description provided for @authSignUpTitle.
  ///
  /// In fa, this message translates to:
  /// **'ایجاد حساب'**
  String get authSignUpTitle;

  /// No description provided for @authSignUpSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'ایمیل یا شماره موبایل و یک گذرواژه انتخاب کنید.'**
  String get authSignUpSubtitle;

  /// No description provided for @authLoginTitle.
  ///
  /// In fa, this message translates to:
  /// **'ورود'**
  String get authLoginTitle;

  /// No description provided for @authLoginSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'با ایمیل یا شماره موبایل خود وارد شوید.'**
  String get authLoginSubtitle;

  /// No description provided for @authHaveAccount.
  ///
  /// In fa, this message translates to:
  /// **'قبلاً ثبت‌نام کرده‌اید؟'**
  String get authHaveAccount;

  /// No description provided for @authNoAccount.
  ///
  /// In fa, this message translates to:
  /// **'حساب ندارید؟'**
  String get authNoAccount;

  /// No description provided for @authModeEmail.
  ///
  /// In fa, this message translates to:
  /// **'ایمیل'**
  String get authModeEmail;

  /// No description provided for @authModePhone.
  ///
  /// In fa, this message translates to:
  /// **'شماره موبایل'**
  String get authModePhone;

  /// No description provided for @authEmailField.
  ///
  /// In fa, this message translates to:
  /// **'ایمیل'**
  String get authEmailField;

  /// No description provided for @authPhoneField.
  ///
  /// In fa, this message translates to:
  /// **'شماره موبایل'**
  String get authPhoneField;

  /// No description provided for @authPasswordField.
  ///
  /// In fa, this message translates to:
  /// **'گذرواژه'**
  String get authPasswordField;

  /// No description provided for @authPasswordHelper.
  ///
  /// In fa, this message translates to:
  /// **'۸ تا ۱۲۸ کاراکتر'**
  String get authPasswordHelper;

  /// No description provided for @authShowPassword.
  ///
  /// In fa, this message translates to:
  /// **'نمایش گذرواژه'**
  String get authShowPassword;

  /// No description provided for @authHidePassword.
  ///
  /// In fa, this message translates to:
  /// **'پنهان کردن گذرواژه'**
  String get authHidePassword;

  /// No description provided for @authContinue.
  ///
  /// In fa, this message translates to:
  /// **'ادامه'**
  String get authContinue;

  /// No description provided for @authBack.
  ///
  /// In fa, this message translates to:
  /// **'بازگشت'**
  String get authBack;

  /// No description provided for @authOtpTitle.
  ///
  /// In fa, this message translates to:
  /// **'کد تایید'**
  String get authOtpTitle;

  /// No description provided for @authOtpSentEmail.
  ///
  /// In fa, this message translates to:
  /// **'کد ۶ رقمی به ایمیل {target} ارسال شد.'**
  String authOtpSentEmail(String target);

  /// No description provided for @authOtpSentPhone.
  ///
  /// In fa, this message translates to:
  /// **'کد ۶ رقمی به شماره {target} ارسال شد.'**
  String authOtpSentPhone(String target);

  /// No description provided for @authOtpValidFor.
  ///
  /// In fa, this message translates to:
  /// **'این کد تا ۵ دقیقه معتبر است.'**
  String get authOtpValidFor;

  /// No description provided for @authOtpField.
  ///
  /// In fa, this message translates to:
  /// **'کد ۶ رقمی'**
  String get authOtpField;

  /// No description provided for @authVerifyButton.
  ///
  /// In fa, this message translates to:
  /// **'تایید کد'**
  String get authVerifyButton;

  /// No description provided for @authResend.
  ///
  /// In fa, this message translates to:
  /// **'ارسال دوباره کد'**
  String get authResend;

  /// No description provided for @authResendCooldown.
  ///
  /// In fa, this message translates to:
  /// **'ارسال دوباره ({seconds} ثانیه)'**
  String authResendCooldown(String seconds);

  /// No description provided for @authOtpEditInfo.
  ///
  /// In fa, this message translates to:
  /// **'اطلاعات اشتباه است؟ ویرایش'**
  String get authOtpEditInfo;

  /// No description provided for @authErrorEmpty.
  ///
  /// In fa, this message translates to:
  /// **'این قسمت را پر کنید.'**
  String get authErrorEmpty;

  /// No description provided for @authErrorInvalidEmail.
  ///
  /// In fa, this message translates to:
  /// **'لطفاً ایمیل معتبر وارد کنید؛ مثال: sara@example.com'**
  String get authErrorInvalidEmail;

  /// No description provided for @authErrorEmailTooLong.
  ///
  /// In fa, this message translates to:
  /// **'ایمیل نمی‌تواند بیش از ۳۲۰ کاراکتر باشد.'**
  String get authErrorEmailTooLong;

  /// No description provided for @authErrorInvalidPhone.
  ///
  /// In fa, this message translates to:
  /// **'شماره را با کد کشور وارد کنید؛ مثال: +989121234567'**
  String get authErrorInvalidPhone;

  /// No description provided for @authErrorPhoneTooLong.
  ///
  /// In fa, this message translates to:
  /// **'شماره موبایل خیلی طولانی است.'**
  String get authErrorPhoneTooLong;

  /// No description provided for @authErrorPasswordShort.
  ///
  /// In fa, this message translates to:
  /// **'گذرواژه باید دست‌کم ۸ کاراکتر باشد.'**
  String get authErrorPasswordShort;

  /// No description provided for @authErrorPasswordLong.
  ///
  /// In fa, this message translates to:
  /// **'گذرواژه نمی‌تواند بیش از ۱۲۸ کاراکتر باشد.'**
  String get authErrorPasswordLong;

  /// No description provided for @authErrorInvalidCode.
  ///
  /// In fa, this message translates to:
  /// **'کد باید ۶ رقم باشد.'**
  String get authErrorInvalidCode;

  /// No description provided for @authErrorWrongCode.
  ///
  /// In fa, this message translates to:
  /// **'کد تایید درست نیست یا منقضی شده است؛ لطفاً دوباره بررسی کنید.'**
  String get authErrorWrongCode;

  /// No description provided for @authErrorInvalidCredentials.
  ///
  /// In fa, this message translates to:
  /// **'اطلاعات ورود درست نیست یا حساب هنوز تایید نشده است.'**
  String get authErrorInvalidCredentials;

  /// No description provided for @authErrorRateLimited.
  ///
  /// In fa, this message translates to:
  /// **'{seconds} ثانیه دیگر می‌توانید دوباره تلاش کنید.'**
  String authErrorRateLimited(String seconds);

  /// No description provided for @authErrorRateLimitedNow.
  ///
  /// In fa, this message translates to:
  /// **'تلاش‌ها بیش از حد زیاد بود؛ کمی بعد دوباره تلاش کنید.'**
  String get authErrorRateLimitedNow;

  /// No description provided for @authErrorConflict.
  ///
  /// In fa, this message translates to:
  /// **'این ایمیل یا شماره قبلاً ثبت شده است؛ اگر حساب دارید، وارد شوید.'**
  String get authErrorConflict;

  /// No description provided for @authErrorAlreadyVerified.
  ///
  /// In fa, this message translates to:
  /// **'این حساب قبلاً تایید شده است؛ کافی است وارد شوید.'**
  String get authErrorAlreadyVerified;

  /// No description provided for @authErrorNotFound.
  ///
  /// In fa, this message translates to:
  /// **'برای این ایمیل یا شماره، حساب در انتظاری وجود ندارد.'**
  String get authErrorNotFound;

  /// No description provided for @authErrorSocialConflict.
  ///
  /// In fa, this message translates to:
  /// **'حسابی با این ایمیل وجود دارد؛ برای ادامه با گذرواژه وارد شوید.'**
  String get authErrorSocialConflict;

  /// No description provided for @authErrorSocialNotConfigured.
  ///
  /// In fa, this message translates to:
  /// **'ورود با {provider} هنوز راه‌اندازی نشده است؛ به‌زودی در دسترس می‌شود.'**
  String authErrorSocialNotConfigured(String provider);

  /// No description provided for @authLogout.
  ///
  /// In fa, this message translates to:
  /// **'خروج از حساب'**
  String get authLogout;

  /// No description provided for @profileEditTitle.
  ///
  /// In fa, this message translates to:
  /// **'ویرایش پروفایل'**
  String get profileEditTitle;

  /// No description provided for @profileName.
  ///
  /// In fa, this message translates to:
  /// **'نام'**
  String get profileName;

  /// No description provided for @profileAge.
  ///
  /// In fa, this message translates to:
  /// **'سن'**
  String get profileAge;

  /// No description provided for @profileGender.
  ///
  /// In fa, this message translates to:
  /// **'جنسیت'**
  String get profileGender;

  /// No description provided for @profileHeight.
  ///
  /// In fa, this message translates to:
  /// **'قد'**
  String get profileHeight;

  /// No description provided for @profileWeight.
  ///
  /// In fa, this message translates to:
  /// **'وزن'**
  String get profileWeight;

  /// No description provided for @profileHeightUnit.
  ///
  /// In fa, this message translates to:
  /// **'واحد قد'**
  String get profileHeightUnit;

  /// No description provided for @profileWeightUnit.
  ///
  /// In fa, this message translates to:
  /// **'واحد وزن'**
  String get profileWeightUnit;

  /// No description provided for @profileEmail.
  ///
  /// In fa, this message translates to:
  /// **'ایمیل'**
  String get profileEmail;

  /// No description provided for @profilePhone.
  ///
  /// In fa, this message translates to:
  /// **'شماره موبایل'**
  String get profilePhone;

  /// No description provided for @profileUpdated.
  ///
  /// In fa, this message translates to:
  /// **'آخرین به‌روزرسانی'**
  String get profileUpdated;

  /// No description provided for @profileNotSet.
  ///
  /// In fa, this message translates to:
  /// **'تنظیم نشده'**
  String get profileNotSet;

  /// No description provided for @profileEdit.
  ///
  /// In fa, this message translates to:
  /// **'ویرایش اطلاعات'**
  String get profileEdit;

  /// No description provided for @profileChangePassword.
  ///
  /// In fa, this message translates to:
  /// **'تغییر گذرواژه'**
  String get profileChangePassword;

  /// No description provided for @profileLogoutTitle.
  ///
  /// In fa, this message translates to:
  /// **'از حساب خارج می‌شوید؟'**
  String get profileLogoutTitle;

  /// No description provided for @profileLogoutBody.
  ///
  /// In fa, this message translates to:
  /// **'برای ادامه کار باید دوباره وارد شوید.'**
  String get profileLogoutBody;

  /// No description provided for @profileLogoutConfirm.
  ///
  /// In fa, this message translates to:
  /// **'خروج از حساب'**
  String get profileLogoutConfirm;

  /// No description provided for @profileErrorNameEmpty.
  ///
  /// In fa, this message translates to:
  /// **'نام نمی‌تواند خالی باشد.'**
  String get profileErrorNameEmpty;

  /// No description provided for @profileErrorNameTooLong.
  ///
  /// In fa, this message translates to:
  /// **'نام نمی‌تواند بیش از ۱۲۰ کاراکتر باشد.'**
  String get profileErrorNameTooLong;

  /// No description provided for @profileErrorNotANumber.
  ///
  /// In fa, this message translates to:
  /// **'لطفاً یک عدد وارد کنید.'**
  String get profileErrorNotANumber;

  /// No description provided for @profileErrorAgeRange.
  ///
  /// In fa, this message translates to:
  /// **'سن باید بین ۰ تا ۱۳۰ سال باشد.'**
  String get profileErrorAgeRange;

  /// No description provided for @profileErrorHeightRange.
  ///
  /// In fa, this message translates to:
  /// **'قد برای این واحد معتبر نیست.'**
  String get profileErrorHeightRange;

  /// No description provided for @profileErrorWeightRange.
  ///
  /// In fa, this message translates to:
  /// **'وزن برای این واحد معتبر نیست.'**
  String get profileErrorWeightRange;

  /// No description provided for @profileErrorGender.
  ///
  /// In fa, this message translates to:
  /// **'جنسیت انتخاب‌شده معتبر نیست.'**
  String get profileErrorGender;

  /// No description provided for @editName.
  ///
  /// In fa, this message translates to:
  /// **'نام جدید'**
  String get editName;

  /// No description provided for @editAge.
  ///
  /// In fa, this message translates to:
  /// **'سن جدید'**
  String get editAge;

  /// No description provided for @genderFemale.
  ///
  /// In fa, this message translates to:
  /// **'زن'**
  String get genderFemale;

  /// No description provided for @genderMale.
  ///
  /// In fa, this message translates to:
  /// **'مرد'**
  String get genderMale;

  /// No description provided for @genderOther.
  ///
  /// In fa, this message translates to:
  /// **'سایر'**
  String get genderOther;

  /// No description provided for @genderPreferNotToSay.
  ///
  /// In fa, this message translates to:
  /// **'ترجیح می‌دهم نگویم'**
  String get genderPreferNotToSay;

  /// No description provided for @authSave.
  ///
  /// In fa, this message translates to:
  /// **'ذخیره'**
  String get authSave;

  /// No description provided for @authCancel.
  ///
  /// In fa, this message translates to:
  /// **'انصراف'**
  String get authCancel;

  /// No description provided for @authSkip.
  ///
  /// In fa, this message translates to:
  /// **'رد شدن'**
  String get authSkip;

  /// No description provided for @authDone.
  ///
  /// In fa, this message translates to:
  /// **'پایان'**
  String get authDone;

  /// No description provided for @onboardingTitle.
  ///
  /// In fa, this message translates to:
  /// **'شروع کار'**
  String get onboardingTitle;

  /// No description provided for @onboardingProgressTitle.
  ///
  /// In fa, this message translates to:
  /// **'چند پرسش کوتاه مانده است'**
  String get onboardingProgressTitle;

  /// No description provided for @onboardingProgressSteps.
  ///
  /// In fa, this message translates to:
  /// **'قدمت {current} از {total}'**
  String onboardingProgressSteps(int current, int total);

  /// No description provided for @onboardingName.
  ///
  /// In fa, this message translates to:
  /// **'نام شما چیست؟'**
  String get onboardingName;

  /// No description provided for @onboardingNameField.
  ///
  /// In fa, this message translates to:
  /// **'نام'**
  String get onboardingNameField;

  /// No description provided for @onboardingAge.
  ///
  /// In fa, this message translates to:
  /// **'سن شما چند سال است؟'**
  String get onboardingAge;

  /// No description provided for @onboardingAgeField.
  ///
  /// In fa, this message translates to:
  /// **'سن (سال)'**
  String get onboardingAgeField;

  /// No description provided for @onboardingGender.
  ///
  /// In fa, this message translates to:
  /// **'جنسیت خود را انتخاب کنید'**
  String get onboardingGender;

  /// No description provided for @onboardingHeight.
  ///
  /// In fa, this message translates to:
  /// **'قد شما چقدر است؟'**
  String get onboardingHeight;

  /// No description provided for @onboardingHeightUnit.
  ///
  /// In fa, this message translates to:
  /// **'واحد قد'**
  String get onboardingHeightUnit;

  /// No description provided for @onboardingWeight.
  ///
  /// In fa, this message translates to:
  /// **'وزن شما چقدر است؟'**
  String get onboardingWeight;

  /// No description provided for @onboardingWeightUnit.
  ///
  /// In fa, this message translates to:
  /// **'واحد وزن'**
  String get onboardingWeightUnit;

  /// No description provided for @authChangePasswordTitle.
  ///
  /// In fa, this message translates to:
  /// **'تغییر گذرواژه'**
  String get authChangePasswordTitle;

  /// No description provided for @authCurrentPassword.
  ///
  /// In fa, this message translates to:
  /// **'گذرواژه فعلی'**
  String get authCurrentPassword;

  /// No description provided for @authNewPassword.
  ///
  /// In fa, this message translates to:
  /// **'گذرواژه جدید'**
  String get authNewPassword;

  /// No description provided for @authConfirmPassword.
  ///
  /// In fa, this message translates to:
  /// **'تکرار گذرواژه جدید'**
  String get authConfirmPassword;

  /// No description provided for @authChangePasswordButton.
  ///
  /// In fa, this message translates to:
  /// **'تغییر گذرواژه'**
  String get authChangePasswordButton;

  /// No description provided for @authErrorPasswordMismatch.
  ///
  /// In fa, this message translates to:
  /// **'گذرواژه‌های جدید یکسان نیستند.'**
  String get authErrorPasswordMismatch;

  /// No description provided for @authErrorWrongCurrent.
  ///
  /// In fa, this message translates to:
  /// **'گذرواژه فعلی درست نیست.'**
  String get authErrorWrongCurrent;

  /// No description provided for @recordsTitle.
  ///
  /// In fa, this message translates to:
  /// **'سوابق سلامت'**
  String get recordsTitle;

  /// No description provided for @recordsEmptyTitle.
  ///
  /// In fa, this message translates to:
  /// **'هنوز رکوردی ثبت نشده'**
  String get recordsEmptyTitle;

  /// No description provided for @recordsEmptyBody.
  ///
  /// In fa, this message translates to:
  /// **'اولین رکورد خود را ثبت کنید.'**
  String get recordsEmptyBody;

  /// No description provided for @recordsAddFirst.
  ///
  /// In fa, this message translates to:
  /// **'ثبت اولین رکورد'**
  String get recordsAddFirst;

  /// No description provided for @recordsNew.
  ///
  /// In fa, this message translates to:
  /// **'ثبت رکورد جدید'**
  String get recordsNew;

  /// No description provided for @recordsMetric.
  ///
  /// In fa, this message translates to:
  /// **'شاخص'**
  String get recordsMetric;

  /// No description provided for @recordsValue.
  ///
  /// In fa, this message translates to:
  /// **'مقدار'**
  String get recordsValue;

  /// No description provided for @recordsSystolic.
  ///
  /// In fa, this message translates to:
  /// **'فشار سیستولیک'**
  String get recordsSystolic;

  /// No description provided for @recordsDiastolic.
  ///
  /// In fa, this message translates to:
  /// **'فشار دیاستولیک'**
  String get recordsDiastolic;

  /// No description provided for @recordsUnit.
  ///
  /// In fa, this message translates to:
  /// **'واحد'**
  String get recordsUnit;

  /// No description provided for @recordsNote.
  ///
  /// In fa, this message translates to:
  /// **'یادداشت'**
  String get recordsNote;

  /// No description provided for @recordsNoteHint.
  ///
  /// In fa, this message translates to:
  /// **'توضیح کوتاه'**
  String get recordsNoteHint;

  /// No description provided for @recordsPickDate.
  ///
  /// In fa, this message translates to:
  /// **'تاریخ'**
  String get recordsPickDate;

  /// No description provided for @recordsPickTime.
  ///
  /// In fa, this message translates to:
  /// **'ساعت'**
  String get recordsPickTime;

  /// No description provided for @recordsSave.
  ///
  /// In fa, this message translates to:
  /// **'ذخیره رکورد'**
  String get recordsSave;

  /// No description provided for @recordsFilter.
  ///
  /// In fa, this message translates to:
  /// **'پالایش'**
  String get recordsFilter;

  /// No description provided for @recordsAllMetrics.
  ///
  /// In fa, this message translates to:
  /// **'همه شاخص‌ها'**
  String get recordsAllMetrics;

  /// No description provided for @recordsApply.
  ///
  /// In fa, this message translates to:
  /// **'اعمال'**
  String get recordsApply;

  /// No description provided for @recordsViewAll.
  ///
  /// In fa, this message translates to:
  /// **'مشاهده سوابق'**
  String get recordsViewAll;

  /// No description provided for @recordsAddNew.
  ///
  /// In fa, this message translates to:
  /// **'ثبت رکورد'**
  String get recordsAddNew;

  /// No description provided for @metricHeartRate.
  ///
  /// In fa, this message translates to:
  /// **'ضربان قلب'**
  String get metricHeartRate;

  /// No description provided for @metricBloodPressure.
  ///
  /// In fa, this message translates to:
  /// **'فشار خون'**
  String get metricBloodPressure;

  /// No description provided for @metricGlucose.
  ///
  /// In fa, this message translates to:
  /// **'قند خون'**
  String get metricGlucose;

  /// No description provided for @metricWeight.
  ///
  /// In fa, this message translates to:
  /// **'وزن'**
  String get metricWeight;

  /// No description provided for @metricSpo2.
  ///
  /// In fa, this message translates to:
  /// **'اکسیژن خون'**
  String get metricSpo2;

  /// No description provided for @metricTemperature.
  ///
  /// In fa, this message translates to:
  /// **'دما'**
  String get metricTemperature;

  /// No description provided for @recordsErrorRequired.
  ///
  /// In fa, this message translates to:
  /// **'این قسمت را پر کنید.'**
  String get recordsErrorRequired;

  /// No description provided for @recordsErrorTooLong.
  ///
  /// In fa, this message translates to:
  /// **'متن بیش از حد طولانی است.'**
  String get recordsErrorTooLong;

  /// No description provided for @recordsErrorInvalidNumber.
  ///
  /// In fa, this message translates to:
  /// **'یک عدد معتبر وارد کنید.'**
  String get recordsErrorInvalidNumber;

  /// No description provided for @recordsErrorNeedsValue.
  ///
  /// In fa, this message translates to:
  /// **'دست‌کم یک مقدار وارد کنید.'**
  String get recordsErrorNeedsValue;

  /// No description provided for @recordsErrorSaveFailed.
  ///
  /// In fa, this message translates to:
  /// **'ذخیره ناموفق بود.'**
  String get recordsErrorSaveFailed;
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
