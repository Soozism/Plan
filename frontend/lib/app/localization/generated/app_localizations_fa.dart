// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Persian (`fa`).
class AppLocalizationsFa extends AppLocalizations {
  AppLocalizationsFa([String locale = 'fa']) : super(locale);

  @override
  String get appName => 'پرسونال او‌اس';

  @override
  String get navOverview => 'نمای کلی';

  @override
  String get navPlanner => 'برنامه‌ریز';

  @override
  String get navMyDay => 'روز من';

  @override
  String get navCalendar => 'تقویم';

  @override
  String get navTasks => 'کارها';

  @override
  String get navInbox => 'صندوق ورودی';

  @override
  String get navProjects => 'پروژه‌ها';

  @override
  String get navPeople => 'افراد';

  @override
  String get navFinance => 'امور مالی';

  @override
  String get navAi => 'دستیار هوش مصنوعی';

  @override
  String get navInsights => 'بینش‌ها و گزارش‌ها';

  @override
  String get navSettings => 'تنظیمات';

  @override
  String get searchPlaceholder => 'جستجو در همه‌چیز…';

  @override
  String get quickCapture => 'ثبت سریع';

  @override
  String get notifications => 'اعلان‌ها';

  @override
  String get accountMenu => 'حساب کاربری';

  @override
  String get signOut => 'خروج';

  @override
  String get expandSidebar => 'باز کردن نوار کناری';

  @override
  String get collapseSidebar => 'جمع کردن نوار کناری';

  @override
  String get openNavigation => 'باز کردن منو';

  @override
  String get loginTitle => 'خوش آمدید';

  @override
  String get loginSubtitle => 'به پرسونال او‌اس خود وارد شوید.';

  @override
  String get emailLabel => 'ایمیل';

  @override
  String get passwordLabel => 'گذرواژه';

  @override
  String get signIn => 'ورود';

  @override
  String get signingIn => 'در حال ورود…';

  @override
  String get forgotPassword => 'گذرواژه را فراموش کرده‌اید؟';

  @override
  String get noAccount => 'حساب ندارید؟';

  @override
  String get createAccount => 'ساخت حساب';

  @override
  String get registerTitle => 'ساخت حساب کاربری';

  @override
  String get registerSubtitle => 'یک مالک، یک فضای کاری.';

  @override
  String get firstNameLabel => 'نام';

  @override
  String get lastNameLabel => 'نام خانوادگی';

  @override
  String get confirmPasswordLabel => 'تکرار گذرواژه';

  @override
  String get registerCta => 'ساخت حساب';

  @override
  String get haveAccount => 'قبلاً حساب دارید؟';

  @override
  String get signInInstead => 'ورود';

  @override
  String get registerCheckEmailTitle => 'ایمیل خود را بررسی کنید';

  @override
  String registerCheckEmailBody(String email) {
    return 'پیوند تأیید به $email ارسال شد. آن را باز کنید و سپس وارد شوید.';
  }

  @override
  String get verifyEmailTitle => 'در حال تأیید ایمیل';

  @override
  String get verifyEmailSuccess =>
      'ایمیل شما تأیید شد. اکنون می‌توانید وارد شوید.';

  @override
  String get verifyEmailFailed => 'این پیوند تأیید نامعتبر یا منقضی شده است.';

  @override
  String get resetPasswordTitle => 'بازیابی گذرواژه';

  @override
  String get resetPasswordSubtitle =>
      'ایمیل خود را وارد کنید تا پیوند بازیابی ارسال شود.';

  @override
  String get sendResetLink => 'ارسال پیوند بازیابی';

  @override
  String get resetSent =>
      'اگر این ایمیل وجود داشته باشد، پیوند بازیابی ارسال شده است.';

  @override
  String get newPasswordLabel => 'گذرواژه جدید';

  @override
  String get resetPasswordCta => 'تنظیم گذرواژه جدید';

  @override
  String get passwordResetDone =>
      'گذرواژه به‌روز شد. با گذرواژه جدید وارد شوید.';

  @override
  String get backToSignIn => 'بازگشت به ورود';

  @override
  String get retry => 'تلاش دوباره';

  @override
  String get cancel => 'انصراف';

  @override
  String get save => 'ذخیره';

  @override
  String get close => 'بستن';

  @override
  String get loading => 'در حال بارگذاری…';

  @override
  String get comingSoon => 'این بخش هنوز در این نسخه متصل نشده است.';

  @override
  String get backToOverview => 'بازگشت به نمای کلی';

  @override
  String get errorNetworkUnavailable =>
      'به نظر می‌رسد اتصال اینترنت ندارید. اتصال را بررسی کنید و دوباره تلاش کنید.';

  @override
  String get errorTimeout => 'پاسخ سرور بیش از حد طول کشید.';

  @override
  String get errorSessionExpired =>
      'نشست شما منقضی شد. لطفاً دوباره وارد شوید.';

  @override
  String get errorUnauthorized => 'برای ادامه وارد شوید.';

  @override
  String get errorForbidden => 'به این بخش دسترسی ندارید.';

  @override
  String get errorNotFound => 'موردی پیدا نشد.';

  @override
  String get errorValidationFailed => 'لطفاً فیلدهای مشخص‌شده را اصلاح کنید.';

  @override
  String get errorConflict =>
      'این عمل با وضعیت فعلی تداخل دارد. صفحه را تازه کنید.';

  @override
  String get errorRateLimited =>
      'تلاش‌های زیاد. کمی صبر کنید و دوباره امتحان کنید.';

  @override
  String get errorServer => 'خطایی در سمت سرور رخ داد. دوباره تلاش کنید.';

  @override
  String get errorBusinessRule => 'این عمل مجاز نیست.';

  @override
  String get errorBackendUnavailable =>
      'این قابلیت هنوز روی سرور پیاده‌سازی نشده است.';

  @override
  String get errorUnexpected => 'خطای غیرمنتظره‌ای رخ داد.';

  @override
  String get validationEmailRequired => 'ایمیل خود را وارد کنید.';

  @override
  String get validationEmailInvalid => 'ایمیل معتبر وارد کنید.';

  @override
  String get validationPasswordRequired => 'گذرواژه خود را وارد کنید.';

  @override
  String get validationPasswordShort => 'حداقل ۸ کاراکتر استفاده کنید.';

  @override
  String get validationPasswordMismatch => 'گذرواژه‌ها یکسان نیستند.';

  @override
  String get overviewTitle => 'نمای کلی';

  @override
  String get overviewSubtitle => 'روز شما در یک نگاه.';

  @override
  String get overviewGreetingMorning => 'صبح بخیر';

  @override
  String get overviewGreetingAfternoon => 'ظهر بخیر';

  @override
  String get overviewGreetingEvening => 'شب بخیر';

  @override
  String get overviewTodayTasks => 'کارهای امروز';

  @override
  String get overviewUpcoming => 'پیش رو';

  @override
  String get overviewBackendNotice =>
      'برخی ابزارک‌های نمای کلی منتظر نقاط انتهایی بک‌اند هستند که هنوز پیاده‌سازی نشده‌اند.';

  @override
  String get overviewEmptyTitle => 'امروز برنامه‌ای ندارید';

  @override
  String get overviewEmptyBody =>
      'وقتی کار یا رویدادی اضافه کنید اینجا نمایش داده می‌شود.';

  @override
  String get delete => 'حذف';

  @override
  String get calendarNewEvent => 'رویداد جدید';

  @override
  String get calendarNewBlock => 'بلوک زمانی جدید';

  @override
  String get calendarEditEvent => 'ویرایش رویداد';

  @override
  String get calendarEditBlock => 'ویرایش بلوک زمانی';

  @override
  String get calendarDay => 'روز';

  @override
  String get calendarWeek => 'هفته';

  @override
  String get calendarMonth => 'ماه';

  @override
  String get calendarToday => 'امروز';

  @override
  String get calendarPrev => 'قبلی';

  @override
  String get calendarNext => 'بعدی';

  @override
  String get calendarNoItems => 'موردی نیست';

  @override
  String get calendarEvents => 'رویداد';

  @override
  String get calendarBlocks => 'بلوک';

  @override
  String get calendarTimeBlock => 'بلوک زمانی';

