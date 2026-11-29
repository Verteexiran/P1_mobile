import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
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
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fa'),
  ];

  /// No description provided for @aiConversationReset.
  ///
  /// In fa, this message translates to:
  /// **'گفت‌وگو تازه شد؛ لطفاً پیام خود را دوباره بفرستید.'**
  String get aiConversationReset;

  /// No description provided for @aiDisclaimer.
  ///
  /// In fa, this message translates to:
  /// **'این دستیار فقط اطلاعات عمومی می‌دهد و پزشک نیست.'**
  String get aiDisclaimer;

  /// No description provided for @aiEmptyBody.
  ///
  /// In fa, this message translates to:
  /// **'می‌توانید درباره‌ی داده‌های خودتان بپرسید؛ پاسخ‌ها فقط بر پایه‌ی همین داده‌هاست.'**
  String get aiEmptyBody;

  /// No description provided for @aiEmptyTitle.
  ///
  /// In fa, this message translates to:
  /// **'هنوز پرسشی نپرسیده‌اید'**
  String get aiEmptyTitle;

  /// No description provided for @aiInputHint.
  ///
  /// In fa, this message translates to:
  /// **'پیام خود را بنویسید…'**
  String get aiInputHint;

  /// No description provided for @aiLoading.
  ///
  /// In fa, this message translates to:
  /// **'در حال آماده‌سازی گفت‌وگو…'**
  String get aiLoading;

  /// No description provided for @aiQuotaBody.
  ///
  /// In fa, this message translates to:
  /// **'سهم گفت‌وگوی امروز شما تمام شده است؛ لطفاً فردا دوباره تلاش کنید.'**
  String get aiQuotaBody;

  /// No description provided for @aiQuotaTitle.
  ///
  /// In fa, this message translates to:
  /// **'سهم امروز تمام شد'**
  String get aiQuotaTitle;

  /// No description provided for @aiSend.
  ///
  /// In fa, this message translates to:
  /// **'ارسال'**
  String get aiSend;

  /// No description provided for @aiStatusFailedTitle.
  ///
  /// In fa, this message translates to:
  /// **'گفت‌وگو آماده نشد'**
  String get aiStatusFailedTitle;

  /// No description provided for @aiTitle.
  ///
  /// In fa, this message translates to:
  /// **'هوش مصنوعی'**
  String get aiTitle;

  /// No description provided for @aiTooLong.
  ///
  /// In fa, this message translates to:
  /// **'پیام شما از حد مجاز طولانی‌تر است.'**
  String get aiTooLong;

  /// No description provided for @aiTyping.
  ///
  /// In fa, this message translates to:
  /// **'دستیار در حال نوشتن است…'**
  String get aiTyping;

  /// No description provided for @aiUnavailableBody.
  ///
  /// In fa, this message translates to:
  /// **'هر وقت آماده شد، همین‌جا گفت‌وگو را شروع می‌کنیم.'**
  String get aiUnavailableBody;

  /// No description provided for @aiUnavailableTitle.
  ///
  /// In fa, this message translates to:
  /// **'دستیار فعلاً در دسترس نیست'**
  String get aiUnavailableTitle;

  /// No description provided for @appName.
  ///
  /// In fa, this message translates to:
  /// **'تمپو'**
  String get appName;

  /// No description provided for @authApple.
  ///
  /// In fa, this message translates to:
  /// **'اپل'**
  String get authApple;

  /// No description provided for @authBack.
  ///
  /// In fa, this message translates to:
  /// **'بازگشت'**
  String get authBack;

  /// No description provided for @authCancel.
  ///
  /// In fa, this message translates to:
  /// **'انصراف'**
  String get authCancel;

  /// No description provided for @authChangePasswordButton.
  ///
  /// In fa, this message translates to:
  /// **'تغییر گذرواژه'**
  String get authChangePasswordButton;

  /// No description provided for @authChangePasswordTitle.
  ///
  /// In fa, this message translates to:
  /// **'تغییر گذرواژه'**
  String get authChangePasswordTitle;

  /// No description provided for @authConfirmPassword.
  ///
  /// In fa, this message translates to:
  /// **'تکرار گذرواژه جدید'**
  String get authConfirmPassword;

  /// No description provided for @authContinue.
  ///
  /// In fa, this message translates to:
  /// **'ادامه'**
  String get authContinue;

  /// No description provided for @authCurrentPassword.
  ///
  /// In fa, this message translates to:
  /// **'گذرواژه فعلی'**
  String get authCurrentPassword;

  /// No description provided for @authDone.
  ///
  /// In fa, this message translates to:
  /// **'پایان'**
  String get authDone;

  /// No description provided for @authEmailField.
  ///
  /// In fa, this message translates to:
  /// **'ایمیل'**
  String get authEmailField;

  /// No description provided for @authErrorAlreadyVerified.
  ///
  /// In fa, this message translates to:
  /// **'این حساب قبلاً تایید شده است؛ کافی است وارد شوید.'**
  String get authErrorAlreadyVerified;

  /// No description provided for @authErrorConflict.
  ///
  /// In fa, this message translates to:
  /// **'این ایمیل یا شماره قبلاً ثبت شده است؛ اگر حساب دارید، وارد شوید.'**
  String get authErrorConflict;

  /// No description provided for @authErrorEmailTooLong.
  ///
  /// In fa, this message translates to:
  /// **'ایمیل نمی‌تواند بیش از ۳۲۰ کاراکتر باشد.'**
  String get authErrorEmailTooLong;

  /// No description provided for @authErrorEmpty.
  ///
  /// In fa, this message translates to:
  /// **'این قسمت را پر کنید.'**
  String get authErrorEmpty;

  /// No description provided for @authErrorInvalidCode.
  ///
  /// In fa, this message translates to:
  /// **'کد باید ۶ رقم باشد.'**
  String get authErrorInvalidCode;

  /// No description provided for @authErrorInvalidCredentials.
  ///
  /// In fa, this message translates to:
  /// **'اطلاعات ورود درست نیست یا حساب هنوز تایید نشده است.'**
  String get authErrorInvalidCredentials;

  /// No description provided for @authErrorInvalidEmail.
  ///
  /// In fa, this message translates to:
  /// **'لطفاً ایمیل معتبر وارد کنید؛ مثال: sara@example.com'**
  String get authErrorInvalidEmail;

  /// No description provided for @authErrorInvalidPhone.
  ///
  /// In fa, this message translates to:
  /// **'شماره را با کد کشور وارد کنید؛ مثال: +989121234567'**
  String get authErrorInvalidPhone;

  /// No description provided for @authErrorNotFound.
  ///
  /// In fa, this message translates to:
  /// **'برای این ایمیل یا شماره، حساب در انتظاری وجود ندارد.'**
  String get authErrorNotFound;

  /// No description provided for @authErrorPasswordLong.
  ///
  /// In fa, this message translates to:
  /// **'گذرواژه نمی‌تواند بیش از ۱۲۸ کاراکتر باشد.'**
  String get authErrorPasswordLong;

  /// No description provided for @authErrorPasswordMismatch.
  ///
  /// In fa, this message translates to:
  /// **'گذرواژه‌های جدید یکسان نیستند.'**
  String get authErrorPasswordMismatch;

  /// No description provided for @authErrorPasswordShort.
  ///
  /// In fa, this message translates to:
  /// **'گذرواژه باید دست‌کم ۸ کاراکتر باشد.'**
  String get authErrorPasswordShort;

  /// No description provided for @authErrorPhoneTooLong.
  ///
  /// In fa, this message translates to:
  /// **'شماره موبایل خیلی طولانی است.'**
  String get authErrorPhoneTooLong;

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

  /// No description provided for @authErrorWrongCode.
  ///
  /// In fa, this message translates to:
  /// **'کد تایید درست نیست یا منقضی شده است؛ لطفاً دوباره بررسی کنید.'**
  String get authErrorWrongCode;

  /// No description provided for @authErrorWrongCurrent.
  ///
  /// In fa, this message translates to:
  /// **'گذرواژه فعلی درست نیست.'**
  String get authErrorWrongCurrent;

  /// No description provided for @authGoogle.
  ///
  /// In fa, this message translates to:
  /// **'گوگل'**
  String get authGoogle;

  /// No description provided for @authHaveAccount.
  ///
  /// In fa, this message translates to:
  /// **'قبلاً ثبت‌نام کرده‌اید؟'**
  String get authHaveAccount;

  /// No description provided for @authHidePassword.
  ///
  /// In fa, this message translates to:
  /// **'پنهان کردن گذرواژه'**
  String get authHidePassword;

  /// No description provided for @authLoginButton.
  ///
  /// In fa, this message translates to:
  /// **'ورود'**
  String get authLoginButton;

  /// No description provided for @authLoginSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'با ایمیل یا شماره موبایل خود وارد شوید.'**
  String get authLoginSubtitle;

  /// No description provided for @authLoginTitle.
  ///
  /// In fa, this message translates to:
  /// **'ورود'**
  String get authLoginTitle;

  /// No description provided for @authLogout.
  ///
  /// In fa, this message translates to:
  /// **'خروج از حساب'**
  String get authLogout;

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

  /// No description provided for @authNewPassword.
  ///
  /// In fa, this message translates to:
  /// **'گذرواژه جدید'**
  String get authNewPassword;

  /// No description provided for @authNoAccount.
  ///
  /// In fa, this message translates to:
  /// **'حساب ندارید؟'**
  String get authNoAccount;

  /// No description provided for @authOrContinueWith.
  ///
  /// In fa, this message translates to:
  /// **'یا ادامه با'**
  String get authOrContinueWith;

  /// No description provided for @authOtpEditInfo.
  ///
  /// In fa, this message translates to:
  /// **'اطلاعات اشتباه است؟ ویرایش'**
  String get authOtpEditInfo;

  /// No description provided for @authOtpField.
  ///
  /// In fa, this message translates to:
  /// **'کد ۶ رقمی'**
  String get authOtpField;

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

  /// No description provided for @authOtpTitle.
  ///
  /// In fa, this message translates to:
  /// **'کد تایید'**
  String get authOtpTitle;

  /// No description provided for @authOtpValidFor.
  ///
  /// In fa, this message translates to:
  /// **'این کد تا ۵ دقیقه معتبر است.'**
  String get authOtpValidFor;

  /// No description provided for @authPasswordField.
  ///
  /// In fa, this message translates to:
  /// **'گذرواژه'**
  String get authPasswordField;

  /// No description provided for @authPhoneField.
  ///
  /// In fa, this message translates to:
  /// **'شماره موبایل'**
  String get authPhoneField;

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

  /// No description provided for @authSave.
  ///
  /// In fa, this message translates to:
  /// **'ذخیره'**
  String get authSave;

  /// No description provided for @authShowPassword.
  ///
  /// In fa, this message translates to:
  /// **'نمایش گذرواژه'**
  String get authShowPassword;

  /// No description provided for @authSignUpButton.
  ///
  /// In fa, this message translates to:
  /// **'ایجاد حساب'**
  String get authSignUpButton;

  /// No description provided for @authSignUpSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'ایمیل یا شماره موبایل و یک گذرواژه انتخاب کنید.'**
  String get authSignUpSubtitle;

  /// No description provided for @authSignUpTitle.
  ///
  /// In fa, this message translates to:
  /// **'ایجاد حساب'**
  String get authSignUpTitle;

  /// No description provided for @authSkip.
  ///
  /// In fa, this message translates to:
  /// **'رد شدن'**
  String get authSkip;

  /// No description provided for @authVerifyButton.
  ///
  /// In fa, this message translates to:
  /// **'تایید کد'**
  String get authVerifyButton;

  /// No description provided for @authWelcomeBody.
  ///
  /// In fa, this message translates to:
  /// **'برای ادامه وارد شوید یا حساب جدید بسازید.'**
  String get authWelcomeBody;

  /// No description provided for @authWelcomeTitle.
  ///
  /// In fa, this message translates to:
  /// **'خوش آمدید'**
  String get authWelcomeTitle;

  /// No description provided for @backToHome.
  ///
  /// In fa, this message translates to:
  /// **'بازگشت به خانه'**
  String get backToHome;

  /// No description provided for @buttonCancel.
  ///
  /// In fa, this message translates to:
  /// **'انصراف'**
  String get buttonCancel;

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

  /// No description provided for @connectedAlreadyConnected.
  ///
  /// In fa, this message translates to:
  /// **'متصل است'**
  String get connectedAlreadyConnected;

  /// No description provided for @connectedBrandApple.
  ///
  /// In fa, this message translates to:
  /// **'اپل'**
  String get connectedBrandApple;

  /// No description provided for @connectedBrandSamsung.
  ///
  /// In fa, this message translates to:
  /// **'سامسونگ'**
  String get connectedBrandSamsung;

  /// No description provided for @connectedBrandUnknown.
  ///
  /// In fa, this message translates to:
  /// **'نامشخص'**
  String get connectedBrandUnknown;

  /// No description provided for @connectedBrandXiaomi.
  ///
  /// In fa, this message translates to:
  /// **'شیائومی'**
  String get connectedBrandXiaomi;

  /// No description provided for @connectedCapDependsOnWatchApp.
  ///
  /// In fa, this message translates to:
  /// **'بسته به برنامه ساعت'**
  String get connectedCapDependsOnWatchApp;

  /// No description provided for @connectedCapNotPossible.
  ///
  /// In fa, this message translates to:
  /// **'در این سیستم‌عامل ممکن نیست'**
  String get connectedCapNotPossible;

  /// No description provided for @connectedCapSupported.
  ///
  /// In fa, this message translates to:
  /// **'پشتیبانی می‌شود'**
  String get connectedCapSupported;

  /// No description provided for @connectedCapUnverified.
  ///
  /// In fa, this message translates to:
  /// **'تأیید نشده است'**
  String get connectedCapUnverified;

  /// No description provided for @connectedConnect.
  ///
  /// In fa, this message translates to:
  /// **'اتصال'**
  String get connectedConnect;

  /// No description provided for @connectedConnectSemantic.
  ///
  /// In fa, this message translates to:
  /// **'اتصال به سلامت گوشی'**
  String get connectedConnectSemantic;

  /// No description provided for @connectedDevicesTitle.
  ///
  /// In fa, this message translates to:
  /// **'دستگاه‌های متصل'**
  String get connectedDevicesTitle;

  /// No description provided for @connectedDisconnectAction.
  ///
  /// In fa, this message translates to:
  /// **'قطع ارتباط'**
  String get connectedDisconnectAction;

  /// No description provided for @connectedDisconnectBody.
  ///
  /// In fa, this message translates to:
  /// **'با قطع ارتباط، دریافت داده‌های جدید متوقف می‌شود؛ رکوردهای دریافت‌شده قبلی پابرجا می‌مانند.'**
  String get connectedDisconnectBody;

  /// No description provided for @connectedDisconnectTitle.
  ///
  /// In fa, this message translates to:
  /// **'قطع ارتباط'**
  String get connectedDisconnectTitle;

  /// No description provided for @connectedErrImportFailed.
  ///
  /// In fa, this message translates to:
  /// **'دریافت داده‌های سلامت انجام نشد.'**
  String get connectedErrImportFailed;

  /// No description provided for @connectedErrNotInstalled.
  ///
  /// In fa, this message translates to:
  /// **'برنامه سلامت گوشی (Health Connect) روی این دستگاه نصب نیست.'**
  String get connectedErrNotInstalled;

  /// No description provided for @connectedErrPermissionDenied.
  ///
  /// In fa, this message translates to:
  /// **'مجوز خواندن داده‌های سلامت داده نشد.'**
  String get connectedErrPermissionDenied;

  /// No description provided for @connectedErrPermissionPartial.
  ///
  /// In fa, this message translates to:
  /// **'مجوز به‌طور کامل داده نشد؛ برای همه داده‌ها دوباره تلاش کنید.'**
  String get connectedErrPermissionPartial;

  /// No description provided for @connectedErrSignedOut.
  ///
  /// In fa, this message translates to:
  /// **'برای دریافت داده‌ها وارد حساب شوید.'**
  String get connectedErrSignedOut;

  /// No description provided for @connectedErrUnknown.
  ///
  /// In fa, this message translates to:
  /// **'مشکلی پیش آمد؛ دوباره تلاش کنید.'**
  String get connectedErrUnknown;

  /// No description provided for @connectedImportDone.
  ///
  /// In fa, this message translates to:
  /// **'{count} رکورد جدید دریافت شد.'**
  String connectedImportDone(String count);

  /// No description provided for @connectedImportNone.
  ///
  /// In fa, this message translates to:
  /// **'داده جدیدی برای دریافت نبود.'**
  String get connectedImportNone;

  /// No description provided for @connectedImportNow.
  ///
  /// In fa, this message translates to:
  /// **'دریافت داده‌ها'**
  String get connectedImportNow;

  /// No description provided for @connectedImportNowSemantic.
  ///
  /// In fa, this message translates to:
  /// **'دریافت داده‌های سلامت از گوشی'**
  String get connectedImportNowSemantic;

  /// Name of the platform health store.
  ///
  /// In fa, this message translates to:
  /// **'{platform} داده‌های سلامت شما را نگه می‌دارد؛ این برنامه فقط آن‌ها را می‌خواند و روی همین گوشی ذخیره می‌کند.'**
  String connectedIntroBody(String platform);

  /// No description provided for @connectedIntroReadOnly.
  ///
  /// In fa, this message translates to:
  /// **'فقط خواندن؛ هیچ داده‌ای در سیستم سلامت گوشی تغییر نمی‌کند.'**
  String get connectedIntroReadOnly;

  /// No description provided for @connectedIntroTitle.
  ///
  /// In fa, this message translates to:
  /// **'داده‌های سلامت شما'**
  String get connectedIntroTitle;

  /// No description provided for @connectedOpenSettings.
  ///
  /// In fa, this message translates to:
  /// **'تنظیمات سیستم'**
  String get connectedOpenSettings;

  /// No description provided for @connectedPhoneLastImport.
  ///
  /// In fa, this message translates to:
  /// **'آخرین دریافت: {when}'**
  String connectedPhoneLastImport(String when);

  /// No description provided for @connectedPhoneOrigin.
  ///
  /// In fa, this message translates to:
  /// **'منبع داده: {label}'**
  String connectedPhoneOrigin(String label);

  /// No description provided for @connectedPhoneRecords.
  ///
  /// In fa, this message translates to:
  /// **'{count} رکورد دریافت‌شده'**
  String connectedPhoneRecords(String count);

  /// No description provided for @connectedPhoneTitle.
  ///
  /// In fa, this message translates to:
  /// **'این گوشی'**
  String get connectedPhoneTitle;

  /// No description provided for @connectedPlatformAndroid.
  ///
  /// In fa, this message translates to:
  /// **'سلامت گوشی (Health Connect)'**
  String get connectedPlatformAndroid;

  /// No description provided for @connectedPlatformIos.
  ///
  /// In fa, this message translates to:
  /// **'سلامت گوشی (HealthKit)'**
  String get connectedPlatformIos;

  /// No description provided for @connectedSheetBody.
  ///
  /// In fa, this message translates to:
  /// **'این برنامه فقط داده‌های سلامت را می‌خواند؛ هیچ چیزی در سیستم سلامت گوشی تغییر نمی‌کند یا ثبت نمی‌شود.'**
  String get connectedSheetBody;

  /// No description provided for @connectedSheetConfirm.
  ///
  /// In fa, this message translates to:
  /// **'ادامه و درخواست مجوز'**
  String get connectedSheetConfirm;

  /// No description provided for @connectedSheetLocalNote.
  ///
  /// In fa, this message translates to:
  /// **'داده‌های دریافت‌شده روی همین گوشی می‌مانند و فقط با حساب شما همگام‌سازی می‌شوند.'**
  String get connectedSheetLocalNote;

  /// No description provided for @connectedSheetTitle.
  ///
  /// In fa, this message translates to:
  /// **'اتصال به سلامت گوشی'**
  String get connectedSheetTitle;

  /// No description provided for @connectedStatusConnected.
  ///
  /// In fa, this message translates to:
  /// **'متصل'**
  String get connectedStatusConnected;

  /// No description provided for @connectedStatusNeedsPermission.
  ///
  /// In fa, this message translates to:
  /// **'نیاز به مجوز'**
  String get connectedStatusNeedsPermission;

  /// No description provided for @connectedStatusNotConnected.
  ///
  /// In fa, this message translates to:
  /// **'قطع است'**
  String get connectedStatusNotConnected;

  /// No description provided for @connectedStatusUnavailable.
  ///
  /// In fa, this message translates to:
  /// **'در دسترس نیست'**
  String get connectedStatusUnavailable;

  /// No description provided for @connectedWatchIntro.
  ///
  /// In fa, this message translates to:
  /// **'برنامه یک ساعت هوشمند فقط وقتی نمایش داده می‌شود که داده‌هایی با منبع همان برند در سیستم سلامت گوشی پیدا شود.'**
  String get connectedWatchIntro;

  /// No description provided for @connectedWatchLastImport.
  ///
  /// In fa, this message translates to:
  /// **'آخرین دریافت: {when}'**
  String connectedWatchLastImport(String when);

  /// No description provided for @connectedWatchOrigin.
  ///
  /// In fa, this message translates to:
  /// **'منبع داده: {label}'**
  String connectedWatchOrigin(String label);

  /// No description provided for @connectedWatchTitle.
  ///
  /// In fa, this message translates to:
  /// **'ساعت هوشمند'**
  String get connectedWatchTitle;

  /// No description provided for @dashLatestEmpty.
  ///
  /// In fa, this message translates to:
  /// **'هنوز مقداری ثبت نشده است.'**
  String get dashLatestEmpty;

  /// No description provided for @dashLatestTitle.
  ///
  /// In fa, this message translates to:
  /// **'آخرین مقادیر'**
  String get dashLatestTitle;

  /// No description provided for @dashLoading.
  ///
  /// In fa, this message translates to:
  /// **'در حال دریافت اطلاعات…'**
  String get dashLoading;

  /// No description provided for @dashOffline.
  ///
  /// In fa, this message translates to:
  /// **'آفلاین'**
  String get dashOffline;

  /// No description provided for @dashSummary7.
  ///
  /// In fa, this message translates to:
  /// **'{count} رکورد در ۷ روز اخیر'**
  String dashSummary7(String count);

  /// No description provided for @dashUpdated.
  ///
  /// In fa, this message translates to:
  /// **'به‌روزرسانی: {time}'**
  String dashUpdated(String time);

  /// No description provided for @devicesEmptyBody.
  ///
  /// In fa, this message translates to:
  /// **'برای همگام‌سازی، همین دستگاه را ثبت کنید.'**
  String get devicesEmptyBody;

  /// No description provided for @devicesEmptyTitle.
  ///
  /// In fa, this message translates to:
  /// **'دستگاهی ثبت نشده است'**
  String get devicesEmptyTitle;

  /// No description provided for @devicesNameHint.
  ///
  /// In fa, this message translates to:
  /// **'مثلاً گوشی من'**
  String get devicesNameHint;

  /// No description provided for @devicesNameLabel.
  ///
  /// In fa, this message translates to:
  /// **'نام دستگاه'**
  String get devicesNameLabel;

  /// No description provided for @devicesNameRequired.
  ///
  /// In fa, this message translates to:
  /// **'نام دستگاه را وارد کنید.'**
  String get devicesNameRequired;

  /// No description provided for @devicesRegisterAction.
  ///
  /// In fa, this message translates to:
  /// **'ثبت دستگاه'**
  String get devicesRegisterAction;

  /// No description provided for @devicesRegisterConflict.
  ///
  /// In fa, this message translates to:
  /// **'این دستگاه قبلاً ثبت شده است.'**
  String get devicesRegisterConflict;

  /// No description provided for @devicesRegisterTitle.
  ///
  /// In fa, this message translates to:
  /// **'ثبت دستگاه'**
  String get devicesRegisterTitle;

  /// No description provided for @devicesRetry.
  ///
  /// In fa, this message translates to:
  /// **'تلاش دوباره'**
  String get devicesRetry;

  /// No description provided for @devicesSourceLabel.
  ///
  /// In fa, this message translates to:
  /// **'منبع داده'**
  String get devicesSourceLabel;

  /// No description provided for @devicesSourcesTitle.
  ///
  /// In fa, this message translates to:
  /// **'منابع داده'**
  String get devicesSourcesTitle;

  /// No description provided for @devicesStatusLabel.
  ///
  /// In fa, this message translates to:
  /// **'وضعیت'**
  String get devicesStatusLabel;

  /// No description provided for @devicesTitle.
  ///
  /// In fa, this message translates to:
  /// **'دستگاه‌ها'**
  String get devicesTitle;

  /// No description provided for @editAge.
  ///
  /// In fa, this message translates to:
  /// **'سن جدید'**
  String get editAge;

  /// No description provided for @editName.
  ///
  /// In fa, this message translates to:
  /// **'نام جدید'**
  String get editName;

  /// No description provided for @emptyGenericBody.
  ///
  /// In fa, this message translates to:
  /// **'وقتی داده‌ای اضافه شود، همین‌جا نمایش داده می‌شود.'**
  String get emptyGenericBody;

  /// No description provided for @emptyGenericTitle.
  ///
  /// In fa, this message translates to:
  /// **'هنوز چیزی اینجا نیست'**
  String get emptyGenericTitle;

  /// No description provided for @errorBody.
  ///
  /// In fa, this message translates to:
  /// **'اطلاعات این بخش بارگذاری نشد. بیایید دوباره تلاش کنیم.'**
  String get errorBody;

  /// No description provided for @errorConflict.
  ///
  /// In fa, this message translates to:
  /// **'این اطلاعات با نسخه‌ی دیگری هماهنگ نیست.'**
  String get errorConflict;

  /// No description provided for @errorForbidden.
  ///
  /// In fa, this message translates to:
  /// **'به این بخش دسترسی ندارید.'**
  String get errorForbidden;

  /// No description provided for @errorNetwork.
  ///
  /// In fa, this message translates to:
  /// **'ارتباط با سرور برقرار نشد.'**
  String get errorNetwork;

  /// No description provided for @errorNotFound.
  ///
  /// In fa, this message translates to:
  /// **'موردی که دنبالش بودید پیدا نشد.'**
  String get errorNotFound;

  /// No description provided for @errorOffline.
  ///
  /// In fa, this message translates to:
  /// **'دستگاه آفلاین است.'**
  String get errorOffline;

  /// No description provided for @errorRateLimited.
  ///
  /// In fa, this message translates to:
  /// **'درخواست‌ها بیش از حد بود؛ کمی بعد دوباره تلاش کنید.'**
  String get errorRateLimited;

  /// No description provided for @errorRetry.
  ///
  /// In fa, this message translates to:
  /// **'تلاش دوباره'**
  String get errorRetry;

  /// No description provided for @errorServer.
  ///
  /// In fa, this message translates to:
  /// **'خطایی در سرور رخ داد.'**
  String get errorServer;

  /// No description provided for @errorTimeout.
  ///
  /// In fa, this message translates to:
  /// **'پاسخی به‌موقع نرسید.'**
  String get errorTimeout;

  /// No description provided for @errorTitle.
  ///
  /// In fa, this message translates to:
  /// **'مشکلی پیش آمد'**
  String get errorTitle;

  /// No description provided for @errorUnauthorized.
  ///
  /// In fa, this message translates to:
  /// **'نشست شما منقضی شده است.'**
  String get errorUnauthorized;

  /// No description provided for @errorUnknown.
  ///
  /// In fa, this message translates to:
  /// **'خطای ناشناخته‌ای رخ داد.'**
  String get errorUnknown;

  /// No description provided for @errorValidation.
  ///
  /// In fa, this message translates to:
  /// **'بعضی اطلاعات کامل نیست.'**
  String get errorValidation;

  /// No description provided for @fieldError.
  ///
  /// In fa, this message translates to:
  /// **'لطفاً عنوانی بنویسید.'**
  String get fieldError;

  /// No description provided for @fieldHelper.
  ///
  /// In fa, this message translates to:
  /// **'می‌توانید بعداً این عنوان را تغییر دهید.'**
  String get fieldHelper;

  /// No description provided for @fieldHint.
  ///
  /// In fa, this message translates to:
  /// **'مثلاً خلاصه‌ی هفته'**
  String get fieldHint;

  /// No description provided for @fieldLabel.
  ///
  /// In fa, this message translates to:
  /// **'عنوان گزارش'**
  String get fieldLabel;

  /// No description provided for @galleryBack.
  ///
  /// In fa, this message translates to:
  /// **'بازگشت'**
  String get galleryBack;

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

  /// No description provided for @gallerySectionColors.
  ///
  /// In fa, this message translates to:
  /// **'رنگ‌ها'**
  String get gallerySectionColors;

  /// No description provided for @gallerySectionEmptyState.
  ///
  /// In fa, this message translates to:
  /// **'حالت خالی'**
  String get gallerySectionEmptyState;

  /// No description provided for @gallerySectionFeedback.
  ///
  /// In fa, this message translates to:
  /// **'بازخورد و وضعیت'**
  String get gallerySectionFeedback;

  /// No description provided for @gallerySectionFormatters.
  ///
  /// In fa, this message translates to:
  /// **'قالب‌بندی اعداد و تاریخ'**
  String get gallerySectionFormatters;

  /// No description provided for @gallerySectionInputs.
  ///
  /// In fa, this message translates to:
  /// **'ورودی‌ها'**
  String get gallerySectionInputs;

  /// No description provided for @gallerySectionTypography.
  ///
  /// In fa, this message translates to:
  /// **'متن‌ها'**
  String get gallerySectionTypography;

  /// No description provided for @galleryTitle.
  ///
  /// In fa, this message translates to:
  /// **'گالری طراحی'**
  String get galleryTitle;

  /// No description provided for @gaugeCaution.
  ///
  /// In fa, this message translates to:
  /// **'نیازمند توجه'**
  String get gaugeCaution;

  /// No description provided for @gaugeCheckValue.
  ///
  /// In fa, this message translates to:
  /// **'مقدار را بررسی کنید'**
  String get gaugeCheckValue;

  /// No description provided for @gaugeDanger.
  ///
  /// In fa, this message translates to:
  /// **'خارج از محدوده مرجع'**
  String get gaugeDanger;

  /// No description provided for @gaugeDisclaimer.
  ///
  /// In fa, this message translates to:
  /// **'راهنما بر اساس محدوده‌های مرجع عمومی است و تشخیص پزشکی نیست.'**
  String get gaugeDisclaimer;

  /// No description provided for @gaugeNone.
  ///
  /// In fa, this message translates to:
  /// **'بدون محدوده'**
  String get gaugeNone;

  /// No description provided for @gaugeNormal.
  ///
  /// In fa, this message translates to:
  /// **'طبیعی'**
  String get gaugeNormal;

  /// No description provided for @gaugeRecheckHint.
  ///
  /// In fa, this message translates to:
  /// **'اگر این مقدار دوباره تکرار شد، با پزشک خود مشورت کنید.'**
  String get gaugeRecheckHint;

  /// No description provided for @gaugeViewTrend.
  ///
  /// In fa, this message translates to:
  /// **'مشاهده روند'**
  String get gaugeViewTrend;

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

  /// No description provided for @homeEmptyBody.
  ///
  /// In fa, this message translates to:
  /// **'به‌محض ثبت اولین داده، خلاصه‌ی آن اینجا نمایش داده می‌شود.'**
  String get homeEmptyBody;

  /// No description provided for @homeEmptyTitle.
  ///
  /// In fa, this message translates to:
  /// **'هنوز داده‌ای ثبت نشده'**
  String get homeEmptyTitle;

  /// No description provided for @homeTitle.
  ///
  /// In fa, this message translates to:
  /// **'خانه'**
  String get homeTitle;

  /// No description provided for @insightsAvg.
  ///
  /// In fa, this message translates to:
  /// **'میانگین'**
  String get insightsAvg;

  /// No description provided for @insightsBarLegend.
  ///
  /// In fa, this message translates to:
  /// **'تعداد نمونه'**
  String get insightsBarLegend;

  /// No description provided for @insightsBaseline.
  ///
  /// In fa, this message translates to:
  /// **'میانگین پیشین'**
  String get insightsBaseline;

  /// No description provided for @insightsChange.
  ///
  /// In fa, this message translates to:
  /// **'تغییر نسبت به ابتدا'**
  String get insightsChange;

  /// No description provided for @insightsCount.
  ///
  /// In fa, this message translates to:
  /// **'تعداد نمونه'**
  String get insightsCount;

  /// No description provided for @insightsCoverage.
  ///
  /// In fa, this message translates to:
  /// **'پوشش'**
  String get insightsCoverage;

  /// No description provided for @insightsEmptyBody.
  ///
  /// In fa, this message translates to:
  /// **'برای دیدن الگوها و روندها، چند روز داده ثبت کنید.'**
  String get insightsEmptyBody;

  /// No description provided for @insightsEmptyTitle.
  ///
  /// In fa, this message translates to:
  /// **'بینشی برای نمایش نیست'**
  String get insightsEmptyTitle;

  /// No description provided for @insightsLineLegend.
  ///
  /// In fa, this message translates to:
  /// **'میانگین روزانه'**
  String get insightsLineLegend;

  /// No description provided for @insightsMax.
  ///
  /// In fa, this message translates to:
  /// **'بیشینه'**
  String get insightsMax;

  /// No description provided for @insightsMetricLabel.
  ///
  /// In fa, this message translates to:
  /// **'شاخص'**
  String get insightsMetricLabel;

  /// No description provided for @insightsMin.
  ///
  /// In fa, this message translates to:
  /// **'کمینه'**
  String get insightsMin;

  /// No description provided for @insightsMore.
  ///
  /// In fa, this message translates to:
  /// **'بیشتر'**
  String get insightsMore;

  /// No description provided for @insightsNoBaseline.
  ///
  /// In fa, this message translates to:
  /// **'تاریخچه کافی برای مقایسه نیست'**
  String get insightsNoBaseline;

  /// No description provided for @insightsNoDataBody.
  ///
  /// In fa, this message translates to:
  /// **'برای این شاخص در این بازه رکوردی ثبت نشده است.'**
  String get insightsNoDataBody;

  /// No description provided for @insightsNoDataTitle.
  ///
  /// In fa, this message translates to:
  /// **'داده‌ای در این بازه نیست'**
  String get insightsNoDataTitle;

  /// No description provided for @insightsRange30.
  ///
  /// In fa, this message translates to:
  /// **'۳۰ روز'**
  String get insightsRange30;

  /// No description provided for @insightsRange7.
  ///
  /// In fa, this message translates to:
  /// **'۷ روز'**
  String get insightsRange7;

  /// No description provided for @insightsRange90.
  ///
  /// In fa, this message translates to:
  /// **'۹۰ روز'**
  String get insightsRange90;

  /// No description provided for @insightsRangeLabel.
  ///
  /// In fa, this message translates to:
  /// **'بازه زمانی'**
  String get insightsRangeLabel;

  /// No description provided for @insightsTitle.
  ///
  /// In fa, this message translates to:
  /// **'بینش‌ها'**
  String get insightsTitle;

  /// No description provided for @insightsTrendDown.
  ///
  /// In fa, this message translates to:
  /// **'رو به کاهش'**
  String get insightsTrendDown;

  /// No description provided for @insightsTrendFlat.
  ///
  /// In fa, this message translates to:
  /// **'بدون تغییر محسوس'**
  String get insightsTrendFlat;

  /// No description provided for @insightsTrendUnknown.
  ///
  /// In fa, this message translates to:
  /// **'داده برای روند کافی نیست'**
  String get insightsTrendUnknown;

  /// No description provided for @insightsTrendUp.
  ///
  /// In fa, this message translates to:
  /// **'رو به افزایش'**
  String get insightsTrendUp;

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

  /// No description provided for @metricHeartRate.
  ///
  /// In fa, this message translates to:
  /// **'ضربان قلب'**
  String get metricHeartRate;

  /// No description provided for @metricSleep.
  ///
  /// In fa, this message translates to:
  /// **'خواب'**
  String get metricSleep;

  /// No description provided for @metricUnknown.
  ///
  /// In fa, this message translates to:
  /// **'شاخص'**
  String get metricUnknown;

  /// No description provided for @metricSpo2.
  ///
  /// In fa, this message translates to:
  /// **'اکسیژن خون'**
  String get metricSpo2;

  /// No description provided for @metricSteps.
  ///
  /// In fa, this message translates to:
  /// **'قدم'**
  String get metricSteps;

  /// No description provided for @metricTemperature.
  ///
  /// In fa, this message translates to:
  /// **'دما'**
  String get metricTemperature;

  /// No description provided for @metricWeight.
  ///
  /// In fa, this message translates to:
  /// **'وزن'**
  String get metricWeight;

  /// No description provided for @metricsLastRecorded.
  ///
  /// In fa, this message translates to:
  /// **'آخرین ثبت'**
  String get metricsLastRecorded;

  /// No description provided for @metricsNoValue.
  ///
  /// In fa, this message translates to:
  /// **'بدون ثبت'**
  String get metricsNoValue;

  /// No description provided for @metricsTitle.
  ///
  /// In fa, this message translates to:
  /// **'شاخص‌ها'**
  String get metricsTitle;

  /// No description provided for @metricsHistoryTitle.
  ///
  /// In fa, this message translates to:
  /// **'سابقهٔ ثبت‌ها'**
  String get metricsHistoryTitle;

  /// No description provided for @metricsHistoryEmpty.
  ///
  /// In fa, this message translates to:
  /// **'هنوز مقداری ثبت نشده است'**
  String get metricsHistoryEmpty;

  /// No description provided for @navAi.
  ///
  /// In fa, this message translates to:
  /// **'هوش مصنوعی'**
  String get navAi;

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

  /// No description provided for @navProfile.
  ///
  /// In fa, this message translates to:
  /// **'پروفایل'**
  String get navProfile;

  /// No description provided for @navReports.
  ///
  /// In fa, this message translates to:
  /// **'گزارش‌ها'**
  String get navReports;

  /// No description provided for @reportsTitle.
  ///
  /// In fa, this message translates to:
  /// **'گزارش‌ها'**
  String get reportsTitle;

  /// No description provided for @weeklyReportItem.
  ///
  /// In fa, this message translates to:
  /// **'گزارش هفتگی'**
  String get weeklyReportItem;

  /// No description provided for @weeklyReportTitle.
  ///
  /// In fa, this message translates to:
  /// **'گزارش هفتگی'**
  String get weeklyReportTitle;

  /// No description provided for @weeklyReportPeriod.
  ///
  /// In fa, this message translates to:
  /// **'دوره:'**
  String get weeklyReportPeriod;

  /// No description provided for @weeklyReportRecordCount.
  ///
  /// In fa, this message translates to:
  /// **'تعداد رکوردها:'**
  String get weeklyReportRecordCount;

  /// No description provided for @weeklyReportMetricCount.
  ///
  /// In fa, this message translates to:
  /// **'تعداد شاخص‌ها:'**
  String get weeklyReportMetricCount;

  /// No description provided for @weeklyReportInformational.
  ///
  /// In fa, this message translates to:
  /// **'اطلاع‌رسانی است و تشخیص پزشکی نیست.'**
  String get weeklyReportInformational;

  /// No description provided for @weeklyReportCoveragePartial.
  ///
  /// In fa, this message translates to:
  /// **'پوشش داده شده: {n}٪'**
  String weeklyReportCoveragePartial(Object n);

  /// No description provided for @weeklyReportNoRecordsTitle.
  ///
  /// In fa, this message translates to:
  /// **'هیچ رکوردی ثبت نشده است'**
  String get weeklyReportNoRecordsTitle;

  /// No description provided for @weeklyReportNoRecordsBody.
  ///
  /// In fa, this message translates to:
  /// **'رکورد برای این دوره یافت نشد.'**
  String get weeklyReportNoRecordsBody;

  /// No description provided for @weeklyReportNoMetricBlocksTitle.
  ///
  /// In fa, this message translates to:
  /// **'هیچ شاخص معتبری ثبت نشده است'**
  String get weeklyReportNoMetricBlocksTitle;

  /// No description provided for @weeklyReportNoMetricBlocksBody.
  ///
  /// In fa, this message translates to:
  /// **'رکوردهایی وجود دارند اما هیچ شاخص معتبری در این دوره ثبت نشده است.'**
  String get weeklyReportNoMetricBlocksBody;

  /// No description provided for @weeklyReportDisclaimer.
  ///
  /// In fa, this message translates to:
  /// **'این گزارش اطلاع‌رسانی است و تشخیص پزشکی نیست.'**
  String get weeklyReportDisclaimer;

  /// No description provided for @weeklyReportErrorTitle.
  ///
  /// In fa, this message translates to:
  /// **'خطا در بارگذاری گزارش'**
  String get weeklyReportErrorTitle;

  /// No description provided for @weeklyReportErrorBody.
  ///
  /// In fa, this message translates to:
  /// **'امکان بارگذاری گزارش وجود نیست.'**
  String get weeklyReportErrorBody;

  /// No description provided for @weeklyReportErrorRetry.
  ///
  /// In fa, this message translates to:
  /// **'تلاش مجدد'**
  String get weeklyReportErrorRetry;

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

  /// No description provided for @onboardingProgressSteps.
  ///
  /// In fa, this message translates to:
  /// **'قدمت {current} از {total}'**
  String onboardingProgressSteps(int current, int total);

  /// No description provided for @onboardingProgressTitle.
  ///
  /// In fa, this message translates to:
  /// **'چند پرسش کوتاه مانده است'**
  String get onboardingProgressTitle;

  /// No description provided for @onboardingTitle.
  ///
  /// In fa, this message translates to:
  /// **'شروع کار'**
  String get onboardingTitle;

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

  /// No description provided for @profileAge.
  ///
  /// In fa, this message translates to:
  /// **'سن'**
  String get profileAge;

  /// No description provided for @profileChangePassword.
  ///
  /// In fa, this message translates to:
  /// **'تغییر گذرواژه'**
  String get profileChangePassword;

  /// No description provided for @profileEdit.
  ///
  /// In fa, this message translates to:
  /// **'ویرایش اطلاعات'**
  String get profileEdit;

  /// No description provided for @profileEditTitle.
  ///
  /// In fa, this message translates to:
  /// **'ویرایش پروفایل'**
  String get profileEditTitle;

  /// No description provided for @profileEmail.
  ///
  /// In fa, this message translates to:
  /// **'ایمیل'**
  String get profileEmail;

  /// No description provided for @profileEmptyBody.
  ///
  /// In fa, this message translates to:
  /// **'برای شروع، نام و چند اطلاعات پایه را وارد کنید.'**
  String get profileEmptyBody;

  /// No description provided for @profileEmptyTitle.
  ///
  /// In fa, this message translates to:
  /// **'پروفایلی تنظیم نشده'**
  String get profileEmptyTitle;

  /// No description provided for @profileErrorAgeRange.
  ///
  /// In fa, this message translates to:
  /// **'سن باید بین ۰ تا ۱۳۰ سال باشد.'**
  String get profileErrorAgeRange;

  /// No description provided for @profileErrorGender.
  ///
  /// In fa, this message translates to:
  /// **'جنسیت انتخاب‌شده معتبر نیست.'**
  String get profileErrorGender;

  /// No description provided for @profileErrorHeightRange.
  ///
  /// In fa, this message translates to:
  /// **'قد برای این واحد معتبر نیست.'**
  String get profileErrorHeightRange;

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

  /// No description provided for @profileErrorWeightRange.
  ///
  /// In fa, this message translates to:
  /// **'وزن برای این واحد معتبر نیست.'**
  String get profileErrorWeightRange;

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

  /// No description provided for @profileHeightUnit.
  ///
  /// In fa, this message translates to:
  /// **'واحد قد'**
  String get profileHeightUnit;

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

  /// No description provided for @profileLogoutTitle.
  ///
  /// In fa, this message translates to:
  /// **'از حساب خارج می‌شوید؟'**
  String get profileLogoutTitle;

  /// No description provided for @profileName.
  ///
  /// In fa, this message translates to:
  /// **'نام'**
  String get profileName;

  /// No description provided for @profileNotSet.
  ///
  /// In fa, this message translates to:
  /// **'تنظیم نشده'**
  String get profileNotSet;

  /// No description provided for @profilePhone.
  ///
  /// In fa, this message translates to:
  /// **'شماره موبایل'**
  String get profilePhone;

  /// No description provided for @profileTitle.
  ///
  /// In fa, this message translates to:
  /// **'پروفایل'**
  String get profileTitle;

  /// No description provided for @profileUpdated.
  ///
  /// In fa, this message translates to:
  /// **'آخرین به‌روزرسانی'**
  String get profileUpdated;

  /// No description provided for @profileWeight.
  ///
  /// In fa, this message translates to:
  /// **'وزن'**
  String get profileWeight;

  /// No description provided for @profileWeightUnit.
  ///
  /// In fa, this message translates to:
  /// **'واحد وزن'**
  String get profileWeightUnit;

  /// No description provided for @progressLabel.
  ///
  /// In fa, this message translates to:
  /// **'میزان تکمیل'**
  String get progressLabel;

  /// No description provided for @recordsAddFirst.
  ///
  /// In fa, this message translates to:
  /// **'ثبت اولین رکورد'**
  String get recordsAddFirst;

  /// No description provided for @recordsAddNew.
  ///
  /// In fa, this message translates to:
  /// **'ثبت رکورد'**
  String get recordsAddNew;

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

  /// No description provided for @recordsDiastolic.
  ///
  /// In fa, this message translates to:
  /// **'فشار دیاستولیک'**
  String get recordsDiastolic;

  /// No description provided for @recordsEmptyBody.
  ///
  /// In fa, this message translates to:
  /// **'اولین رکورد خود را ثبت کنید.'**
  String get recordsEmptyBody;

  /// No description provided for @recordsEmptyTitle.
  ///
  /// In fa, this message translates to:
  /// **'هنوز رکوردی ثبت نشده'**
  String get recordsEmptyTitle;

  /// No description provided for @recordsErrorBadRange.
  ///
  /// In fa, this message translates to:
  /// **'زمان پایان باید بعد از شروع باشد'**
  String get recordsErrorBadRange;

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

  /// No description provided for @recordsErrorRequired.
  ///
  /// In fa, this message translates to:
  /// **'این قسمت را پر کنید.'**
  String get recordsErrorRequired;

  /// No description provided for @recordsErrorSaveFailed.
  ///
  /// In fa, this message translates to:
  /// **'ذخیره ناموفق بود.'**
  String get recordsErrorSaveFailed;

  /// No description provided for @recordsErrorTooLong.
  ///
  /// In fa, this message translates to:
  /// **'متن بیش از حد طولانی است.'**
  String get recordsErrorTooLong;

  /// No description provided for @recordsFilter.
  ///
  /// In fa, this message translates to:
  /// **'پالایش'**
  String get recordsFilter;

  /// No description provided for @recordsImplausibleHint.
  ///
  /// In fa, this message translates to:
  /// **'این مقدار غیرعادی به نظر می‌رسد؛ در صورت اطمینان ذخیره کنید.'**
  String get recordsImplausibleHint;

  /// No description provided for @recordsMetric.
  ///
  /// In fa, this message translates to:
  /// **'شاخص'**
  String get recordsMetric;

  /// No description provided for @recordsNew.
  ///
  /// In fa, this message translates to:
  /// **'ثبت رکورد جدید'**
  String get recordsNew;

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

  /// No description provided for @recordsSystolic.
  ///
  /// In fa, this message translates to:
  /// **'فشار سیستولیک'**
  String get recordsSystolic;

  /// No description provided for @recordsTitle.
  ///
  /// In fa, this message translates to:
  /// **'سوابق سلامت'**
  String get recordsTitle;

  /// No description provided for @recordsUnit.
  ///
  /// In fa, this message translates to:
  /// **'واحد'**
  String get recordsUnit;

  /// No description provided for @recordsValue.
  ///
  /// In fa, this message translates to:
  /// **'مقدار'**
  String get recordsValue;

  /// No description provided for @recordsViewAll.
  ///
  /// In fa, this message translates to:
  /// **'مشاهده سوابق'**
  String get recordsViewAll;

  /// No description provided for @routeNotFoundBody.
  ///
  /// In fa, this message translates to:
  /// **'شاید نشانی عوض شده باشد. از خانه دوباره شروع کنیم.'**
  String get routeNotFoundBody;

  /// No description provided for @routeNotFoundTitle.
  ///
  /// In fa, this message translates to:
  /// **'این صفحه پیدا نشد'**
  String get routeNotFoundTitle;

  /// No description provided for @serverCheckBody.
  ///
  /// In fa, this message translates to:
  /// **'وضعیت سرور و آمادگی پایگاه داده را بررسی می‌کند. این صفحه فقط برای توسعه است.'**
  String get serverCheckBody;

  /// No description provided for @serverCheckFailed.
  ///
  /// In fa, this message translates to:
  /// **'ناموفق'**
  String get serverCheckFailed;

  /// No description provided for @serverCheckHealth.
  ///
  /// In fa, this message translates to:
  /// **'وضعیت سرور'**
  String get serverCheckHealth;

  /// No description provided for @serverCheckLatency.
  ///
  /// In fa, this message translates to:
  /// **'زمان پاسخ: {ms} میلی‌ثانیه'**
  String serverCheckLatency(String ms);

  /// No description provided for @serverCheckNotRun.
  ///
  /// In fa, this message translates to:
  /// **'اجرا نشده'**
  String get serverCheckNotRun;

  /// No description provided for @serverCheckOk.
  ///
  /// In fa, this message translates to:
  /// **'سالم'**
  String get serverCheckOk;

  /// No description provided for @serverCheckReady.
  ///
  /// In fa, this message translates to:
  /// **'آمادگی'**
  String get serverCheckReady;

  /// No description provided for @serverCheckRequestId.
  ///
  /// In fa, this message translates to:
  /// **'شناسه درخواست: {id}'**
  String serverCheckRequestId(String id);

  /// No description provided for @serverCheckRun.
  ///
  /// In fa, this message translates to:
  /// **'بررسی اتصال'**
  String get serverCheckRun;

  /// No description provided for @serverCheckTitle.
  ///
  /// In fa, this message translates to:
  /// **'بررسی اتصال به سرور'**
  String get serverCheckTitle;

  /// No description provided for @sleepDurationLabel.
  ///
  /// In fa, this message translates to:
  /// **'مدت خواب'**
  String get sleepDurationLabel;

  /// No description provided for @sleepEndLabel.
  ///
  /// In fa, this message translates to:
  /// **'پایان خواب'**
  String get sleepEndLabel;

  /// No description provided for @sleepStartLabel.
  ///
  /// In fa, this message translates to:
  /// **'شروع خواب'**
  String get sleepStartLabel;

  /// No description provided for @statusAi.
  ///
  /// In fa, this message translates to:
  /// **'هوش مصنوعی'**
  String get statusAi;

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

  /// No description provided for @statusPending.
  ///
  /// In fa, this message translates to:
  /// **'در انتظار'**
  String get statusPending;

  /// No description provided for @statusSynced.
  ///
  /// In fa, this message translates to:
  /// **'همگام‌سازی‌شده'**
  String get statusSynced;

  /// No description provided for @syncAllSynced.
  ///
  /// In fa, this message translates to:
  /// **'همه رکوردها همگام شده‌اند.'**
  String get syncAllSynced;

  /// No description provided for @syncCardTitle.
  ///
  /// In fa, this message translates to:
  /// **'همگام‌سازی'**
  String get syncCardTitle;

  /// No description provided for @syncDevice.
  ///
  /// In fa, this message translates to:
  /// **'دستگاه'**
  String get syncDevice;

  /// No description provided for @syncDeviceConnected.
  ///
  /// In fa, this message translates to:
  /// **'متصل'**
  String get syncDeviceConnected;

  /// No description provided for @syncDevicePill.
  ///
  /// In fa, this message translates to:
  /// **'دستگاه: {name}'**
  String syncDevicePill(String name);

  /// No description provided for @syncDeviceStatus.
  ///
  /// In fa, this message translates to:
  /// **'وضعیت دستگاه'**
  String get syncDeviceStatus;

  /// No description provided for @syncDeviceStatusError.
  ///
  /// In fa, this message translates to:
  /// **'خطا'**
  String get syncDeviceStatusError;

  /// No description provided for @syncDeviceStatusStale.
  ///
  /// In fa, this message translates to:
  /// **'مکرّر'**
  String get syncDeviceStatusStale;

  /// No description provided for @syncDeviceStatusSynced.
  ///
  /// In fa, this message translates to:
  /// **'همگام‌شده'**
  String get syncDeviceStatusSynced;

  /// No description provided for @syncDeviceStatusUnknown.
  ///
  /// In fa, this message translates to:
  /// **'ناشناخته'**
  String get syncDeviceStatusUnknown;

  /// No description provided for @syncDownloading.
  ///
  /// In fa, this message translates to:
  /// **'در حال دریافت به‌روزرسانی‌ها…'**
  String get syncDownloading;

  /// No description provided for @syncLastSync.
  ///
  /// In fa, this message translates to:
  /// **'آخرین همگام‌سازی'**
  String get syncLastSync;

  /// No description provided for @syncLastUpload.
  ///
  /// In fa, this message translates to:
  /// **'آخرین ارسال'**
  String get syncLastUpload;

  /// No description provided for @syncNeverSynced.
  ///
  /// In fa, this message translates to:
  /// **'هیچ‌وقت همگام‌نشده'**
  String get syncNeverSynced;

  /// No description provided for @syncNoDevice.
  ///
  /// In fa, this message translates to:
  /// **'دستگاه‌ای ثبت‌نکرده'**
  String get syncNoDevice;

  /// No description provided for @syncNow.
  ///
  /// In fa, this message translates to:
  /// **'همگام‌سازی'**
  String get syncNow;

  /// No description provided for @syncOffline.
  ///
  /// In fa, this message translates to:
  /// **'دستگاه آفلاین است؛ رکوردها فعلا محلی می‌مانند.'**
  String get syncOffline;

  /// No description provided for @syncPending.
  ///
  /// In fa, this message translates to:
  /// **'در انتظار'**
  String get syncPending;

  /// No description provided for @syncPendingRecords.
  ///
  /// In fa, this message translates to:
  /// **'رکورد در انتظار ({n})'**
  String syncPendingRecords(String n);

  /// No description provided for @syncRejectDuplicate.
  ///
  /// In fa, this message translates to:
  /// **'این رکورد قبلا ثبت شده است.'**
  String get syncRejectDuplicate;

  /// No description provided for @syncRejected.
  ///
  /// In fa, this message translates to:
  /// **'رد شده'**
  String get syncRejected;

  /// No description provided for @syncRejectedRecords.
  ///
  /// In fa, this message translates to:
  /// **'رکورد رد شده ({n})'**
  String syncRejectedRecords(String n);

  /// No description provided for @syncRejectInvalidMetric.
  ///
  /// In fa, this message translates to:
  /// **'قالب شاخص پذیرفته نشد.'**
  String get syncRejectInvalidMetric;

  /// No description provided for @syncRejectInvalidValue.
  ///
  /// In fa, this message translates to:
  /// **'مقدار رکورد پذیرفته نشد.'**
  String get syncRejectInvalidValue;

  /// No description provided for @syncRejectOutOfOrder.
  ///
  /// In fa, this message translates to:
  /// **'ترتیب رکورد پذیرفته نشد.'**
  String get syncRejectOutOfOrder;

  /// No description provided for @syncRejectStorageError.
  ///
  /// In fa, this message translates to:
  /// **'رکورد فعلا ذخیره نشد؛ در تلاش بعدی دوباره ارسال می‌شود.'**
  String get syncRejectStorageError;

  /// No description provided for @syncRejectUnknown.
  ///
  /// In fa, this message translates to:
  /// **'رکورد پذیرفته نشد.'**
  String get syncRejectUnknown;

  /// No description provided for @syncRejectUnknownSource.
  ///
  /// In fa, this message translates to:
  /// **'منبع رکورد شناخته نشد.'**
  String get syncRejectUnknownSource;

  /// No description provided for @syncSignedOut.
  ///
  /// In fa, this message translates to:
  /// **'برای همگام‌سازی وارد شوید.'**
  String get syncSignedOut;

  /// No description provided for @syncSyncCompleted.
  ///
  /// In fa, this message translates to:
  /// **'همگام‌سازی به پایان رسید'**
  String get syncSyncCompleted;

  /// No description provided for @syncSyncError.
  ///
  /// In fa, this message translates to:
  /// **'مشکلی در همگام‌سازی پیش آمد'**
  String get syncSyncError;

  /// No description provided for @syncSyncErrorBody.
  ///
  /// In fa, this message translates to:
  /// **'درخواست همگام‌سازی ناموفق بود؛ دوباره تلاش کنید.'**
  String get syncSyncErrorBody;

  /// No description provided for @syncSyncErrorRetry.
  ///
  /// In fa, this message translates to:
  /// **'دوباره همگام‌سازی'**
  String get syncSyncErrorRetry;

  /// No description provided for @syncSyncing.
  ///
  /// In fa, this message translates to:
  /// **'در حال همگام‌سازی…'**
  String get syncSyncing;

  /// No description provided for @syncSyncNow.
  ///
  /// In fa, this message translates to:
  /// **'همگام‌سازی اکنون'**
  String get syncSyncNow;

  /// No description provided for @syncSyncStepDownload.
  ///
  /// In fa, this message translates to:
  /// **'در حال دریافت…'**
  String get syncSyncStepDownload;

  /// No description provided for @syncSyncStepRegister.
  ///
  /// In fa, this message translates to:
  /// **'یکجه‌سازی دستگاه…'**
  String get syncSyncStepRegister;

  /// No description provided for @syncSyncStepUpload.
  ///
  /// In fa, this message translates to:
  /// **'در حال ارسال…'**
  String get syncSyncStepUpload;

  /// No description provided for @syncUploadAccepted.
  ///
  /// In fa, this message translates to:
  /// **'پذیرفته'**
  String get syncUploadAccepted;

  /// No description provided for @syncUploadDuplicates.
  ///
  /// In fa, this message translates to:
  /// **'تکراری'**
  String get syncUploadDuplicates;

  /// No description provided for @syncUploadFailed.
  ///
  /// In fa, this message translates to:
  /// **'ناموفق'**
  String get syncUploadFailed;

  /// No description provided for @syncUploading.
  ///
  /// In fa, this message translates to:
  /// **'در حال ارسال رکوردها…'**
  String get syncUploading;

  /// No description provided for @syncUploadRejected.
  ///
  /// In fa, this message translates to:
  /// **'رد شده'**
  String get syncUploadRejected;

  /// No description provided for @syncUploadRetryable.
  ///
  /// In fa, this message translates to:
  /// **'قابل امتحان مجدد'**
  String get syncUploadRetryable;

  /// No description provided for @themeToggleTooltip.
  ///
  /// In fa, this message translates to:
  /// **'تغییر تم'**
  String get themeToggleTooltip;

  /// Relative record age; n is already in Persian digits
  ///
  /// In fa, this message translates to:
  /// **'{n} ساعت پیش'**
  String timeAgoHours(String n);

  /// Relative record age; n is already in Persian digits
  ///
  /// In fa, this message translates to:
  /// **'{n} دقیقه پیش'**
  String timeAgoMinutes(String n);

  /// No description provided for @timeJustNow.
  ///
  /// In fa, this message translates to:
  /// **'همین حالا'**
  String get timeJustNow;

  /// No description provided for @connectedSettingsDone.
  ///
  /// In fa, this message translates to:
  /// **'{count} مورد با موفقیت همگام‌سازی شد.'**
  String connectedSettingsDone(String count);

  /// No description provided for @disclaimer.
  ///
  /// In fa, this message translates to:
  /// **'این گزارش صرفاً برای اطلاع‌رسانی است و جایگزین تشخیص پزشکی نیست.'**
  String get disclaimer;

  /// No description provided for @reportPeriodWeekly.
  ///
  /// In fa, this message translates to:
  /// **'هفتگی'**
  String get reportPeriodWeekly;

  /// No description provided for @reportPeriodMonthly.
  ///
  /// In fa, this message translates to:
  /// **'ماهانه'**
  String get reportPeriodMonthly;

  /// No description provided for @reportPeriodYearly.
  ///
  /// In fa, this message translates to:
  /// **'سالانه'**
  String get reportPeriodYearly;

  /// No description provided for @reportDisclaimer.
  ///
  /// In fa, this message translates to:
  /// **'این گزارش صرفاً برای اطلاع‌رسانی است و جایگزین تشخیص پزشکی نیست.'**
  String get reportDisclaimer;

  /// No description provided for @reportPeriodPrevious.
  ///
  /// In fa, this message translates to:
  /// **'دورهٔ قبلی'**
  String get reportPeriodPrevious;

  /// No description provided for @reportPeriodRange.
  ///
  /// In fa, this message translates to:
  /// **'{start} تا {end}'**
  String reportPeriodRange(String start, String end);

  /// No description provided for @reportPeriodNext.
  ///
  /// In fa, this message translates to:
  /// **'دورهٔ بعدی'**
  String get reportPeriodNext;

  /// No description provided for @statusNormal.
  ///
  /// In fa, this message translates to:
  /// **'عادی'**
  String get statusNormal;

  /// No description provided for @statusAttention.
  ///
  /// In fa, this message translates to:
  /// **'نیازمند توجه'**
  String get statusAttention;

  /// No description provided for @statusOutOfRange.
  ///
  /// In fa, this message translates to:
  /// **'خارج از محدوده'**
  String get statusOutOfRange;

  /// No description provided for @reportNoData.
  ///
  /// In fa, this message translates to:
  /// **'دادهٔ کافی در دسترس نیست.'**
  String get reportNoData;

  /// No description provided for @reportEmptyState.
  ///
  /// In fa, this message translates to:
  /// **'در این بازه داده‌ای ثبت نشده است.'**
  String get reportEmptyState;

  /// No description provided for @reportLoading.
  ///
  /// In fa, this message translates to:
  /// **'در حال بارگذاری...'**
  String get reportLoading;

  /// No description provided for @reportError.
  ///
  /// In fa, this message translates to:
  /// **'بارگذاری گزارش با خطا روبه‌رو شد.'**
  String get reportError;

  /// No description provided for @reportErrorRetry.
  ///
  /// In fa, this message translates to:
  /// **'تلاش دوباره'**
  String get reportErrorRetry;

  /// No description provided for @profileLoadErrorTitle.
  ///
  /// In fa, this message translates to:
  /// **'بارگذاری نمایه ناموفق بود.'**
  String get profileLoadErrorTitle;

  /// No description provided for @profileLoadErrorBody.
  ///
  /// In fa, this message translates to:
  /// **'لطفاً بعداً دوباره تلاش کنید.'**
  String get profileLoadErrorBody;

  /// No description provided for @profileLoadErrorRetry.
  ///
  /// In fa, this message translates to:
  /// **'تلاش دوباره'**
  String get profileLoadErrorRetry;

  /// No description provided for @homeGreetingMorning.
  ///
  /// In fa, this message translates to:
  /// **'صبح بخیر'**
  String get homeGreetingMorning;

  /// No description provided for @homeGreetingAfternoon.
  ///
  /// In fa, this message translates to:
  /// **'عصر بخیر'**
  String get homeGreetingAfternoon;

  /// No description provided for @homeGreetingEvening.
  ///
  /// In fa, this message translates to:
  /// **'شب بخیر'**
  String get homeGreetingEvening;

  /// No description provided for @homeGreetingNight.
  ///
  /// In fa, this message translates to:
  /// **'شب بخیر'**
  String get homeGreetingNight;

  /// No description provided for @homeSubtitle.
  ///
  /// In fa, this message translates to:
  /// **'آخرین مقیاس‌ها را مشاهده کنید'**
  String get homeSubtitle;

  /// No description provided for @homeNotificationsUnavailable.
  ///
  /// In fa, this message translates to:
  /// **'اعلان‌ها هنوز در دسترس نیستند.'**
  String get homeNotificationsUnavailable;

  /// No description provided for @homeAskAi.
  ///
  /// In fa, this message translates to:
  /// **'از هوش مصنوعی بپرس'**
  String get homeAskAi;

  /// No description provided for @homeAiQuestion.
  ///
  /// In fa, this message translates to:
  /// **'سوالی درباره داده‌هایتان بپرسید.'**
  String get homeAiQuestion;

  /// No description provided for @homeTodayHeading.
  ///
  /// In fa, this message translates to:
  /// **'امروز در یک نگاه'**
  String get homeTodayHeading;

  /// No description provided for @homeTodaySummary.
  ///
  /// In fa, this message translates to:
  /// **'{count} رکورد امروز ثبت شده است.'**
  String homeTodaySummary(String count);

  /// No description provided for @homeTodayError.
  ///
  /// In fa, this message translates to:
  /// **'بارگذاری داده‌های امروز انجام نشد.'**
  String get homeTodayError;

  /// No description provided for @homeTodayEmpty.
  ///
  /// In fa, this message translates to:
  /// **'هنوز داده‌ای برای امروز ثبت نشده است.'**
  String get homeTodayEmpty;

  /// No description provided for @homeRecordManual.
  ///
  /// In fa, this message translates to:
  /// **'ثبت دستی'**
  String get homeRecordManual;

  /// No description provided for @homeRecordDevice.
  ///
  /// In fa, this message translates to:
  /// **'ثبت‌شده از دستگاه'**
  String get homeRecordDevice;

  /// No description provided for @homeRecordNoValue.
  ///
  /// In fa, this message translates to:
  /// **'بدون مقدار'**
  String get homeRecordNoValue;

  /// No description provided for @profileImageChoose.
  ///
  /// In fa, this message translates to:
  /// **'انتخاب تصویر نمایه'**
  String get profileImageChoose;

  /// No description provided for @profileImageRemove.
  ///
  /// In fa, this message translates to:
  /// **'حذف تصویر'**
  String get profileImageRemove;

  /// No description provided for @profileImagePickError.
  ///
  /// In fa, this message translates to:
  /// **'انتخاب تصویر ممکن نشد.'**
  String get profileImagePickError;

  /// No description provided for @profileImagePreview.
  ///
  /// In fa, this message translates to:
  /// **'پیش‌نمایش تصویر'**
  String get profileImagePreview;

  /// No description provided for @profileImageSaved.
  ///
  /// In fa, this message translates to:
  /// **'تصویر نمایه ذخیره شد.'**
  String get profileImageSaved;

  /// No description provided for @profileImageSaveError.
  ///
  /// In fa, this message translates to:
  /// **'ذخیره تصویر ممکن نشد.'**
  String get profileImageSaveError;

  /// No description provided for @profileImageRemoveConfirm.
  ///
  /// In fa, this message translates to:
  /// **'آیا تصویر نمایه از این دستگاه حذف شود؟'**
  String get profileImageRemoveConfirm;

  /// No description provided for @profileImageRemoved.
  ///
  /// In fa, this message translates to:
  /// **'تصویر نمایه حذف شد.'**
  String get profileImageRemoved;

  /// No description provided for @profileImageRemoveError.
  ///
  /// In fa, this message translates to:
  /// **'حذف تصویر نمایه ممکن نشد.'**
  String get profileImageRemoveError;

  /// No description provided for @profileImageLoadError.
  ///
  /// In fa, this message translates to:
  /// **'بارگذاری تصویر نمایه ممکن نشد.'**
  String get profileImageLoadError;

  /// No description provided for @profileImageCleanupError.
  ///
  /// In fa, this message translates to:
  /// **'پاک‌سازی تصویر قبلی ممکن نشد.'**
  String get profileImageCleanupError;

  /// No description provided for @profileImageLocalOnly.
  ///
  /// In fa, this message translates to:
  /// **'تصویر فقط روی این دستگاه ذخیره می‌شود.'**
  String get profileImageLocalOnly;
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
      <String>['en', 'fa'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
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
