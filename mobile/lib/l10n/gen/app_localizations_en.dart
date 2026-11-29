// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get aiConversationReset =>
      'گفت‌وگو تازه شد؛ لطفاً پیام خود را دوباره بفرستید.';

  @override
  String get aiDisclaimer => 'این دستیار فقط اطلاعات عمومی می‌دهد و پزشک نیست.';

  @override
  String get aiEmptyBody =>
      'می‌توانید درباره‌ی داده‌های خودتان بپرسید؛ پاسخ‌ها فقط بر پایه‌ی همین داده‌هاست.';

  @override
  String get aiEmptyTitle => 'هنوز پرسشی نپرسیده‌اید';

  @override
  String get aiInputHint => 'پیام خود را بنویسید…';

  @override
  String get aiLoading => 'در حال آماده‌سازی گفت‌وگو…';

  @override
  String get aiQuotaBody =>
      'سهم گفت‌وگوی امروز شما تمام شده است؛ لطفاً فردا دوباره تلاش کنید.';

  @override
  String get aiQuotaTitle => 'سهم امروز تمام شد';

  @override
  String get aiSend => 'ارسال';

  @override
  String get aiStatusFailedTitle => 'گفت‌وگو آماده نشد';

  @override
  String get aiTitle => 'هوش مصنوعی';

  @override
  String get aiTooLong => 'پیام شما از حد مجاز طولانی‌تر است.';

  @override
  String get aiTyping => 'دستیار در حال نوشتن است…';

  @override
  String get aiUnavailableBody =>
      'هر وقت آماده شد، همین‌جا گفت‌وگو را شروع می‌کنیم.';

  @override
  String get aiUnavailableTitle => 'دستیار فعلاً در دسترس نیست';

  @override
  String get appName => 'Tempo';

  @override
  String get authApple => 'اپل';

  @override
  String get authBack => 'بازگشت';

  @override
  String get authCancel => 'انصراف';

  @override
  String get authChangePasswordButton => 'تغییر گذرواژه';

  @override
  String get authChangePasswordTitle => 'تغییر گذرواژه';

  @override
  String get authConfirmPassword => 'تکرار گذرواژه جدید';

  @override
  String get authContinue => 'ادامه';

  @override
  String get authCurrentPassword => 'گذرواژه فعلی';

  @override
  String get authDone => 'پایان';

  @override
  String get authEmailField => 'ایمیل';

  @override
  String get authErrorAlreadyVerified =>
      'این حساب قبلاً تایید شده است؛ کافی است وارد شوید.';

  @override
  String get authErrorConflict =>
      'این ایمیل یا شماره قبلاً ثبت شده است؛ اگر حساب دارید، وارد شوید.';

  @override
  String get authErrorEmailTooLong =>
      'ایمیل نمی‌تواند بیش از ۳۲۰ کاراکتر باشد.';

  @override
  String get authErrorEmpty => 'این قسمت را پر کنید.';

  @override
  String get authErrorInvalidCode => 'کد باید ۶ رقم باشد.';

  @override
  String get authErrorInvalidCredentials =>
      'اطلاعات ورود درست نیست یا حساب هنوز تایید نشده است.';

  @override
  String get authErrorInvalidEmail =>
      'لطفاً ایمیل معتبر وارد کنید؛ مثال: sara@example.com';

  @override
  String get authErrorInvalidPhone =>
      'شماره را با کد کشور وارد کنید؛ مثال: +989121234567';

  @override
  String get authErrorNotFound =>
      'برای این ایمیل یا شماره، حساب در انتظاری وجود ندارد.';

  @override
  String get authErrorPasswordLong =>
      'گذرواژه نمی‌تواند بیش از ۱۲۸ کاراکتر باشد.';

  @override
  String get authErrorPasswordMismatch => 'گذرواژه‌های جدید یکسان نیستند.';

  @override
  String get authErrorPasswordShort => 'گذرواژه باید دست‌کم ۸ کاراکتر باشد.';

  @override
  String get authErrorPhoneTooLong => 'شماره موبایل خیلی طولانی است.';

  @override
  String authErrorRateLimited(String seconds) {
    return '$seconds ثانیه دیگر می‌توانید دوباره تلاش کنید.';
  }

  @override
  String get authErrorRateLimitedNow =>
      'تلاش‌ها بیش از حد زیاد بود؛ کمی بعد دوباره تلاش کنید.';

  @override
  String get authErrorSocialConflict =>
      'حسابی با این ایمیل وجود دارد؛ برای ادامه با گذرواژه وارد شوید.';

  @override
  String authErrorSocialNotConfigured(String provider) {
    return 'ورود با $provider هنوز راه‌اندازی نشده است؛ به‌زودی در دسترس می‌شود.';
  }

  @override
  String get authErrorWrongCode =>
      'کد تایید درست نیست یا منقضی شده است؛ لطفاً دوباره بررسی کنید.';

  @override
  String get authErrorWrongCurrent => 'گذرواژه فعلی درست نیست.';

  @override
  String get authGoogle => 'گوگل';

  @override
  String get authHaveAccount => 'قبلاً ثبت‌نام کرده‌اید؟';

  @override
  String get authHidePassword => 'پنهان کردن گذرواژه';

  @override
  String get authLoginButton => 'ورود';

  @override
  String get authLoginSubtitle => 'با ایمیل یا شماره موبایل خود وارد شوید.';

  @override
  String get authLoginTitle => 'ورود';

  @override
  String get authLogout => 'خروج از حساب';

  @override
  String get authModeEmail => 'ایمیل';

  @override
  String get authModePhone => 'شماره موبایل';

  @override
  String get authNewPassword => 'گذرواژه جدید';

  @override
  String get authNoAccount => 'حساب ندارید؟';

  @override
  String get authOrContinueWith => 'یا ادامه با';

  @override
  String get authOtpEditInfo => 'اطلاعات اشتباه است؟ ویرایش';

  @override
  String get authOtpField => 'کد ۶ رقمی';

  @override
  String authOtpSentEmail(String target) {
    return 'کد ۶ رقمی به ایمیل $target ارسال شد.';
  }

  @override
  String authOtpSentPhone(String target) {
    return 'کد ۶ رقمی به شماره $target ارسال شد.';
  }

  @override
  String get authOtpTitle => 'کد تایید';

  @override
  String get authOtpValidFor => 'این کد تا ۵ دقیقه معتبر است.';

  @override
  String get authPasswordField => 'گذرواژه';

  @override
  String get authPhoneField => 'شماره موبایل';

  @override
  String get authResend => 'ارسال دوباره کد';

  @override
  String authResendCooldown(String seconds) {
    return 'ارسال دوباره ($seconds ثانیه)';
  }

  @override
  String get authSave => 'ذخیره';

  @override
  String get authShowPassword => 'نمایش گذرواژه';

  @override
  String get authSignUpButton => 'ایجاد حساب';

  @override
  String get authSignUpSubtitle =>
      'ایمیل یا شماره موبایل و یک گذرواژه انتخاب کنید.';

  @override
  String get authSignUpTitle => 'ایجاد حساب';

  @override
  String get authSkip => 'رد شدن';

  @override
  String get authVerifyButton => 'تایید کد';

  @override
  String get authWelcomeBody => 'برای ادامه وارد شوید یا حساب جدید بسازید.';

  @override
  String get authWelcomeTitle => 'خوش آمدید';

  @override
  String get backToHome => 'بازگشت به خانه';

  @override
  String get buttonCancel => 'انصراف';

  @override
  String get buttonPrimary => 'ادامه';

  @override
  String get buttonSecondary => 'انصراف';

  @override
  String get buttonText => 'جزئیات بیشتر';

  @override
  String get connectedAlreadyConnected => 'متصل است';

  @override
  String get connectedBrandApple => 'اپل';

  @override
  String get connectedBrandSamsung => 'سامسونگ';

  @override
  String get connectedBrandUnknown => 'نامشخص';

  @override
  String get connectedBrandXiaomi => 'شیائومی';

  @override
  String get connectedCapDependsOnWatchApp => 'بسته به برنامه ساعت';

  @override
  String get connectedCapNotPossible => 'در این سیستم‌عامل ممکن نیست';

  @override
  String get connectedCapSupported => 'پشتیبانی می‌شود';

  @override
  String get connectedCapUnverified => 'تأیید نشده است';

  @override
  String get connectedConnect => 'اتصال';

  @override
  String get connectedConnectSemantic => 'اتصال به سلامت گوشی';

  @override
  String get connectedDevicesTitle => 'دستگاه‌های متصل';

  @override
  String get connectedDisconnectAction => 'قطع ارتباط';

  @override
  String get connectedDisconnectBody =>
      'با قطع ارتباط، دریافت داده‌های جدید متوقف می‌شود؛ رکوردهای دریافت‌شده قبلی پابرجا می‌مانند.';

  @override
  String get connectedDisconnectTitle => 'قطع ارتباط';

  @override
  String get connectedErrImportFailed => 'دریافت داده‌های سلامت انجام نشد.';

  @override
  String get connectedErrNotInstalled =>
      'برنامه سلامت گوشی (Health Connect) روی این دستگاه نصب نیست.';

  @override
  String get connectedErrPermissionDenied =>
      'مجوز خواندن داده‌های سلامت داده نشد.';

  @override
  String get connectedErrPermissionPartial =>
      'مجوز به‌طور کامل داده نشد؛ برای همه داده‌ها دوباره تلاش کنید.';

  @override
  String get connectedErrSignedOut => 'برای دریافت داده‌ها وارد حساب شوید.';

  @override
  String get connectedErrUnknown => 'مشکلی پیش آمد؛ دوباره تلاش کنید.';

  @override
  String connectedImportDone(String count) {
    return '$count رکورد جدید دریافت شد.';
  }

  @override
  String get connectedImportNone => 'داده جدیدی برای دریافت نبود.';

  @override
  String get connectedImportNow => 'دریافت داده‌ها';

  @override
  String get connectedImportNowSemantic => 'دریافت داده‌های سلامت از گوشی';

  @override
  String connectedIntroBody(String platform) {
    return '$platform داده‌های سلامت شما را نگه می‌دارد؛ این برنامه فقط آن‌ها را می‌خواند و روی همین گوشی ذخیره می‌کند.';
  }

  @override
  String get connectedIntroReadOnly =>
      'فقط خواندن؛ هیچ داده‌ای در سیستم سلامت گوشی تغییر نمی‌کند.';

  @override
  String get connectedIntroTitle => 'داده‌های سلامت شما';

  @override
  String get connectedOpenSettings => 'تنظیمات سیستم';

  @override
  String connectedPhoneLastImport(String when) {
    return 'آخرین دریافت: $when';
  }

  @override
  String connectedPhoneOrigin(String label) {
    return 'منبع داده: $label';
  }

  @override
  String connectedPhoneRecords(String count) {
    return '$count رکورد دریافت‌شده';
  }

  @override
  String get connectedPhoneTitle => 'این گوشی';

  @override
  String get connectedPlatformAndroid => 'سلامت گوشی (Health Connect)';

  @override
  String get connectedPlatformIos => 'سلامت گوشی (HealthKit)';

  @override
  String get connectedSheetBody =>
      'این برنامه فقط داده‌های سلامت را می‌خواند؛ هیچ چیزی در سیستم سلامت گوشی تغییر نمی‌کند یا ثبت نمی‌شود.';

  @override
  String get connectedSheetConfirm => 'ادامه و درخواست مجوز';

  @override
  String get connectedSheetLocalNote =>
      'داده‌های دریافت‌شده روی همین گوشی می‌مانند و فقط با حساب شما همگام‌سازی می‌شوند.';

  @override
  String get connectedSheetTitle => 'اتصال به سلامت گوشی';

  @override
  String get connectedStatusConnected => 'متصل';

  @override
  String get connectedStatusNeedsPermission => 'نیاز به مجوز';

  @override
  String get connectedStatusNotConnected => 'قطع است';

  @override
  String get connectedStatusUnavailable => 'در دسترس نیست';

  @override
  String get connectedWatchIntro =>
      'برنامه یک ساعت هوشمند فقط وقتی نمایش داده می‌شود که داده‌هایی با منبع همان برند در سیستم سلامت گوشی پیدا شود.';

  @override
  String connectedWatchLastImport(String when) {
    return 'آخرین دریافت: $when';
  }

  @override
  String connectedWatchOrigin(String label) {
    return 'منبع داده: $label';
  }

  @override
  String get connectedWatchTitle => 'ساعت هوشمند';

  @override
  String get dashLatestEmpty => 'هنوز مقداری ثبت نشده است.';

  @override
  String get dashLatestTitle => 'آخرین مقادیر';

  @override
  String get dashLoading => 'در حال دریافت اطلاعات…';

  @override
  String get dashOffline => 'آفلاین';

  @override
  String dashSummary7(String count) {
    return '$count رکورد در ۷ روز اخیر';
  }

  @override
  String dashUpdated(String time) {
    return 'به‌روزرسانی: $time';
  }

  @override
  String get devicesEmptyBody => 'برای همگام‌سازی، همین دستگاه را ثبت کنید.';

  @override
  String get devicesEmptyTitle => 'دستگاهی ثبت نشده است';

  @override
  String get devicesNameHint => 'مثلاً گوشی من';

  @override
  String get devicesNameLabel => 'نام دستگاه';

  @override
  String get devicesNameRequired => 'نام دستگاه را وارد کنید.';

  @override
  String get devicesRegisterAction => 'ثبت دستگاه';

  @override
  String get devicesRegisterConflict => 'این دستگاه قبلاً ثبت شده است.';

  @override
  String get devicesRegisterTitle => 'ثبت دستگاه';

  @override
  String get devicesRetry => 'تلاش دوباره';

  @override
  String get devicesSourceLabel => 'منبع داده';

  @override
  String get devicesSourcesTitle => 'منابع داده';

  @override
  String get devicesStatusLabel => 'وضعیت';

  @override
  String get devicesTitle => 'دستگاه‌ها';

  @override
  String get editAge => 'سن جدید';

  @override
  String get editName => 'نام جدید';

  @override
  String get emptyGenericBody =>
      'وقتی داده‌ای اضافه شود، همین‌جا نمایش داده می‌شود.';

  @override
  String get emptyGenericTitle => 'هنوز چیزی اینجا نیست';

  @override
  String get errorBody =>
      'اطلاعات این بخش بارگذاری نشد. بیایید دوباره تلاش کنیم.';

  @override
  String get errorConflict => 'این اطلاعات با نسخه‌ی دیگری هماهنگ نیست.';

  @override
  String get errorForbidden => 'به این بخش دسترسی ندارید.';

  @override
  String get errorNetwork => 'ارتباط با سرور برقرار نشد.';

  @override
  String get errorNotFound => 'موردی که دنبالش بودید پیدا نشد.';

  @override
  String get errorOffline => 'دستگاه آفلاین است.';

  @override
  String get errorRateLimited =>
      'درخواست‌ها بیش از حد بود؛ کمی بعد دوباره تلاش کنید.';

  @override
  String get errorRetry => 'تلاش دوباره';

  @override
  String get errorServer => 'خطایی در سرور رخ داد.';

  @override
  String get errorTimeout => 'پاسخی به‌موقع نرسید.';

  @override
  String get errorTitle => 'مشکلی پیش آمد';

  @override
  String get errorUnauthorized => 'نشست شما منقضی شده است.';

  @override
  String get errorUnknown => 'خطای ناشناخته‌ای رخ داد.';

  @override
  String get errorValidation => 'بعضی اطلاعات کامل نیست.';

  @override
  String get fieldError => 'لطفاً عنوانی بنویسید.';

  @override
  String get fieldHelper => 'می‌توانید بعداً این عنوان را تغییر دهید.';

  @override
  String get fieldHint => 'مثلاً خلاصه‌ی هفته';

  @override
  String get fieldLabel => 'عنوان گزارش';

  @override
  String get galleryBack => 'بازگشت';

  @override
  String get gallerySampleDate => '۱۴ مهر ۱۴۰۴';

  @override
  String get gallerySampleNumber => '۱٬۲۵۰';

  @override
  String get gallerySectionButtons => 'دکمه‌ها';

  @override
  String get gallerySectionCards => 'کارت‌ها';

  @override
  String get gallerySectionColors => 'رنگ‌ها';

  @override
  String get gallerySectionEmptyState => 'حالت خالی';

  @override
  String get gallerySectionFeedback => 'بازخورد و وضعیت';

  @override
  String get gallerySectionFormatters => 'قالب‌بندی اعداد و تاریخ';

  @override
  String get gallerySectionInputs => 'ورودی‌ها';

  @override
  String get gallerySectionTypography => 'متن‌ها';

  @override
  String get galleryTitle => 'گالری طراحی';

  @override
  String get gaugeCaution => 'نیازمند توجه';

  @override
  String get gaugeCheckValue => 'مقدار را بررسی کنید';

  @override
  String get gaugeDanger => 'خارج از محدوده مرجع';

  @override
  String get gaugeDisclaimer =>
      'راهنما بر اساس محدوده‌های مرجع عمومی است و تشخیص پزشکی نیست.';

  @override
  String get gaugeNone => 'بدون محدوده';

  @override
  String get gaugeNormal => 'طبیعی';

  @override
  String get gaugeRecheckHint =>
      'اگر این مقدار دوباره تکرار شد، با پزشک خود مشورت کنید.';

  @override
  String get gaugeViewTrend => 'مشاهده روند';

  @override
  String get genderFemale => 'زن';

  @override
  String get genderMale => 'مرد';

  @override
  String get homeEmptyBody =>
      'به‌محض ثبت اولین داده، خلاصه‌ی آن اینجا نمایش داده می‌شود.';

  @override
  String get homeEmptyTitle => 'هنوز داده‌ای ثبت نشده';

  @override
  String get homeTitle => 'خانه';

  @override
  String get insightsAvg => 'میانگین';

  @override
  String get insightsBarLegend => 'تعداد نمونه';

  @override
  String get insightsBaseline => 'میانگین پیشین';

  @override
  String get insightsChange => 'تغییر نسبت به ابتدا';

  @override
  String get insightsCount => 'تعداد نمونه';

  @override
  String get insightsCoverage => 'پوشش';

  @override
  String get insightsEmptyBody =>
      'برای دیدن الگوها و روندها، چند روز داده ثبت کنید.';

  @override
  String get insightsEmptyTitle => 'بینشی برای نمایش نیست';

  @override
  String get insightsLineLegend => 'میانگین روزانه';

  @override
  String get insightsMax => 'بیشینه';

  @override
  String get insightsMetricLabel => 'شاخص';

  @override
  String get insightsMin => 'کمینه';

  @override
  String get insightsMore => 'بیشتر';

  @override
  String get insightsNoBaseline => 'تاریخچه کافی برای مقایسه نیست';

  @override
  String get insightsNoDataBody =>
      'برای این شاخص در این بازه رکوردی ثبت نشده است.';

  @override
  String get insightsNoDataTitle => 'داده‌ای در این بازه نیست';

  @override
  String get insightsRange30 => '۳۰ روز';

  @override
  String get insightsRange7 => '۷ روز';

  @override
  String get insightsRange90 => '۹۰ روز';

  @override
  String get insightsRangeLabel => 'بازه زمانی';

  @override
  String get insightsTitle => 'بینش‌ها';

  @override
  String get insightsTrendDown => 'رو به کاهش';

  @override
  String get insightsTrendFlat => 'بدون تغییر محسوس';

  @override
  String get insightsTrendUnknown => 'داده برای روند کافی نیست';

  @override
  String get insightsTrendUp => 'رو به افزایش';

  @override
  String get metricBloodPressure => 'فشار خون';

  @override
  String get metricGlucose => 'قند خون';

  @override
  String get metricHeartRate => 'ضربان قلب';

  @override
  String get metricSleep => 'خواب';

  @override
  String get metricUnknown => 'شاخص';

  @override
  String get metricSpo2 => 'اکسیژن خون';

  @override
  String get metricSteps => 'قدم';

  @override
  String get metricTemperature => 'دما';

  @override
  String get metricWeight => 'وزن';

  @override
  String get metricsLastRecorded => 'آخرین ثبت';

  @override
  String get metricsNoValue => 'بدون ثبت';

  @override
  String get metricsTitle => 'شاخص‌ها';

  @override
  String get metricsHistoryTitle => 'سابقهٔ ثبت‌ها';

  @override
  String get metricsHistoryEmpty => 'هنوز مقداری ثبت نشده است';

  @override
  String get navAi => 'هوش مصنوعی';

  @override
  String get navHome => 'خانه';

  @override
  String get navInsights => 'بینش‌ها';

  @override
  String get navProfile => 'پروفایل';

  @override
  String get navReports => 'گزارش‌ها';

  @override
  String get reportsTitle => 'گزارش‌ها';

  @override
  String get weeklyReportItem => 'گزارش هفتگی';

  @override
  String get weeklyReportTitle => 'گزارش هفتگی';

  @override
  String get weeklyReportPeriod => 'دوره:';

  @override
  String get weeklyReportRecordCount => 'تعداد رکوردها:';

  @override
  String get weeklyReportMetricCount => 'تعداد شاخص‌ها:';

  @override
  String get weeklyReportInformational => 'اطلاع‌رسانی است و تشخیص پزشکی نیست.';

  @override
  String weeklyReportCoveragePartial(Object n) {
    return 'پوشش داده شده: $n٪';
  }

  @override
  String get weeklyReportNoRecordsTitle => 'هیچ رکوردی ثبت نشده است';

  @override
  String get weeklyReportNoRecordsBody => 'رکورد برای این دوره یافت نشد.';

  @override
  String get weeklyReportNoMetricBlocksTitle => 'هیچ شاخص معتبری ثبت نشده است';

  @override
  String get weeklyReportNoMetricBlocksBody =>
      'رکوردهایی وجود دارند اما هیچ شاخص معتبری در این دوره ثبت نشده است.';

  @override
  String get weeklyReportDisclaimer =>
      'این گزارش اطلاع‌رسانی است و تشخیص پزشکی نیست.';

  @override
  String get weeklyReportErrorTitle => 'خطا در بارگذاری گزارش';

  @override
  String get weeklyReportErrorBody => 'امکان بارگذاری گزارش وجود نیست.';

  @override
  String get weeklyReportErrorRetry => 'تلاش مجدد';

  @override
  String get onboardingAge => 'سن شما چند سال است؟';

  @override
  String get onboardingAgeField => 'سن (سال)';

  @override
  String get onboardingGender => 'جنسیت خود را انتخاب کنید';

  @override
  String get onboardingHeight => 'قد شما چقدر است؟';

  @override
  String get onboardingHeightUnit => 'واحد قد';

  @override
  String get onboardingName => 'نام شما چیست؟';

  @override
  String get onboardingNameField => 'نام';

  @override
  String onboardingProgressSteps(int current, int total) {
    return 'قدمت $current از $total';
  }

  @override
  String get onboardingProgressTitle => 'چند پرسش کوتاه مانده است';

  @override
  String get onboardingTitle => 'شروع کار';

  @override
  String get onboardingWeight => 'وزن شما چقدر است؟';

  @override
  String get onboardingWeightUnit => 'واحد وزن';

  @override
  String get profileAge => 'سن';

  @override
  String get profileChangePassword => 'تغییر گذرواژه';

  @override
  String get profileEdit => 'ویرایش اطلاعات';

  @override
  String get profileEditTitle => 'ویرایش پروفایل';

  @override
  String get profileEmail => 'ایمیل';

  @override
  String get profileEmptyBody =>
      'برای شروع، نام و چند اطلاعات پایه را وارد کنید.';

  @override
  String get profileEmptyTitle => 'پروفایلی تنظیم نشده';

  @override
  String get profileErrorAgeRange => 'سن باید بین ۰ تا ۱۳۰ سال باشد.';

  @override
  String get profileErrorGender => 'جنسیت انتخاب‌شده معتبر نیست.';

  @override
  String get profileErrorHeightRange => 'قد برای این واحد معتبر نیست.';

  @override
  String get profileErrorNameEmpty => 'نام نمی‌تواند خالی باشد.';

  @override
  String get profileErrorNameTooLong =>
      'نام نمی‌تواند بیش از ۱۲۰ کاراکتر باشد.';

  @override
  String get profileErrorNotANumber => 'لطفاً یک عدد وارد کنید.';

  @override
  String get profileErrorWeightRange => 'وزن برای این واحد معتبر نیست.';

  @override
  String get profileGender => 'جنسیت';

  @override
  String get profileHeight => 'قد';

  @override
  String get profileHeightUnit => 'واحد قد';

  @override
  String get profileLogoutBody => 'برای ادامه کار باید دوباره وارد شوید.';

  @override
  String get profileLogoutConfirm => 'خروج از حساب';

  @override
  String get profileLogoutTitle => 'از حساب خارج می‌شوید؟';

  @override
  String get profileName => 'نام';

  @override
  String get profileNotSet => 'تنظیم نشده';

  @override
  String get profilePhone => 'شماره موبایل';

  @override
  String get profileTitle => 'پروفایل';

  @override
  String get profileUpdated => 'آخرین به‌روزرسانی';

  @override
  String get profileWeight => 'وزن';

  @override
  String get profileWeightUnit => 'واحد وزن';

  @override
  String get progressLabel => 'میزان تکمیل';

  @override
  String get recordsAddFirst => 'ثبت اولین رکورد';

  @override
  String get recordsAddNew => 'ثبت رکورد';

  @override
  String get recordsAllMetrics => 'همه شاخص‌ها';

  @override
  String get recordsApply => 'اعمال';

  @override
  String get recordsDiastolic => 'فشار دیاستولیک';

  @override
  String get recordsEmptyBody => 'اولین رکورد خود را ثبت کنید.';

  @override
  String get recordsEmptyTitle => 'هنوز رکوردی ثبت نشده';

  @override
  String get recordsErrorBadRange => 'زمان پایان باید بعد از شروع باشد';

  @override
  String get recordsErrorInvalidNumber => 'یک عدد معتبر وارد کنید.';

  @override
  String get recordsErrorNeedsValue => 'دست‌کم یک مقدار وارد کنید.';

  @override
  String get recordsErrorRequired => 'این قسمت را پر کنید.';

  @override
  String get recordsErrorSaveFailed => 'ذخیره ناموفق بود.';

  @override
  String get recordsErrorTooLong => 'متن بیش از حد طولانی است.';

  @override
  String get recordsFilter => 'پالایش';

  @override
  String get recordsImplausibleHint =>
      'این مقدار غیرعادی به نظر می‌رسد؛ در صورت اطمینان ذخیره کنید.';

  @override
  String get recordsMetric => 'شاخص';

  @override
  String get recordsNew => 'ثبت رکورد جدید';

  @override
  String get recordsNote => 'یادداشت';

  @override
  String get recordsNoteHint => 'توضیح کوتاه';

  @override
  String get recordsPickDate => 'تاریخ';

  @override
  String get recordsPickTime => 'ساعت';

  @override
  String get recordsSave => 'ذخیره رکورد';

  @override
  String get recordsSystolic => 'فشار سیستولیک';

  @override
  String get recordsTitle => 'سوابق سلامت';

  @override
  String get recordsUnit => 'واحد';

  @override
  String get recordsValue => 'مقدار';

  @override
  String get recordsViewAll => 'مشاهده سوابق';

  @override
  String get routeNotFoundBody =>
      'شاید نشانی عوض شده باشد. از خانه دوباره شروع کنیم.';

  @override
  String get routeNotFoundTitle => 'این صفحه پیدا نشد';

  @override
  String get serverCheckBody =>
      'وضعیت سرور و آمادگی پایگاه داده را بررسی می‌کند. این صفحه فقط برای توسعه است.';

  @override
  String get serverCheckFailed => 'ناموفق';

  @override
  String get serverCheckHealth => 'وضعیت سرور';

  @override
  String serverCheckLatency(String ms) {
    return 'زمان پاسخ: $ms میلی‌ثانیه';
  }

  @override
  String get serverCheckNotRun => 'اجرا نشده';

  @override
  String get serverCheckOk => 'سالم';

  @override
  String get serverCheckReady => 'آمادگی';

  @override
  String serverCheckRequestId(String id) {
    return 'شناسه درخواست: $id';
  }

  @override
  String get serverCheckRun => 'بررسی اتصال';

  @override
  String get serverCheckTitle => 'بررسی اتصال به سرور';

  @override
  String get sleepDurationLabel => 'مدت خواب';

  @override
  String get sleepEndLabel => 'پایان خواب';

  @override
  String get sleepStartLabel => 'شروع خواب';

  @override
  String get statusAi => 'هوش مصنوعی';

  @override
  String get statusFailed => 'نیازمند بررسی';

  @override
  String get statusPaused => 'متوقف';

  @override
  String get statusPending => 'در انتظار';

  @override
  String get statusSynced => 'همگام‌سازی‌شده';

  @override
  String get syncAllSynced => 'همه رکوردها همگام شده‌اند.';

  @override
  String get syncCardTitle => 'همگام‌سازی';

  @override
  String get syncDevice => 'دستگاه';

  @override
  String get syncDeviceConnected => 'متصل';

  @override
  String syncDevicePill(String name) {
    return 'دستگاه: $name';
  }

  @override
  String get syncDeviceStatus => 'وضعیت دستگاه';

  @override
  String get syncDeviceStatusError => 'خطا';

  @override
  String get syncDeviceStatusStale => 'مکرّر';

  @override
  String get syncDeviceStatusSynced => 'همگام‌شده';

  @override
  String get syncDeviceStatusUnknown => 'ناشناخته';

  @override
  String get syncDownloading => 'در حال دریافت به‌روزرسانی‌ها…';

  @override
  String get syncLastSync => 'آخرین همگام‌سازی';

  @override
  String get syncLastUpload => 'آخرین ارسال';

  @override
  String get syncNeverSynced => 'هیچ‌وقت همگام‌نشده';

  @override
  String get syncNoDevice => 'دستگاه‌ای ثبت‌نکرده';

  @override
  String get syncNow => 'همگام‌سازی';

  @override
  String get syncOffline => 'دستگاه آفلاین است؛ رکوردها فعلا محلی می‌مانند.';

  @override
  String get syncPending => 'در انتظار';

  @override
  String syncPendingRecords(String n) {
    return 'رکورد در انتظار ($n)';
  }

  @override
  String get syncRejectDuplicate => 'این رکورد قبلا ثبت شده است.';

  @override
  String get syncRejected => 'رد شده';

  @override
  String syncRejectedRecords(String n) {
    return 'رکورد رد شده ($n)';
  }

  @override
  String get syncRejectInvalidMetric => 'قالب شاخص پذیرفته نشد.';

  @override
  String get syncRejectInvalidValue => 'مقدار رکورد پذیرفته نشد.';

  @override
  String get syncRejectOutOfOrder => 'ترتیب رکورد پذیرفته نشد.';

  @override
  String get syncRejectStorageError =>
      'رکورد فعلا ذخیره نشد؛ در تلاش بعدی دوباره ارسال می‌شود.';

  @override
  String get syncRejectUnknown => 'رکورد پذیرفته نشد.';

  @override
  String get syncRejectUnknownSource => 'منبع رکورد شناخته نشد.';

  @override
  String get syncSignedOut => 'برای همگام‌سازی وارد شوید.';

  @override
  String get syncSyncCompleted => 'همگام‌سازی به پایان رسید';

  @override
  String get syncSyncError => 'مشکلی در همگام‌سازی پیش آمد';

  @override
  String get syncSyncErrorBody =>
      'درخواست همگام‌سازی ناموفق بود؛ دوباره تلاش کنید.';

  @override
  String get syncSyncErrorRetry => 'دوباره همگام‌سازی';

  @override
  String get syncSyncing => 'در حال همگام‌سازی…';

  @override
  String get syncSyncNow => 'همگام‌سازی اکنون';

  @override
  String get syncSyncStepDownload => 'در حال دریافت…';

  @override
  String get syncSyncStepRegister => 'یکجه‌سازی دستگاه…';

  @override
  String get syncSyncStepUpload => 'در حال ارسال…';

  @override
  String get syncUploadAccepted => 'پذیرفته';

  @override
  String get syncUploadDuplicates => 'تکراری';

  @override
  String get syncUploadFailed => 'ناموفق';

  @override
  String get syncUploading => 'در حال ارسال رکوردها…';

  @override
  String get syncUploadRejected => 'رد شده';

  @override
  String get syncUploadRetryable => 'قابل امتحان مجدد';

  @override
  String get themeToggleTooltip => 'تغییر تم';

  @override
  String timeAgoHours(String n) {
    return '$n ساعت پیش';
  }

  @override
  String timeAgoMinutes(String n) {
    return '$n دقیقه پیش';
  }

  @override
  String get timeJustNow => 'همین حالا';

  @override
  String connectedSettingsDone(String count) {
    return '$count مورد با موفقیت همگام‌سازی شد.';
  }

  @override
  String get disclaimer =>
      'این گزارش صرفاً برای اطلاع‌رسانی است و جایگزین تشخیص پزشکی نیست.';

  @override
  String get reportPeriodWeekly => 'هفتگی';

  @override
  String get reportPeriodMonthly => 'ماهانه';

  @override
  String get reportPeriodYearly => 'سالانه';

  @override
  String get reportDisclaimer =>
      'این گزارش صرفاً برای اطلاع‌رسانی است و جایگزین تشخیص پزشکی نیست.';

  @override
  String get reportPeriodPrevious => 'دورهٔ قبلی';

  @override
  String reportPeriodRange(String start, String end) {
    return '$start تا $end';
  }

  @override
  String get reportPeriodNext => 'دورهٔ بعدی';

  @override
  String get statusNormal => 'عادی';

  @override
  String get statusAttention => 'نیازمند توجه';

  @override
  String get statusOutOfRange => 'خارج از محدوده';

  @override
  String get reportNoData => 'دادهٔ کافی در دسترس نیست.';

  @override
  String get reportEmptyState => 'در این بازه داده‌ای ثبت نشده است.';

  @override
  String get reportLoading => 'در حال بارگذاری...';

  @override
  String get reportError => 'بارگذاری گزارش با خطا روبه‌رو شد.';

  @override
  String get reportErrorRetry => 'تلاش دوباره';

  @override
  String get profileLoadErrorTitle => 'بارگذاری نمایه ناموفق بود.';

  @override
  String get profileLoadErrorBody => 'لطفاً بعداً دوباره تلاش کنید.';

  @override
  String get profileLoadErrorRetry => 'تلاش دوباره';

  @override
  String get homeGreetingMorning => 'صبح بخیر';

  @override
  String get homeGreetingAfternoon => 'عصر بخیر';

  @override
  String get homeGreetingEvening => 'شب بخیر';

  @override
  String get homeGreetingNight => 'شب بخیر';

  @override
  String get homeSubtitle => 'آخرین مقیاس‌ها را مشاهده کنید';

  @override
  String get homeNotificationsUnavailable => 'اعلان‌ها هنوز در دسترس نیستند.';

  @override
  String get homeAskAi => 'از هوش مصنوعی بپرس';

  @override
  String get homeAiQuestion => 'سوالی درباره داده‌هایتان بپرسید.';

  @override
  String get homeTodayHeading => 'امروز در یک نگاه';

  @override
  String homeTodaySummary(String count) {
    return '$count رکورد امروز ثبت شده است.';
  }

  @override
  String get homeTodayError => 'بارگذاری داده‌های امروز انجام نشد.';

  @override
  String get homeTodayEmpty => 'هنوز داده‌ای برای امروز ثبت نشده است.';

  @override
  String get homeRecordManual => 'ثبت دستی';

  @override
  String get homeRecordDevice => 'ثبت‌شده از دستگاه';

  @override
  String get homeRecordNoValue => 'بدون مقدار';

  @override
  String get profileImageChoose => 'انتخاب تصویر نمایه';

  @override
  String get profileImageRemove => 'حذف تصویر';

  @override
  String get profileImagePickError => 'انتخاب تصویر ممکن نشد.';

  @override
  String get profileImagePreview => 'پیش‌نمایش تصویر';

  @override
  String get profileImageSaved => 'تصویر نمایه ذخیره شد.';

  @override
  String get profileImageSaveError => 'ذخیره تصویر ممکن نشد.';

  @override
  String get profileImageRemoveConfirm =>
      'آیا تصویر نمایه از این دستگاه حذف شود؟';

  @override
  String get profileImageRemoved => 'تصویر نمایه حذف شد.';

  @override
  String get profileImageRemoveError => 'حذف تصویر نمایه ممکن نشد.';

  @override
  String get profileImageLoadError => 'بارگذاری تصویر نمایه ممکن نشد.';

  @override
  String get profileImageCleanupError => 'پاک‌سازی تصویر قبلی ممکن نشد.';

  @override
  String get profileImageLocalOnly => 'تصویر فقط روی این دستگاه ذخیره می‌شود.';
}