  @override
  String get calendarAllDay => 'تمام روز';

  @override
  String get calendarEventTitle => 'عنوان';

  @override
  String get calendarDescription => 'توضیح';

  @override
  String get calendarLocation => 'مکان';

  @override
  String get calendarEventType => 'نوع رویداد';

  @override
  String get calendarStart => 'شروع';

  @override
  String get calendarEnd => 'پایان';

  @override
  String get calendarPickTime => 'انتخاب تاریخ/زمان';

  @override
  String get calendarCreate => 'ایجاد';

  @override
  String get calendarCompleted => 'تکمیل‌شده';

  @override
  String get calendarTaskId => 'شناسه کار (اختیاری)';

  @override
  String get calendarTaskIdHint =>
      'برای اتصال این بلوک، شناسه کار را وارد کنید';

  @override
  String get calendarDeleteEventTitle => 'رویداد حذف شود؟';

  @override
  String calendarDeleteEventBody(String title) {
    return '«$title» برای همیشه حذف می‌شود.';
  }

  @override
  String get calendarDeleteBlockTitle => 'بلوک زمانی حذف شود؟';

  @override
  String calendarDeleteBlockBody(String title) {
    return '«$title» برای همیشه حذف می‌شود.';
  }

  @override
  String get calendarEventDeleted => 'رویداد حذف شد';

  @override
  String get calendarBlockDeleted => 'بلوک زمانی حذف شد';

  @override
  String get calendarEndAfterStart => 'پایان باید بعد از شروع باشد.';

  @override
  String get eventTypePersonal => 'شخصی';

  @override
  String get eventTypeWork => 'کاری';

  @override
  String get eventTypeMeeting => 'جلسه';

  @override
  String get eventTypeDeadline => 'ددلاین';

  @override
  String get eventTypeReminder => 'یادآوری';

  @override
  String get eventTypeBlocked => 'مسدود';

  @override
  String get eventTypeOther => 'سایر';

  @override
  String get inboxSubtitle => 'الان ثبت کن، بعداً پردازش کن.';

  @override
  String get inboxNewTask => 'کار جدید در ورودی';

  @override
  String get inboxEmptyTitle => 'ورودی خالی است';

  @override
  String get inboxEmptyBody =>
      'کارهایی که با وضعیت ورودی ثبت شوند اینجا برای پردازش نمایش داده می‌شوند.';

  @override
  String get inboxMoveToTodo => 'برای انجام';

  @override
  String get inboxMoveToInProgress => 'شروع';

  @override
  String get inboxMoveToDone => 'انجام شد';

  @override
  String get projectsSubtitle =>
      'پروژه‌ها را برنامه‌ریزی و پیگیری کنید؛ گره‌ها و نقاط عطف.';

  @override
  String get projectsNew => 'پروژه جدید';

  @override
  String get projectsCreate => 'ایجاد پروژه';

  @override
  String get projectsSearchHint => 'جستجوی پروژه‌ها…';

  @override
  String get projectsAllStatuses => 'همه وضعیت‌ها';

  @override
  String get projectsEmptyTitle => 'هنوز پروژه‌ای ندارید';

  @override
  String get projectsEmptyBody =>
      'اولین پروژه خود را بسازید و کار را به گره‌ها و نقاط عطف تقسیم کنید.';

  @override
  String get projectsEmptyFilteredTitle => 'پروژه‌ای با این فیلترها یافت نشد';

  @override
  String get projectsEmptyFilteredBody =>
      'جستجو یا وضعیت دیگری را امتحان کنید.';

  @override
  String get projectsClearFilters => 'پاک کردن فیلترها';

  @override
  String get projectsDeleted => 'پروژه حذف شد';

  @override
  String get projectsDeleteTitle => 'حذف پروژه؟';

  @override
  String projectsDeleteBody(String title) {
    return '«$title» همراه با گره‌ها و نقاط عطفش برای همیشه حذف می‌شود.';
  }

  @override
  String get projectCreated => 'پروژه ایجاد شد';

  @override
  String get projectSaved => 'پروژه ذخیره شد';

  @override
  String get projectEdit => 'ویرایش پروژه';

  @override
  String get projectTitleLabel => 'عنوان';

  @override
  String get projectDescriptionLabel => 'توضیحات';

  @override
  String get projectStatusLabel => 'وضعیت';

  @override
  String get projectPriorityLabel => 'اولویت';

  @override
  String get projectStartDate => 'تاریخ شروع';

  @override
  String get projectTargetDate => 'تاریخ هدف';

  @override
  String get projectNoDate => 'بدون تاریخ';

  @override
  String get projectClearDate => 'پاک کردن تاریخ';

  @override
  String get projectCompleteAction => 'تکمیل';

  @override
  String get projectCancelAction => 'لغو پروژه';

  @override
  String get projectCompleteTitle => 'تکمیل پروژه؟';

  @override
  String projectCompleteBody(String title) {
    return '«$title» به عنوان تکمیل‌شده علامت می‌خورد.';
  }

  @override
  String get projectCancelTitle => 'لغو پروژه؟';

  @override
  String projectCancelBody(String title) {
    return '«$title» به عنوان لغوشده علامت می‌خورد.';
  }

  @override
  String get projectCompleted => 'پروژه تکمیل شد';

  @override
  String get projectCancelled => 'پروژه لغو شد';

  @override
  String get projectBack => 'بازگشت به پروژه‌ها';

  @override
  String get projectActions => 'عملیات پروژه';

  @override
  String get projectProgressTitle => 'پیشرفت';

  @override
  String get projectOverallProgress => 'پیشرفت کلی';

  @override
  String projectProgressNodes(int done, int total) {
    return '$done از $total گره انجام شده';
  }

  @override
  String projectProgressMilestones(int done, int total) {
    return '$done از $total نقطه عطف انجام شده';
  }

  @override
  String get projectNodesTitle => 'گره‌ها';

  @override
  String get projectMilestonesTitle => 'نقاط عطف';

  @override
  String get projectAddNode => 'افزودن گره';

  @override
  String get projectAddChildNode => 'افزودن زیرگره';

  @override
  String get projectEditNode => 'ویرایش گره';

  @override
  String get projectNodeNameLabel => 'نام';

  @override
  String get projectNodeDescriptionLabel => 'توضیحات';

  @override
  String get projectNodeStageLabel => 'مرحله';

  @override
  String get projectNodeDeleteTitle => 'حذف گره؟';

  @override
  String projectNodeDeleteBody(String name) {
    return '«$name» و زیرگره‌هایش برای همیشه حذف می‌شوند.';
  }

  @override
  String get projectNodeDeleted => 'گره حذف شد';

  @override
  String get projectNodeSaved => 'گره ذخیره شد';

  @override
  String get projectNodeDeactivate => 'غیرفعال کردن';

  @override
  String get projectNodeActivate => 'فعال کردن';

  @override
  String get projectNodeActions => 'عملیات گره';

  @override
  String projectNodeCount(int count) {
    return '$count گره';
  }

  @override
  String projectMilestoneCount(int count) {
    return '$count نقطه عطف';
  }

  @override
  String get projectInactive => 'غیرفعال';

  @override
  String get projectExpand => 'باز کردن';

  @override
  String get projectCollapse => 'بستن';

  @override
  String get projectNodesEmpty => 'هنوز گره‌ای نیست';

  @override
  String get projectNodesEmptyBody =>
      'برای تقسیم پروژه به بخش‌ها، گره اضافه کنید.';

  @override
  String get projectStatusIdea => 'ایده';

  @override
  String get projectStatusResearch => 'پژوهش';

  @override
  String get projectStatusPlanning => 'برنامه‌ریزی';

  @override
  String get projectStatusInProgress => 'در حال انجام';

  @override
  String get projectStatusTesting => 'آزمون';

  @override
  String get projectStatusCompleted => 'تکمیل‌شده';

  @override
  String get projectStatusOnHold => 'معلق';

  @override
  String get projectStatusCancelled => 'لغوشده';

  @override
  String get projectPriorityLow => 'کم';

  @override
  String get projectPriorityMedium => 'متوسط';

  @override
  String get projectPriorityHigh => 'زیاد';

  @override
  String get projectPriorityUrgent => 'فوری';

  @override
  String get milestoneStatusNotStarted => 'شروع‌نشده';

  @override
  String get milestoneStatusInProgress => 'در حال انجام';

  @override
  String get milestoneStatusCompleted => 'تکمیل‌شده';

  @override
  String get milestoneStatusOverdue => 'عقب‌افتاده';

  @override
  String get milestoneStatusCancelled => 'لغوشده';

  @override
  String get workflowStageBacklog => 'انبار کار';

  @override
  String get workflowStageTodo => 'برای انجام';

  @override
  String get workflowStageInProgress => 'در حال انجام';

  @override
  String get workflowStageReview => 'بازبینی';

  @override
  String get workflowStageDone => 'انجام‌شده';

  @override
  String get projectAddMilestone => 'افزودن نقطه عطف';

  @override
  String get projectEditMilestone => 'ویرایش نقطه عطف';

  @override
  String get projectMilestoneTitleLabel => 'عنوان';

  @override
  String get projectMilestoneDueLabel => 'تاریخ سررسید';

  @override
  String get projectMilestoneStatusLabel => 'وضعیت';

  @override
  String get projectMilestoneDeleteTitle => 'حذف نقطه عطف؟';

  @override
  String projectMilestoneDeleteBody(String title) {
    return '«$title» برای همیشه حذف می‌شود.';
  }

  @override
  String get projectMilestoneDeleted => 'نقطه عطف حذف شد';

  @override
  String get projectMilestoneSaved => 'نقطه عطف ذخیره شد';

  @override
  String get projectMilestoneCompleted => 'نقطه عطف تکمیل شد';

  @override
  String get projectMilestoneCancelled => 'نقطه عطف لغو شد';

  @override
  String get projectMilestoneCompleteAction => 'تکمیل';

  @override
  String get projectMilestoneCancelAction => 'لغو نقطه عطف';

  @override
  String get projectMilestoneActions => 'عملیات نقطه عطف';

  @override
  String get projectMilestonesEmpty => 'هنوز نقطه عطفی نیست';

  @override
  String get projectMilestonesEmptyBody =>
      'برای پیگیری پروژه، نقاط عطف زمان‌دار اضافه کنید.';

  @override
  String get peopleSubtitle =>
      'مخاطبان، گروه‌ها، دسترس‌پذیری و تاریخچه تعامل‌ها.';

  @override
  String get peopleNew => 'مخاطب جدید';

  @override
  String get peopleCreate => 'ایجاد مخاطب';

  @override
  String get peopleEdit => 'ویرایش مخاطب';

  @override
  String get peopleSearchHint => 'جستجوی مخاطبان';

  @override
  String get peopleFilterTooltip => 'فیلتر مخاطبان';

  @override
  String get peopleFilterAll => 'همه مخاطبان';

  @override
  String get peopleFilterFavorites => 'موردعلاقه‌ها';

  @override
  String get peopleFilterArchived => 'بایگانی‌شده';

  @override
  String get peopleClearFilters => 'پاک‌کردن فیلترها';

  @override
  String get peopleUnnamed => 'مخاطب بدون نام';

  @override
  String get peopleActions => 'اقدامات مخاطب';

  @override
  String get peopleArchiveAction => 'بایگانی';

  @override
  String get peopleUnarchiveAction => 'خروج از بایگانی';

  @override
  String get peopleArchivedBadge => 'بایگانی‌شده';

  @override
  String get peopleArchivedToast => 'مخاطب بایگانی شد';

  @override
  String get peopleUnarchivedToast => 'مخاطب از بایگانی خارج شد';

  @override
  String get peopleDeleted => 'مخاطب حذف شد';

  @override
  String get peopleCreated => 'مخاطب ایجاد شد';

  @override
  String get peopleSaved => 'مخاطب ذخیره شد';

  @override
  String get peopleDeleteTitle => 'حذف مخاطب؟';

  @override
  String peopleDeleteBody(String name) {
    return '$name و تمام تاریخچه او حذف شود؟ این کار قابل بازگشت نیست.';
  }

  @override
  String get peopleFirstNameLabel => 'نام';

  @override
  String get peopleLastNameLabel => 'نام خانوادگی';

  @override
  String get peopleEmailLabel => 'ایمیل';

  @override
  String get peoplePhoneLabel => 'تلفن';

  @override
  String get peopleAddressLabel => 'نشانی';

  @override
  String get peopleBirthdayLabel => 'تاریخ تولد';

  @override
  String get peopleTimezoneLabel => 'منطقه زمانی';

  @override
  String get peopleRelationshipLabel => 'نسبت';

  @override
  String get peopleDescriptionLabel => 'توضیحات';

  @override
  String get peopleNotesLabel => 'یادداشت‌ها';

  @override
  String get peopleFavoriteLabel => 'موردعلاقه';

  @override
  String get peopleFirstNameRequired => 'نام الزامی است';

  @override
  String get peopleLastNameRequired => 'نام خانوادگی الزامی است';

  @override
  String get peopleFavoriteTooltip => 'افزودن به موردعلاقه‌ها';

  @override
  String get peopleUnfavoriteTooltip => 'حذف از موردعلاقه‌ها';

  @override
  String get peopleBack => 'بازگشت به مخاطبان';

  @override
  String get peopleOverviewTitle => 'نمای کلی';

  @override
  String get peopleOverviewEmptyTitle => 'هنوز جزئیاتی نیست';

  @override
  String get peopleOverviewEmptyBody =>
      'این مخاطب را ویرایش کنید تا جزئیات تماس و یادداشت‌ها اضافه شوند.';

  @override
  String get peopleEmptyTitle => 'هنوز مخاطبی نیست';

  @override
  String get peopleEmptyBody =>
      'افرادی را که با آن‌ها تعامل دارید اضافه کنید تا زمینه، رویدادها و پیگیری‌ها را ثبت کنید.';

  @override
  String get peopleEmptyFilteredTitle => 'مخاطب مطابقی یافت نشد';

  @override
  String get peopleEmptyFilteredBody => 'جستجو یا فیلتر دیگری را امتحان کنید.';

  @override
  String get peopleInteractionsTitle => 'تعامل‌ها';

  @override
  String get peopleInteractionsEmpty => 'هنوز تعاملی ثبت نشده';

  @override
  String get peopleInteractionsEmptyBody =>
      'برای ساخت تاریخچه، تماس‌ها، جلسات و یادداشت‌ها را ثبت کنید.';

  @override
  String get peopleAddInteraction => 'افزودن تعامل';

  @override
  String get peopleEditInteraction => 'ویرایش تعامل';

  @override
  String get peopleInteractionTitleLabel => 'عنوان';

  @override
  String get peopleInteractionTitleRequired => 'عنوان الزامی است';

  @override
  String get peopleInteractionTypeLabel => 'نوع تعامل';

  @override
  String get peopleInteractionFollowUpLabel => 'تاریخ پیگیری';

  @override
  String get peopleInteractionFollowUpNotesLabel => 'یادداشت پیگیری';

  @override
  String get peopleInteractionOccurredLabel => 'زمان رخداد';

  @override
  String get peopleInteractionFollowUpDue => 'پیگیری سررسیدشده';

  @override
  String peopleInteractionFollowUpOn(String date) {
    return 'پیگیری در $date';
  }

  @override
  String get peopleInteractionAdded => 'تعامل اضافه شد';

  @override
  String get peopleInteractionSaved => 'تعامل ذخیره شد';

  @override
  String get peopleInteractionDeleted => 'تعامل حذف شد';

  @override
  String get peopleInteractionDeleteTitle => 'حذف تعامل؟';

  @override
  String peopleInteractionDeleteBody(String title) {
    return '«$title» حذف شود؟ این کار قابل بازگشت نیست.';
  }

  @override
  String get peopleInteractionTypeCall => 'تماس';

  @override
  String get peopleInteractionTypeMeeting => 'جلسه';

  @override
  String get peopleInteractionTypeMessage => 'پیام';

  @override
  String get peopleInteractionTypeNote => 'یادداشت';

  @override
  String get peopleInteractionTypeFollowUp => 'پیگیری';

  @override
  String get peopleInteractionTypeOther => 'سایر';

  @override
  String get peopleEventsTitle => 'رویدادها';

  @override
  String get peopleEventsEmpty => 'هنوز رویدادی نیست';

  @override
  String get peopleEventsEmptyBody =>
      'تاریخ‌ها و جلسات مهم این مخاطب را اضافه کنید.';

  @override
  String get peopleAddEvent => 'افزودن رویداد';

  @override
  String get peopleEventTitleLabel => 'عنوان';

  @override
  String get peopleEventTitleRequired => 'عنوان الزامی است';

  @override
  String get peopleEventTypeLabel => 'نوع رویداد';

  @override
  String get peopleEventStartLabel => 'شروع';

  @override
  String get peopleEventEndLabel => 'پایان';

  @override
  String get peopleEventEndAfterStart => 'پایان باید بعد از شروع باشد';

  @override
  String get peopleEventLocationLabel => 'مکان';

  @override
  String get peopleEventAllDay => 'تمام روز';

  @override
  String get peopleEventAdded => 'رویداد اضافه شد';

  @override
  String get peopleEventDeleted => 'رویداد حذف شد';

  @override
  String get peopleEventDeleteTitle => 'حذف رویداد؟';

  @override
  String peopleEventDeleteBody(String title) {
    return '«$title» حذف شود؟ این کار قابل بازگشت نیست.';
  }

  @override
  String get peopleEventTypeMeeting => 'جلسه';

  @override
  String get peopleEventTypeAppointment => 'قرار';

  @override
  String get peopleEventTypeWorkSchedule => 'برنامه کاری';

  @override
  String get peopleEventTypePersonalEvent => 'رویداد شخصی';

  @override
  String get peopleEventTypeHoliday => 'تعطیلات';

  @override
  String get peopleEventTypeOther => 'سایر';

  @override
  String get peopleAvailabilityTitle => 'دسترس‌پذیری';

  @override
  String get peopleAvailabilityEmpty => 'قاعده دسترس‌پذیری نیست';

  @override
  String get peopleAvailabilityEmptyBody =>
      'برای این مخاطب بازه‌های هفتگی آزاد یا مشغول اضافه کنید.';

  @override
  String get peopleAddAvailabilityRule => 'افزودن قاعده دسترس‌پذیری';

  @override
  String get peopleAvailabilityWeekdayLabel => 'روز هفته';

  @override
  String get peopleAvailabilityStartLabel => 'ساعت شروع';

  @override
  String get peopleAvailabilityEndLabel => 'ساعت پایان';

  @override
  String get peopleAvailabilityStartBeforeEnd =>
      'ساعت شروع باید قبل از پایان باشد';

  @override
  String get peopleAvailabilityTypeLabel => 'وضعیت دسترس‌پذیری';

  @override
  String get peopleAvailabilitySourceLabel => 'منبع';

  @override
  String peopleAvailabilityValidFrom(String date) {
    return 'معتبر از $date';
  }

  @override
  String peopleAvailabilityValidUntil(String date) {
    return 'معتبر تا $date';
  }

  @override
  String get peopleAvailabilityRuleAdded => 'قاعده دسترس‌پذیری اضافه شد';

  @override
  String get peopleAvailabilityRuleDeleted => 'قاعده دسترس‌پذیری حذف شد';

  @override
  String get peopleAvailabilityDeleteTitle => 'حذف قاعده دسترس‌پذیری؟';

  @override
  String get peopleAvailabilityDeleteBody =>
      'این قاعده دسترس‌پذیری هفتگی حذف شود؟';

  @override
  String get peopleAvailabilityFree => 'آزاد';

  @override
  String get peopleAvailabilityBusy => 'مشغول';

  @override
  String get peopleAvailabilityUnknown => 'نامشخص';

  @override
  String get peopleSourceConfirmed => 'تأییدشده';

  @override
  String get peopleSourceEstimated => 'تخمینی';

  @override
  String get peopleSourceAssumed => 'فرضی';

  @override
  String get peopleWeekdayMonday => 'دوشنبه';

  @override
  String get peopleWeekdayTuesday => 'سه‌شنبه';

  @override
  String get peopleWeekdayWednesday => 'چهارشنبه';

  @override
  String get peopleWeekdayThursday => 'پنجشنبه';

  @override
  String get peopleWeekdayFriday => 'جمعه';

  @override
  String get peopleWeekdaySaturday => 'شنبه';

  @override
  String get peopleWeekdaySunday => 'یکشنبه';

  @override
  String get peopleNoDate => 'بدون تاریخ';

  @override
  String get peopleClearDate => 'پاک‌کردن تاریخ';

  @override
  String get peopleRelationshipFamily => 'خانواده';

  @override
  String get peopleRelationshipFriend => 'دوست';

  @override
  String get peopleRelationshipColleague => 'همکار';

  @override
  String get peopleRelationshipClient => 'مشتری';

  @override
  String get peopleRelationshipVendor => 'فروشنده';

  @override
  String get peopleRelationshipOther => 'سایر';

  @override
  String get financeSubtitle => 'حساب‌ها، تراکنش‌ها، بودجه‌ها و گزارش‌ها';

  @override
  String get financeTabOverview => 'نمای کلی';

  @override
  String get financeTabAccounts => 'حساب‌ها';

  @override
  String get financeTabTransactions => 'تراکنش‌ها';

  @override
  String get financeTabBudgets => 'بودجه‌ها';

  @override
  String get financeTabReports => 'گزارش‌ها';

  @override
  String get financeAddTransaction => 'افزودن تراکنش';

  @override
  String get financeNewAccount => 'حساب جدید';

  @override
  String get financeNewBudget => 'بودجه جدید';

  @override
  String get financeNetWorthTitle => 'خالص دارایی';

  @override
  String get financeTotalAssets => 'کل دارایی‌ها';

  @override
  String get financeTotalLiabilities => 'کل بدهی‌ها';

  @override
  String get financeNetWorth => 'خالص دارایی';

  @override
  String financeAsOf(String date) {
    return 'تا $date';
  }

  @override
  String get financeCashFlowSummary => 'جریان نقدی این دوره';

  @override
  String get financeTotalIncome => 'کل درآمد';

  @override
  String get financeTotalExpenses => 'کل هزینه‌ها';

  @override
  String get financeNetCashFlow => 'جریان نقدی خالص';

  @override
  String get financeSpendingByCategory => 'هزینه به تفکیک دسته‌بندی';

  @override
  String get financeSpendingByCategoryTitle => 'هزینه به تفکیک دسته‌بندی';

  @override
  String get financeRecentTransactions => 'تراکنش‌های اخیر';

  @override
  String get financeViewAll => 'مشاهده همه';

  @override
  String get financeNoTransactions => 'هنوز تراکنشی ثبت نشده';

  @override
  String get financeNoTransactionsBody =>
      'اولین تراکنش خود را اضافه کنید تا اینجا نمایش داده شود.';

  @override
  String get financeNoSpending => 'داده‌ای از هزینه‌ها موجود نیست';

  @override
  String get financeNoSpendingBody => 'برای این بازه هزینه‌ای ثبت نشده است.';

  @override
  String get financeNoAccounts => 'هنوز حسابی ثبت نشده';

  @override
  String get financeNoAccountsBody =>
      'برای پیگیری موجودی، اولین حساب خود را ایجاد کنید.';

  @override
  String get financeNoBudgets => 'هنوز بودجه‌ای ثبت نشده';

  @override
  String get financeNoBudgetsBody =>
      'برای پیگیری سقف هزینه‌ها، اولین بودجه خود را ایجاد کنید.';

  @override
  String financeDateRange(String start, String end) {
    return '$start تا $end';
  }

  @override
  String financePercentValue(String value) {
    return '$value٪';
  }

  @override
  String get financeUnknown => '—';

  @override
  String get financeAccountName => 'نام حساب';

  @override
  String get financeAccountType => 'نوع حساب';

  @override
  String get financeCurrencyCode => 'کد ارز';

  @override
  String get financeInitialBalance => 'موجودی اولیه';

  @override
  String get financeInstitution => 'مؤسسه';

  @override
  String get financeDescription => 'توضیحات';

  @override
  String get financeFunctionalBalance => 'موجودی معادل';

  @override
  String get financeAccountCreated => 'حساب ایجاد شد';

  @override
  String get financeAccountSaved => 'حساب ذخیره شد';

  @override
  String get financeAccountDeleted => 'حساب حذف شد';

  @override
  String get financeDeleteAccountTitle => 'حذف حساب؟';

  @override
  String financeDeleteAccountBody(String name) {
    return '«$name» حذف شود؟ این عمل قابل بازگشت نیست.';
  }

  @override
  String get financeAccountTypeChecking => 'حساب جاری';

  @override
  String get financeAccountTypeSavings => 'پس‌انداز';

  @override
  String get financeAccountTypeCreditCard => 'کارت اعتباری';

  @override
  String get financeAccountTypeInvestment => 'سرمایه‌گذاری';

  @override
  String get financeAccountTypeLoan => 'وام';

  @override
  String get financeAccountTypeCash => 'نقدی';

  @override
  String get financeAccountTypeCrypto => 'رمزارز';

  @override
  String get financeAccountTypeOther => 'سایر';

  @override
  String get financeInactive => 'غیرفعال';

  @override
  String get financeEditAccount => 'ویرایش حساب';

  @override
  String get financeTransactionType => 'نوع تراکنش';

  @override
  String get financeAllTypes => 'همه انواع';

  @override
  String get financeTypeIncome => 'درآمد';

  @override
  String get financeTypeExpense => 'هزینه';

  @override
  String get financeTypeTransfer => 'انتقال';

  @override
  String get financeTypeOther => 'سایر';

  @override
  String get financeAllAccounts => 'همه حساب‌ها';

  @override
  String get financeAccount => 'حساب';

  @override
  String get financeFromAccount => 'از حساب';

  @override
  String get financeToAccount => 'به حساب';

  @override
  String get financeAmount => 'مبلغ';

  @override
  String get financeDate => 'تاریخ';

  @override
  String get financeCategory => 'دسته‌بندی';

  @override
  String get financePayee => 'دریافت‌کننده';

  @override
  String get financeNone => 'هیچ‌کدام';

  @override
  String get financeFee => 'کارمزد';

  @override
  String get financeTransactionCreated => 'تراکنش ایجاد شد';

  @override
  String get financeTransactionDeleted => 'تراکنش حذف شد';

  @override
  String get financeDeleteTransactionTitle => 'حذف تراکنش؟';

  @override
  String get financeDeleteTransactionBody =>
      'این تراکنش حذف شود؟ این عمل قابل بازگشت نیست.';

  @override
  String get financeReconciled => 'تطبیق‌شده';

  @override
  String get financeUnreconciled => 'تطبیق‌نشده';

  @override
  String get financeReconcileAction => 'علامت‌گذاری به‌عنوان تطبیق‌شده';

  @override
  String get financeUnreconcileAction => 'علامت‌گذاری به‌عنوان تطبیق‌نشده';

  @override
  String get financeTransactionReconciled => 'تراکنش تطبیق شد';

  @override
  String get financeTransactionUnreconciled => 'تطبیق تراکنش برداشته شد';

  @override
  String get financeNameRequired => 'نام الزامی است';

  @override
  String get financeAmountRequired => 'مبلغ الزامی است';

  @override
  String get financeAccountRequired => 'انتخاب حساب الزامی است';

  @override
  String get financeToAccountRequired => 'انتخاب حساب مقصد الزامی است';

  @override
  String get financeBudgetName => 'نام بودجه';

  @override
  String get financePeriod => 'دوره';

  @override
  String get financePeriodStart => 'شروع دوره';

  @override
  String get financePeriodEnd => 'پایان دوره';

  @override
  String get financeAlertThreshold => 'آستانه هشدار';

  @override
  String get financeAlertThresholdHint => 'مقداری بین 0 تا 1، مانند 0.80';

  @override
  String get financeRollover => 'انتقال مانده استفاده‌نشده';

  @override
  String get financeBudgetCreated => 'بودجه ایجاد شد';

  @override
  String get financeBudgetSaved => 'بودجه ذخیره شد';

  @override
  String get financeBudgetDeleted => 'بودجه حذف شد';

  @override
  String get financeDeleteBudgetTitle => 'حذف بودجه؟';

  @override
  String financeDeleteBudgetBody(String name) {
    return '«$name» حذف شود؟ این عمل قابل بازگشت نیست.';
  }

  @override
  String get financeSpent => 'هزینه‌شده';

  @override
  String get financeRemaining => 'باقیمانده';

  @override
  String get financePercentUsed => 'مصرف‌شده';

  @override
  String get financeOverBudget => 'فراتر از بودجه';

  @override
  String get financeNearLimit => 'نزدیک به سقف';

  @override
  String get financePerformanceUnavailable => 'عملکرد بودجه در دسترس نیست';

  @override
  String get financeBudgetPeriodWeekly => 'هفتگی';

  @override
  String get financeBudgetPeriodMonthly => 'ماهانه';

  @override
  String get financeBudgetPeriodQuarterly => 'سه‌ماهه';

  @override
  String get financeBudgetPeriodYearly => 'سالانه';

  @override
  String get financeBudgetPeriodCustom => 'سفارشی';

  @override
  String get financeEditBudget => 'ویرایش بودجه';

  @override
  String get financeReportRange => 'بازه گزارش';

  @override
  String get financeFromDate => 'از';

  @override
  String get financeToDate => 'تا';

  @override
  String get financeCashFlowTitle => 'جریان نقدی';

  @override
  String get financeIncome => 'درآمد';

  @override
  String get financeExpenses => 'هزینه‌ها';

  @override
  String get financeNet => 'خالص';

  @override
  String get financeNoCashFlow => 'داده‌ای برای این بازه موجود نیست';

  @override
  String financeTransactionCount(int count) {
    return '$count تراکنش';
  }

  @override
  String get financeTotal => 'مجموع';

  @override
  String get financeActions => 'عملیات';

  @override
  String get navGoals => 'اهداف';

  @override
  String get navHabits => 'عادت‌ها';

  @override
  String get goalStatusNotStarted => 'شروع‌نشده';

  @override
  String get goalStatusInProgress => 'در حال انجام';

  @override
  String get goalStatusCompleted => 'تکمیل‌شده';

  @override
  String get goalStatusOnHold => 'متوقف موقت';

  @override
  String get goalStatusCancelled => 'لغو‌شده';

  @override
  String get goalTypeLongTerm => 'بلندمدت';

  @override
  String get goalTypeShortTerm => 'کوتاه‌مدت';

  @override
  String get goalTypeObjective => 'هدف کلان';

  @override
  String get goalKeyResultTypeNumber => 'عدد';

  @override
  String get goalKeyResultTypePercentage => 'درصد';

  @override
  String get goalKeyResultTypeBoolean => 'بله / خیر';

  @override
  String get goalKeyResultTypeCurrency => 'مبلغ';

  @override
  String get goalKeyResultTypeDuration => 'مدت زمان';

  @override
  String get goalMilestoneStatusPending => 'در انتظار';

  @override
  String get goalMilestoneStatusInProgress => 'در حال انجام';

  @override
  String get goalMilestoneStatusCompleted => 'تکمیل‌شده';

  @override
  String get goalMilestoneStatusOverdue => 'عقب‌افتاده';

  @override
  String get goalsSubtitle =>
      'اهداف بلندمدت، نتایج کلیدی و نقاط عطف را پیگیری کنید.';

  @override
  String get goalsNew => 'هدف جدید';

  @override
  String get goalsEdit => 'ویرایش هدف';

  @override
  String get goalsEmptyTitle => 'هنوز هدفی ندارید';

  @override
  String get goalsEmptyBody =>
      'برای پیگیری نتایج و نتایج کلیدی، اولین هدف خود را بسازید.';

  @override
  String get goalsEmptyFilteredTitle => 'هدفی با این فیلترها پیدا نشد';

  @override
  String get goalsEmptyFilteredBody => 'وضعیت دیگری را امتحان کنید.';

  @override
  String get goalsAllStatuses => 'همه وضعیت‌ها';

  @override
  String get goalsBack => 'بازگشت به اهداف';

  @override
  String get goalsCreated => 'هدف ساخته شد';

  @override
  String get goalsSaved => 'هدف ذخیره شد';

  @override
  String get goalsDeleted => 'هدف حذف شد';

  @override
  String get goalsDeleteTitle => 'هدف حذف شود؟';

  @override
  String goalsDeleteBody(String title) {
    return '«$title» همراه با نتایج کلیدی و نقاط عطف آن برای همیشه حذف می‌شود.';
  }

  @override
  String get goalsTitleLabel => 'عنوان';

  @override
  String get goalsTypeLabel => 'نوع هدف';

  @override
  String get goalsDescriptionLabel => 'توضیحات';

  @override
  String get goalsStartDateLabel => 'تاریخ شروع';

  @override
  String get goalsTargetDateLabel => 'تاریخ هدف';

  @override
  String get goalsParentLabel => 'شناسه هدف والد (اختیاری)';

  @override
  String get goalsParentHint =>
      'برای زیرمجموعه کردن، شناسه هدف والد را بچسبانید';

  @override
  String get goalsTitleRequired => 'عنوان لازم است';

  @override
  String get goalsNoDate => 'بدون تاریخ';

  @override
  String get goalsClearDate => 'پاک کردن تاریخ';

  @override
  String get goalsProgressTitle => 'پیشرفت';

  @override
  String goalsProgressSummary(int completed, int total) {
    return '$completed از $total انجام شده';
  }

  @override
  String get goalsKeyResultsTitle => 'نتایج کلیدی';

  @override
  String get goalsKeyResultsEmpty => 'هنوز نتیجه کلیدی ندارید';

  @override
  String get goalsKeyResultsEmptyBody =>
      'نتایج کلیدی این هدف اینجا نمایش داده می‌شوند.';

  @override
  String get goalsKeyResultAdd => 'افزودن نتیجه کلیدی';

  @override
  String get goalsKeyResultEdit => 'ویرایش نتیجه کلیدی';

  @override
  String get goalsKeyResultTitleLabel => 'عنوان';

  @override
  String get goalsKeyResultDescriptionLabel => 'توضیحات';

  @override
  String get goalsKeyResultTypeLabel => 'نوع';

  @override
  String get goalsKeyResultTargetLabel => 'مقدار هدف';

  @override
  String get goalsKeyResultUnitLabel => 'واحد';

  @override
  String get goalsKeyResultWeightLabel => 'وزن';

  @override
  String get goalsKeyResultCreated => 'نتیجه کلیدی ساخته شد';

  @override
  String get goalsKeyResultSaved => 'نتیجه کلیدی ذخیره شد';

  @override
  String get goalsKeyResultDeleted => 'نتیجه کلیدی حذف شد';

  @override
  String get goalsKeyResultDeleteTitle => 'نتیجه کلیدی حذف شود؟';

  @override
  String goalsKeyResultDeleteBody(String title) {
    return '«$title» برای همیشه حذف می‌شود.';
  }

  @override
  String get goalsKeyResultProgressTitle => 'به‌روزرسانی مقدار فعلی';

  @override
  String get goalsKeyResultProgressLabel => 'مقدار فعلی';

  @override
  String get goalsKeyResultProgressUpdated => 'پیشرفت به‌روزرسانی شد';

  @override
  String get goalsKeyResultCurrent => 'فعلی';

  @override
  String get goalsKeyResultTarget => 'هدف';

  @override
  String get goalsMilestonesTitle => 'نقاط عطف';

  @override
  String get goalsMilestonesEmpty => 'هنوز نقطه عطفی ندارید';

  @override
  String get goalsMilestonesEmptyBody =>
      'نقاط عطف این هدف اینجا نمایش داده می‌شوند.';

  @override
  String get goalsMilestoneAdd => 'افزودن نقطه عطف';

  @override
  String get goalsMilestoneEdit => 'ویرایش نقطه عطف';

  @override
  String get goalsMilestoneTitleLabel => 'عنوان';

  @override
  String get goalsMilestoneDescriptionLabel => 'توضیحات';

  @override
  String get goalsMilestoneDueLabel => 'تاریخ سررسید';

  @override
  String get goalsMilestoneCreated => 'نقطه عطف ساخته شد';

  @override
  String get goalsMilestoneSaved => 'نقطه عطف ذخیره شد';

  @override
  String get goalsMilestoneDeleted => 'نقطه عطف حذف شد';

  @override
  String get goalsMilestoneCompleted => 'نقطه عطف تکمیل شد';

  @override
  String get goalsMilestoneCompleteAction => 'تکمیل';

  @override
  String get goalsMilestoneDeleteTitle => 'نقطه عطف حذف شود؟';

  @override
  String goalsMilestoneDeleteBody(String title) {
    return '«$title» برای همیشه حذف می‌شود.';
  }

  @override
  String get goalsStartAction => 'شروع';

  @override
  String get goalsCompleteAction => 'تکمیل';

  @override
  String get goalsPauseAction => 'توقف موقت';

  @override
  String get goalsCancelAction => 'لغو هدف';

  @override
  String get goalsStarted => 'هدف شروع شد';

  @override
  String get goalsCompleted => 'هدف تکمیل شد';

  @override
  String get goalsPaused => 'هدف متوقف شد';

  @override
  String get goalsCancelled => 'هدف لغو شد';

  @override
  String get goalsCompleteTitle => 'هدف تکمیل شود؟';

  @override
  String goalsCompleteBody(String title) {
    return '«$title» به عنوان تکمیل‌شده علامت می‌خورد.';
  }

  @override
  String get goalsCancelTitle => 'هدف لغو شود؟';

  @override
  String goalsCancelBody(String title) {
    return '«$title» به عنوان لغو‌شده علامت می‌خورد.';
  }

  @override
  String get goalsNumberRequired => 'یک عدد وارد کنید';

  @override
  String get goalsActions => 'عملیات هدف';

  @override
  String get habitsStatusActive => 'فعال';

  @override
  String get habitsStatusPaused => 'متوقف';

  @override
  String get habitsStatusCompleted => 'تکمیل‌شده';

  @override
  String get habitsStatusArchived => 'بایگانی‌شده';

  @override
  String get habitsScheduleDaily => 'روزانه';

  @override
  String get habitsScheduleWeekly => 'هفتگی';

  @override
  String get habitsScheduleMonthly => 'ماهانه';

  @override
  String get habitsScheduleCustom => 'سفارشی';

  @override
  String get habitsFrequencyDaily => 'روزانه';

  @override
  String get habitsFrequencyWeekly => 'هفتگی';

  @override
  String get habitsFrequencyMonthly => 'ماهانه';

  @override
  String get habitsFrequencyCustom => 'سفارشی';

  @override
  String get habitsGoalTypeStreak => 'زنجیره';

  @override
  String get habitsGoalTypeTargetCount => 'تعداد هدف';

  @override
  String get habitsGoalTypeConsistency => 'پیوستگی';

  @override
  String get habitsCompletionPending => 'در انتظار';

  @override
  String get habitsCompletionCompleted => 'انجام‌شده';

  @override
  String get habitsCompletionSkipped => 'رد‌شده';

  @override
  String get habitsCompletionFailed => 'از دست رفته';

  @override
  String get habitsWeekdayMon => 'دوشنبه';

  @override
  String get habitsWeekdayTue => 'سه‌شنبه';

  @override
  String get habitsWeekdayWed => 'چهارشنبه';

  @override
  String get habitsWeekdayThu => 'پنجشنبه';

  @override
  String get habitsWeekdayFri => 'جمعه';

  @override
  String get habitsWeekdaySat => 'شنبه';

  @override
  String get habitsWeekdaySun => 'یکشنبه';

  @override
  String habitsEveryDays(int count) {
    return 'هر $count روز';
  }

  @override
  String get habitsSubtitle =>
      'روتین‌ها را بسازید و زنجیره‌های خود را حفظ کنید.';

  @override
  String get habitsTodayTitle => 'امروز';

  @override
  String get habitsAllTitle => 'همه عادت‌ها';

  @override
  String get habitsNew => 'عادت جدید';

  @override
  String get habitsEdit => 'ویرایش عادت';

  @override
  String get habitsEmptyTitle => 'هنوز عادتی ندارید';

  @override
  String get habitsEmptyBody =>
      'برای شروع پیگیری روتین‌های روزانه و هفتگی، یک عادت بسازید.';

  @override
  String get habitsTodayEmptyTitle => 'امروز کاری در پیش نیست';

  @override
  String get habitsTodayEmptyBody =>
      'عادت‌هایی که برای امروز زمان‌بندی شده‌اند اینجا نمایش داده می‌شوند.';

  @override
  String habitsTodaySummary(int done, int total) {
    return '$done از $total انجام شده';
  }

  @override
  String get habitsCompleteAction => 'انجام شد';

  @override
  String get habitsSkipAction => 'رد کردن';

  @override
  String get habitsCompletedToday => 'انجام‌شده';

  @override
  String get habitsSkippedToday => 'رد‌شده';

  @override
  String habitsStreakBadge(int count) {
    return '$count روز پیوسته';
  }

  @override
  String get habitsCurrentStreak => 'زنجیره فعلی';

  @override
  String get habitsLongestStreakLabel => 'بیشترین زنجیره';

  @override
  String get habitsTotalCompletions => 'کل انجام‌ها';

  @override
  String get habitsTotalScheduled => 'کل زمان‌بندی‌ها';

  @override
  String get habitsCompletionRate => 'نرخ تکمیل';

  @override
  String habitsRateValue(String value) {
    return '$value٪';
  }

  @override
  String get habitsHistoryAction => 'تاریخچه و آمار';

  @override
  String get habitsCompletionsEmpty => 'هنوز انجامی ثبت نشده';

  @override
  String get habitsCompletionsEmptyBody =>
      'روزهای انجام‌شده و رد‌شده اینجا نمایش داده می‌شوند.';

  @override
  String get habitsTitleLabel => 'عنوان';

  @override
  String get habitsDescriptionLabel => 'توضیحات';

  @override
  String get habitsScheduleTypeLabel => 'نوع زمان‌بندی';

  @override
  String get habitsFrequencyLabel => 'تکرار';

  @override
  String get habitsIntervalLabel => 'هر چند روز';

  @override
  String get habitsWeekdaysLabel => 'روزهای هفته';

  @override
  String get habitsGoalTypeLabel => 'نوع هدف';

  @override
  String get habitsGoalTargetLabel => 'مقدار هدف';

  @override
  String get habitsGoalTargetHint => 'عددی اختیاری مانند ۳۰';

  @override
  String get habitsStartDateLabel => 'تاریخ شروع';

  @override
  String get habitsTitleRequired => 'عنوان لازم است';

  @override
  String get habitsNone => 'بدون هدف';

  @override
  String get habitsCreated => 'عادت ساخته شد';

  @override
  String get habitsSaved => 'عادت ذخیره شد';

  @override
  String get habitsDeleted => 'عادت حذف شد';

  @override
  String get habitsDeleteTitle => 'عادت حذف شود؟';

  @override
  String habitsDeleteBody(String title) {
    return '«$title» و تاریخچه انجام آن برای همیشه حذف می‌شود.';
  }

  @override
  String get habitsActivateAction => 'فعال‌سازی';

  @override
  String get habitsPauseAction => 'توقف موقت';

  @override
  String get habitsArchiveAction => 'بایگانی';

  @override
  String get habitsUnarchiveAction => 'خروج از بایگانی';

  @override
  String get habitsActivated => 'عادت فعال شد';

  @override
  String get habitsPaused => 'عادت متوقف شد';

  @override
  String get habitsArchived => 'عادت بایگانی شد';

  @override
  String get habitsUnarchived => 'عادت از بایگانی خارج شد';

  @override
  String get habitsCompletedToast => 'عادت انجام شد';

  @override
  String get habitsSkippedToast => 'عادت رد شد';

  @override
  String get habitsActions => 'عملیات عادت';

  @override
  String get habitsNumberInvalid => 'یک عدد صحیح وارد کنید';

  @override
  String get habitsNoDate => 'بدون تاریخ';

  @override
  String get habitsClearDate => 'پاک کردن تاریخ';

  @override
  String get navNotes => 'یادداشت‌ها';

  @override
  String get navVoice => 'صدا';

  @override
  String get backendModuleBlocked => 'در انتظار بک‌اند';

  @override
  String backendModuleNoticeDetail(String module, String request) {
    return 'این صفحه آماده است، اما ماژول بک‌اند $module هنوز در دسترس نیست. پیش از بارگذاری داده‌های واقعی، درخواست تغییر $request باید پیاده‌سازی شود.';
  }

  @override
  String get backendModuleCapabilitiesTitle =>
      'این ماژول چه کاری انجام خواهد داد';

  @override
  String get backendModuleChangeRequestTitle =>
      'درخواست تغییر بک‌اند در انتظار';

  @override
  String backendModuleChangeRequestBody(String request) {
    return 'با شناسهٔ $request پیگیری می‌شود. تا زمانی که بک‌اند این قرارداد را پیاده‌سازی نکند، این صفحه هیچ درخواستی ارسال نمی‌کند و دادهٔ نمایشی نشان نمی‌دهد.';
  }

  @override
  String get notesSubtitle =>
      'یادداشت‌ها، پوشه‌ها و نسخه‌ها را بنویسید و سازمان دهید.';

  @override
  String get notesCapabilityEditorTitle => 'ویرایشگر یادداشت';

  @override
  String get notesCapabilityEditorDetail =>
      'یادداشت بنویسید، وضعیت ذخیرهٔ خودکار را ببینید و نسخه‌های قبلی را بازیابی کنید.';

  @override
  String get notesCapabilityOrganizeTitle => 'پوشه‌ها، برچسب‌ها و جست‌وجو';

  @override
  String get notesCapabilityOrganizeDetail =>
      'یادداشت‌ها را در پوشه و برچسب دسته‌بندی کنید، موارد مهم را سنجاق کنید، بایگانی کنید و جست‌وجو کنید.';

  @override
  String get notesCapabilityVersionsTitle => 'تاریخچهٔ نسخه‌ها';

  @override
  String get notesCapabilityVersionsDetail =>
      'نسخه‌های قبلی هر یادداشت را مرور و بازیابی کنید.';

  @override
  String get aiAssistantSubtitle =>
      'گفت‌وگوها، پاسخ‌های جریانی و تأیید ابزارها.';

  @override
  String get aiAssistantCapabilityConversationsTitle => 'گفت‌وگوها';

  @override
  String get aiAssistantCapabilityConversationsDetail =>
      'گفت‌وگو با دستیار را شروع کنید و با زمینهٔ فضای کاری خود به آن‌ها برگردید.';

  @override
  String get aiAssistantCapabilityStreamingTitle => 'پاسخ‌های جریانی';

  @override
  String get aiAssistantCapabilityStreamingDetail =>
      'پاسخ‌ها را هنگام دریافت بخوانید، همراه با تلاش مجدد و خروجی‌های ساختاریافته.';

  @override
  String get aiAssistantCapabilityToolsTitle => 'خط زمانی ابزارها و تأییدها';

  @override
  String get aiAssistantCapabilityToolsDetail =>
      'اجرای ابزارها را در خط زمانی دنبال کنید و پیش از اجرا، اقدام‌ها را تأیید یا رد کنید.';

  @override
  String get voiceSubtitle =>
      'صدا ضبط کنید، رونویسی بگیرید و فرمان‌های تفسیرشده را اجرا کنید.';

  @override
  String get voiceCapabilityCaptureTitle => 'ضبط صدا';

  @override
  String get voiceCapabilityCaptureDetail =>
      'دسترسی میکروفون را درخواست کنید و یادداشت یا فرمان صوتی ضبط کنید.';

  @override
  String get voiceCapabilityTranscribeTitle => 'رونویسی';

  @override
  String get voiceCapabilityTranscribeDetail =>
      'صدا را بارگذاری کنید و وضعیت رونویسی را تا آماده‌شدن متن دنبال کنید.';

  @override
  String get voiceCapabilityCommandsTitle => 'پیش‌نمایش فرمان';

  @override
  String get voiceCapabilityCommandsDetail =>
      'فرمان تفسیرشده را بررسی کنید و پیش از هر اجرا آن را تأیید کنید.';

  @override
  String get insightsSubtitle =>
      'خلاصه‌های زنده از برنامه‌ریز، مالی، عادت‌ها و اهداف.';

  @override
  String get insightsPlannerTitle => 'کارهای برنامه‌ریز';

  @override
  String get insightsTotalTasks => 'کل کارها';

  @override
  String get insightsDoneTasks => 'انجام‌شده';

  @override
  String get insightsOverdueTasks => 'عقب‌افتاده';

  @override
  String get insightsNoTasksTitle => 'هنوز کاری نیست';

  @override
  String get insightsNoTasksBody =>
      'پس از ایجاد کارها، شمارش‌های بک‌اند اینجا نمایش داده می‌شود.';

  @override
  String get insightsHabitsStreaksTitle => 'زنجیره‌های عادت';

  @override
  String get insightsNoStreaksTitle => 'هنوز زنجیرهٔ عادتی نیست';

  @override
  String get insightsNoStreaksBody =>
      'عادت‌ها را کامل کنید تا زنجیره بسازید. دادهٔ زنجیرهٔ بک‌اند اینجا نمایش داده می‌شود.';

  @override
  String get insightsGoalsProgressTitle => 'پیشرفت اهداف';

  @override
  String get insightsGoalNoProgress => 'پیشرفتی از طرف بک‌اند گزارش نشده است';

  @override
  String get insightsNoGoalsTitle => 'هنوز هدفی نیست';

  @override
  String get insightsNoGoalsBody =>
      'برای دیدن پیشرفت محاسبه‌شده توسط بک‌اند، یک هدف بسازید.';

  @override
  String get insightsNoFinanceTitle => 'دادهٔ مالی موجود نیست';

  @override
  String get insightsNoFinanceBody =>
      'گزارش‌های مالی برای این بازه هیچ مبلغی برنگرداندند.';

  @override
  String get settingsSubtitle => 'پروفایل، ترجیحات، امنیت و نشست‌ها.';

  @override
  String get settingsAppearanceTitle => 'ظاهر و زبان';

  @override
  String get settingsThemeLabel => 'پوسته';

  @override
  String get settingsThemeSystem => 'سیستم';

  @override
  String get settingsThemeLight => 'روشن';

  @override
  String get settingsThemeDark => 'تیره';

  @override
  String get settingsLanguageLabel => 'زبان';

  @override
  String get settingsLanguageEnglish => 'English (LTR)';

  @override
  String get settingsLanguagePersian => 'فارسی (RTL)';

  @override
  String get settingsAppearanceHint =>
      'در حالت فارسی، کل رابط کاربری راست‌به‌چپ و با فونت وزیرمتن نمایش داده می‌شود.';

  @override
  String get settingsAccountTitle => 'حساب';

  @override
  String get settingsVerified => 'تأییدشده';

  @override
  String get settingsUnverified => 'تأییدنشده';

  @override
  String get settingsTimezoneLabel => 'منطقه زمانی';

  @override
  String get settingsLocaleLabel => 'محلی‌سازی';

  @override
  String get settingsProfileTitle => 'پروفایل';

  @override
  String get settingsProfileHint =>
      'نام شما در سراسر برنامه نمایش داده می‌شود. منطقه زمانی را با نام IANA وارد کنید.';

  @override
  String get settingsSaveProfile => 'ذخیره پروفایل';

  @override
  String get settingsProfileSaved => 'پروفایل ذخیره شد.';

  @override
  String get settingsPreferencesTitle => 'ترجیحات';

  @override
  String get settingsRegionalTitle => 'منطقه و قالب‌ها';

  @override
  String get settingsWeekStartLabel => 'شروع هفته';

  @override
  String get settingsDateFormatLabel => 'قالب تاریخ';

  @override
  String get settingsTimeFormatLabel => 'قالب زمان';

  @override
  String get settingsDatetimeFormatLabel => 'قالب تاریخ و زمان';

  @override
  String get settingsDefaultCurrencyLabel => 'ارز پیش‌فرض';

  @override
  String get settingsLocaleEnglishUS => 'English (US)';

  @override
  String get settingsLocalePersianIran => 'فارسی (ایران)';

  @override
  String get settingsNotificationsTitle => 'اعلان‌ها';

  @override
  String get settingsEmailNotifications => 'اعلان ایمیلی';

  @override
  String get settingsPushNotifications => 'اعلان فوری';

  @override
  String get settingsTaskReminders => 'یادآور کارها';

  @override
  String get settingsDeadlineReminders => 'یادآور مهلت‌ها';

  @override
  String get settingsCalendarReminders => 'یادآور تقویم';

  @override
  String get settingsBudgetAlerts => 'هشدار بودجه';

  @override
  String get settingsGoalReminders => 'یادآور اهداف';

  @override
  String get settingsHabitReminders => 'یادآور عادت‌ها';

  @override
  String get settingsTasksTitle => 'پیش‌فرض‌های کار';

  @override
  String get settingsShowCompleted => 'نمایش کارهای انجام‌شده';

  @override
  String get settingsAutoArchive => 'بایگانی خودکار کارهای انجام‌شده';

  @override
  String get settingsAutoArchiveDays => 'بایگانی پس از (روز)';

  @override
  String get settingsDefaultDuration => 'مدت پیش‌فرض (دقیقه)';

  @override
  String get settingsAiTitle => 'ترجیحات هوش مصنوعی';

  @override
  String get settingsAiEnabled => 'فعال‌سازی قابلیت‌های هوش مصنوعی';

  @override
  String get settingsAiModel => 'مدل';

  @override
  String get settingsAiTemperature => 'دما (۰ تا ۲)';

  @override
  String get settingsAiMaxTokens => 'حداکثر توکن';

  @override
  String get settingsAiApprovalRequests =>
      'درخواست تأیید برای اقدام‌های هوش مصنوعی';

  @override
  String get settingsAiAutoRead => 'اجرای خودکار اقدام‌های خواندنی';

  @override
  String get settingsAiAutoControlled => 'اجرای خودکار اقدام‌های کنترل‌شده';

  @override
  String get settingsAiApprovalSensitive => 'نیاز به تأیید برای اقدام‌های حساس';

  @override
  String get settingsPrivacyTitle => 'حریم خصوصی';

  @override
  String get settingsAnalytics => 'تحلیل استفاده';

  @override
  String get settingsCrashReporting => 'گزارش خرابی';

  @override
  String get settingsDataSharing => 'اشتراک داده‌های ناشناس';

  @override
  String get settingsSavePreferences => 'ذخیره ترجیحات';

  @override
  String get settingsSaved => 'ترجیحات ذخیره شد.';

  @override
  String get settingsInvalidNumber => 'یک عدد معتبر وارد کنید.';

  @override
  String get settingsNoChanges => 'تغییری برای ذخیره وجود ندارد.';

  @override
  String get settingsSecurityTitle => 'امنیت';

  @override
  String get settingsChangePasswordTitle => 'تغییر رمز عبور';

  @override
  String get settingsCurrentPassword => 'رمز عبور فعلی';

  @override
  String get settingsChangePasswordCta => 'تغییر رمز عبور';

  @override
  String get settingsPasswordChanged => 'رمز عبور تغییر کرد.';

  @override
  String get settingsSessionsTitle => 'نشست‌های فعال';

  @override
  String get settingsSessionsEmpty => 'نشست فعالی برگردانده نشد.';

  @override
  String get settingsSessionCurrent => 'این دستگاه';

  @override
  String settingsSessionIp(String ip) {
    return 'IP $ip';
  }

  @override
  String settingsSessionStarted(String date) {
    return 'شروع: $date';
  }

  @override
  String settingsSessionExpires(String date) {
    return 'انقضا: $date';
  }

  @override
  String get settingsRevokeSession => 'لغو نشست';

  @override
  String get settingsRevokeSessionTitle => 'این نشست لغو شود؟';

  @override
  String get settingsRevokeSessionBody => 'این نشست لغو و از فهرست حذف می‌شود.';

  @override
  String get settingsSessionRevoked => 'نشست لغو شد.';

  @override
  String get settingsRevokeAll => 'لغو همه نشست‌ها';

  @override
  String get settingsRevokeAllTitle => 'همه نشست‌ها لغو شوند؟';

  @override
  String get settingsRevokeAllBody =>
      'همه نشست‌های فعال، از جمله نشست این دستگاه، لغو و از فهرست حذف می‌شوند.';

  @override
  String get settingsRevokeAllDone => 'نشست‌ها لغو شدند.';
}
