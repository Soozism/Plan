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
      'ابزارک‌های داشبورد از تجمیع تحلیلی بارگذاری می‌شوند.';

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
  String get aiAssistantSubtitle => 'گفتگو با دستیار و تأیید ابزارها.';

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
      'صدا بارگذاری کنید، رونویسی کنید و دستورهای تفسیرشده را اجرا کنید.';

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
      'خلاصه‌های زنده از تحلیل‌ها، برنامه‌ریز، مالی، عادت‌ها و هدف‌ها.';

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

  @override
  String get notesNew => 'یادداشت جدید';

  @override
  String get notesSearchHint => 'جستجوی یادداشت‌ها…';

  @override
  String get notesAll => 'همه';

  @override
  String get notesPinned => 'سنجاق‌شده';

  @override
  String get notesArchived => 'بایگانی‌شده';

  @override
  String get notesEmptyTitle => 'هنوز یادداشتی نیست';

  @override
  String get notesEmptyBody =>
      'اولین یادداشت خود را برای ثبت ایده‌ها و مراجع بسازید.';

  @override
  String get notesNoMatchTitle => 'یادداشتی یافت نشد';

  @override
  String get notesNoMatchBody => 'جستجو یا فیلتر دیگری را امتحان کنید.';

  @override
  String get notesUntitled => 'یادداشت بدون عنوان';

  @override
  String get notesNewFolder => 'پوشه جدید';

  @override
  String get notesFolderName => 'نام پوشه';

  @override
  String get notesAllFolders => 'همه پوشه‌ها';

  @override
  String get notesTitleLabel => 'عنوان';

  @override
  String get notesBodyLabel => 'یادداشت';

  @override
  String get notesBodyHint => 'بنویس… با [[…]] به پروژه، هدف یا شخص اشاره کن.';

  @override
  String get notesSaving => 'در حال ذخیره…';

  @override
  String get notesSaved => 'ذخیره شد';

  @override
  String get notesSaveFailed => 'ذخیره ناموفق بود';

  @override
  String get notesPin => 'سنجاق کردن';

  @override
  String get notesUnpin => 'برداشتن سنجاق';

  @override
  String get notesArchive => 'بایگانی';

  @override
  String get notesUnarchive => 'خروج از بایگانی';

  @override
  String get notesVersions => 'تاریخچه نسخه‌ها';

  @override
  String get notesVersionsEmpty => 'هنوز نسخه قبلی‌ای نیست.';

  @override
  String get notesDeleteTitle => 'یادداشت حذف شود؟';

  @override
  String get notesDeleted => 'یادداشت حذف شد';

  @override
  String get notesSelectTitle => 'یک یادداشت انتخاب کنید';

  @override
  String get notesSelectBody =>
      'از فهرست یک یادداشت انتخاب کنید یا یکی جدید بسازید.';

  @override
  String notesVersionLabel(int version) {
    return 'نسخه $version';
  }

  @override
  String get attachmentsTitle => 'پیوست‌ها';

  @override
  String get attachmentsEmpty => 'هنوز پیوستی نیست.';

  @override
  String get attachmentsAdd => 'افزودن پیوست';

  @override
  String get attachmentsDeleted => 'پیوست حذف شد';

  @override
  String get attachmentsDeleteTitle => 'پیوست حذف شود؟';

  @override
  String get notificationsEmptyTitle => 'اعلانی نیست';

  @override
  String get notificationsEmptyBody =>
      'اعلان‌های جدید اینجا نمایش داده می‌شوند.';

  @override
  String get notificationsMarkAllRead => 'همه خوانده شد';

  @override
  String get notificationsUnreadOnly => 'فقط خوانده‌نشده';

  @override
  String get notificationsAll => 'همه';

  @override
  String get searchNoResultsTitle => 'نتیجه‌ای نیست';

  @override
  String get searchNoResultsBody => 'چیزی با جستجوی شما مطابقت نداشت.';

  @override
  String get searchHintBody =>
      'وظایف، پروژه‌ها، افراد، یادداشت‌ها و بیشتر را از یک جا جستجو کنید.';

  @override
  String get aiNewConversation => 'گفتگوی جدید';

  @override
  String get aiEmptyTitle => 'هنوز گفتگویی نیست';

  @override
  String get aiEmptyBody => 'گفتگو با دستیار را شروع کنید.';

  @override
  String get aiMessageHint => 'به دستیار پیام بدهید…';

  @override
  String get aiSend => 'ارسال';

  @override
  String get aiYou => 'شما';

  @override
  String get aiAssistantLabel => 'دستیار';

  @override
  String get aiNoMessages => 'هنوز پیامی نیست. اولین پیام را پایین بفرستید.';

  @override
  String get aiConversationTitleLabel => 'عنوان گفتگو';

  @override
  String get aiDeleteConversationTitle => 'گفتگو حذف شود؟';

  @override
  String get aiConversationDeleted => 'گفتگو حذف شد';

  @override
  String get aiApprove => 'تأیید';

  @override
  String get aiReject => 'رد';

  @override
  String get aiApprovalPending => 'درخواست تأیید';

  @override
  String get aiSelectTitle => 'یک گفتگو انتخاب کنید';

  @override
  String get aiSelectBody => 'یک گفتگو انتخاب کنید یا یکی جدید شروع کنید.';

  @override
  String get aiUntitledConversation => 'گفتگوی بدون عنوان';

  @override
  String get voiceUploadAudio => 'بارگذاری صدا';

  @override
  String get voicePickAudio => 'یک فایل صوتی برای رونویسی انتخاب کنید.';

  @override
  String get voiceTranscriptionTitle => 'رونویسی';

  @override
  String get voiceNoTranscription =>
      'هنوز رونویسی‌ای نیست. برای شروع صدا بارگذاری کنید.';

  @override
  String get voiceRefreshStatus => 'به‌روزرسانی وضعیت';

  @override
  String get voiceInterpretTitle => 'تفسیر دستور';

  @override
  String get voiceCommandHint => 'مثلاً: وظیفه تماس با سارا فردا را اضافه کن';

  @override
  String get voiceInterpret => 'تفسیر';

  @override
  String get voiceIntent => 'قصد';

  @override
  String get voiceConfidence => 'اطمینان';

  @override
  String get voiceTranscriptLabel => 'متن رونویسی';

  @override
  String get voiceCommandLabel => 'دستور';

  @override
  String get voiceStatusLabel => 'وضعیت';

  @override
  String get insightsAnalyticsTitle => 'تحلیل‌ها';

  @override
  String get insightsSeriesEmpty => 'برای این بازه داده‌ای نیست.';

  @override
  String get overviewSchedule => 'برنامه امروز';

  @override
  String get overviewProjects => 'پروژه‌های فعال';

  @override
  String get overviewGoals => 'هدف‌ها';

  @override
  String get overviewHabits => 'عادت‌ها';

  @override
  String get overviewFinance => 'نمای مالی';

  @override
  String get overviewTimeAllocation => 'تخصیص زمان';

  @override
  String get overviewNoData => 'هنوز داده‌ای نیست.';

  @override
  String get overviewEvents => 'رویدادها';

  @override
  String get overviewTasksCount => 'وظایف';

  @override
  String get quickCaptureNoteSaved => 'یادداشت ذخیره شد';

  @override
  String get quickCaptureReminderSaved => 'یادآور ذخیره شد';

  @override
  String get voiceConfirmCreate => 'ایجاد';

  @override
  String get navAreas => 'حوزه‌ها';

  @override
  String get areasTitle => 'حوزه‌های زندگی';

  @override
  String get areasSubtitle =>
      'مسئولیت‌های جاری که پروژه‌ها، هدف‌ها، عادت‌ها و آدم‌ها را به هم وصل می‌کنند.';

  @override
  String get areasNew => 'حوزه جدید';

  @override
  String get areasEdit => 'ویرایش حوزه';

  @override
  String get areasNameLabel => 'نام حوزه';

  @override
  String get areasColorLabel => 'رنگ';

  @override
  String get areasEmptyTitle => 'هنوز حوزه‌ای نیست';

  @override
  String get areasEmptyBody =>
      'حوزه‌ها را خودت تعریف می‌کنی؛ هیچ‌چیز از قبل پر نشده است. اولین حوزه‌ات را بساز و بعد پروژه، هدف، تسک، عادت، یادداشت، آدم و پول را به آن وصل کن.';

  @override
  String get areasCreated => 'حوزه ساخته شد';

  @override
  String get areasSaved => 'حوزه ذخیره شد';

  @override
  String get areasDeleted => 'حوزه حذف شد';

  @override
  String get areasDeleteTitle => 'حوزه حذف شود؟';

  @override
  String areasDeleteBody(String name) {
    return '«$name» حذف شود؟ آیتم‌های لینک‌شده می‌مانند؛ فقط این حوزه را از دست می‌دهند.';
  }

  @override
  String get areasArchived => 'بایگانی‌شده';

  @override
  String get areasArchive => 'بایگانی';

  @override
  String get areasUnarchive => 'خروج از بایگانی';

  @override
  String get areasBack => 'بازگشت به حوزه‌ها';

  @override
  String get areasLinkedTitle => 'آیتم‌های لینک‌شده';

  @override
  String get areasLinkedEmpty => 'هنوز چیزی به این حوزه لینک نشده است.';

  @override
  String get areasCountsTitle => 'در یک نگاه';

  @override
  String get areaLabel => 'حوزه';

  @override
  String get areaNone => 'بدون حوزه';

  @override
  String get relationsTitle => 'مرتبط‌ها';

  @override
  String get relationsAdd => 'افزودن لینک';

  @override
  String get relationsOutgoing => 'خروجی';

  @override
  String get relationsIncoming => 'ورودی';

  @override
  String get relationsEmpty => 'هنوز لینکی نیست';

  @override
  String get relationsEmptyBody =>
      'این را به یک پروژه، هدف، شخص یا یادداشت وصل کن.';

  @override
  String get relationsAdded => 'لینک اضافه شد';

  @override
  String get relationsDeleted => 'لینک حذف شد';

  @override
  String get relationsDeleteTitle => 'لینک حذف شود؟';

  @override
  String relationsDeleteBody(String title) {
    return 'لینک به «$title» حذف شود؟';
  }

  @override
  String get relationTypeLabel => 'نوع رابطه';

  @override
  String get relationsPickEntity => 'یک آیتم انتخاب کن';

  @override
  String get relationsSearchHint => 'جستجوی تسک، پروژه، هدف، شخص…';

  @override
  String get relationsNoResults => 'آیتم منطبقی نیست';

  @override
  String get backlinksTitle => 'بک‌لینک‌ها';

  @override
  String get backlinksEmpty =>
      'هنوز اشاره‌ای نیست. با [[…]] در یادداشت به این اشاره کن.';

  @override
  String get activityTitle => 'فعالیت';

  @override
  String get activityGlobalTitle => 'فعالیت‌های اخیر';

  @override
  String get activityEmpty => 'هنوز فعالیتی نیست.';

  @override
  String get entityTypeTask => 'تسک';

  @override
  String get entityTypeProject => 'پروژه';

  @override
  String get entityTypeProjectNode => 'نود پروژه';

  @override
  String get entityTypeGoal => 'هدف';

  @override
  String get entityTypeHabit => 'عادت';

  @override
  String get entityTypeContact => 'شخص';

  @override
  String get entityTypeNote => 'یادداشت';

  @override
  String get entityTypeEvent => 'رویداد';

  @override
  String get entityTypeTransaction => 'تراکنش';

  @override
  String get entityTypeArea => 'حوزه';

  @override
  String get entityTypeTag => 'تگ';

  @override
  String get relationBelongsTo => 'متعلق به';

  @override
  String get relationBlocks => 'مسدود می‌کند';

  @override
  String get relationRelated => 'مرتبط';

  @override
  String get relationMentions => 'اشاره می‌کند';

  @override
  String get relationWaitingOn => 'منتظر';

  @override
  String get relationFunds => 'تأمین مالی';

  @override
  String get relationServes => 'در خدمت';

  @override
  String get relationInvolves => 'درگیر';

  @override
  String get pickerSelect => 'انتخاب';

  @override
  String get pickerClear => 'پاک‌کردن';

  @override
  String get pickerAllTypes => 'همه';

  @override
  String pickerSelectedCount(int count) {
    return '$count انتخاب‌شده';
  }

  @override
  String get tagsLabel => 'تگ‌ها';

  @override
  String get tagsAddHint => 'نام تگ جدید';

  @override
  String get tagsCreate => 'افزودن تگ';

  @override
  String get tagsEmpty => 'هنوز تگی نیست';

  @override
  String rollupTasks(int done, int total) {
    return '$done/$total تسک';
  }

  @override
  String rollupHours(String hours) {
    return '$hours ساعت ثبت‌شده';
  }

  @override
  String rollupSpent(String amount) {
    return 'خرج‌شده $amount';
  }

  @override
  String rollupBudget(String amount) {
    return 'بودجه $amount';
  }

  @override
  String rollupNextDeadline(String date) {
    return 'مهلت بعدی $date';
  }

  @override
  String rollupLastContact(String date) {
    return 'آخرین تماس $date';
  }

  @override
  String rollupOpenPromises(int count) {
    return '$count قول باز';
  }

  @override
  String rollupAdherence(int percent) {
    return '$percent٪ پایبندی';
  }

  @override
  String rollupKr(int percent) {
    return '$percent٪ نتایج کلیدی';
  }

  @override
  String rollupLinked(int count) {
    return '$count لینک‌شده';
  }

  @override
  String get projSecTasks => 'تسک‌ها';

  @override
  String get projSecGoals => 'هدف‌ها';

  @override
  String get projSecPeople => 'آدم‌ها';

  @override
  String get projSecMoney => 'پول';

  @override
  String get projSecNotes => 'یادداشت‌ها';

  @override
  String get projSecAttachments => 'پیوست‌ها';

  @override
  String get projSecEmpty => 'هنوز چیزی لینک نشده است.';

  @override
  String get notesEdit => 'ویرایش یادداشت';

  @override
  String get notesCreated => 'یادداشت ساخته شد';

  @override
  String notesDeleteBody(String title) {
    return '«$title» حذف شود؟';
  }

  @override
  String get notesBack => 'بازگشت به یادداشت‌ها';

  @override
  String get notesLinkEntity => 'لینک به آیتم';

  @override
  String get notesInsertMention => 'درج اشاره';

  @override
  String get formProjectLabel => 'پروژه';

  @override
  String get formProjectNodeLabel => 'نود پروژه';

  @override
  String get formGoalLabel => 'هدف';

  @override
  String get formPersonLabel => 'شخص';

  @override
  String get formPeopleLabel => 'آدم‌ها';

  @override
  String get formTaskLabel => 'تسک';

  @override
  String get formHabitLabel => 'عادت';

  @override
  String get navWeekBoard => 'این هفته';

  @override
  String get navWeeklyReview => 'بازبینی هفتگی';

  @override
  String get p2List => 'لیست';

  @override
  String get p2Board => 'برد';

  @override
  String get p2SavedViews => 'نماهای ذخیره‌شده';

  @override
  String get p2SaveView => 'ذخیره نما';

  @override
  String get p2ViewName => 'نام نما';

  @override
  String get p2NoSavedViews => 'هنوز نمای ذخیره‌شده‌ای نیست';

  @override
  String get p2DeleteView => 'حذف نما';

  @override
  String get p2All => 'همه';

  @override
  String get p2WeekBoardTitle => 'این هفته';

  @override
  String get p2WeekBoardSub => 'شنبه تا جمعه، شمسی. کارت را به روز دیگری بکش.';

  @override
  String get p2PrevWeek => 'هفته قبل';

  @override
  String get p2NextWeek => 'هفته بعد';

  @override
  String get p2Today => 'امروز';

  @override
  String get p2CardTask => 'تسک';

  @override
  String get p2CardHabit => 'عادت';

  @override
  String get p2CardEvent => 'رویداد';

  @override
  String get p2CardPromise => 'قول';

  @override
  String get p2CardAlert => 'هشدار بودجه';

  @override
  String get p2EmptyDay => 'چیزی برنامه‌ریزی نشده';

  @override
  String get p2Dashboard => 'داشبورد';

  @override
  String get p2KpiDelta => 'نسبت به قبل';

  @override
  String get p2LinkedToday => 'امروز';

  @override
  String get p2GoalsAtRisk => 'اهداف در خطر';

  @override
  String get p2OverduePeople => 'افراد عقب‌افتاده';

  @override
  String get p2BudgetAlerts => 'هشدارهای بودجه';

  @override
  String get p2ProjectsNoNext => 'پروژه‌های بدون اقدام بعدی';

  @override
  String get p2Open => 'باز کن';

  @override
  String get p2Heatmap => 'هیت‌مپ سال';

  @override
  String get p2Streak => 'زنجیره';

  @override
  String get p2Strength => 'قدرت';

  @override
  String get p2Days => 'روز';

  @override
  String get p2Cashflow => 'جریان نقدی';

  @override
  String get p2SpendCategory => 'خرج بر اساس دسته';

  @override
  String get p2SpendProject => 'خرج بر اساس پروژه';

  @override
  String get p2NetWorthTrend => 'روند خالص دارایی';

  @override
  String get p2DailySeries => 'سری روزانه';

  @override
  String get p2Income => 'درآمد';

  @override
  String get p2Expenses => 'هزینه';

  @override
  String get p2Net => 'خالص';

  @override
  String get p2NoChartData => 'هنوز داده‌ای برای چارت نیست';

  @override
  String get p2Horizons => 'افق‌ها';

  @override
  String get p2HorizonInbox => 'صندوق ورودی';

  @override
  String get p2HorizonToday => 'امروز';

  @override
  String get p2HorizonEvening => 'امشب';

  @override
  String get p2HorizonUpcoming => 'پیش‌رو';

  @override
  String get p2HorizonAnytime => 'هر وقت';

  @override
  String get p2HorizonSomeday => 'روزی';

  @override
  String get p2HorizonLogbook => 'انجام‌شده‌ها';

  @override
  String p2Rollover(String count) {
    return 'غلتیده ×$count';
  }

  @override
  String get p2SmartFilters => 'فیلترهای هوشمند';

  @override
  String get p2FilterNextActions => 'اقدام‌های بعدی';

  @override
  String get p2FilterBlocked => 'مسدود';

  @override
  String get p2FilterOverdue => 'عقب‌افتاده';

  @override
  String get p2FilterDueToday => 'مهلت امروز';

  @override
  String get p2FilterHighPriority => 'اولویت بالا';

  @override
  String get p2FilterNoProject => 'بدون پروژه';

  @override
  String get p2FilterWaiting => 'منتظر افراد';

  @override
  String get p2Blocked => 'مسدود';

  @override
  String get p2NextAction => 'اقدام بعدی';

  @override
  String get p2Outcome => 'نتیجه';

  @override
  String get p2OutcomeHint => 'یک جمله: انجام‌شده یعنی چه';

  @override
  String get p2TargetDate => 'تاریخ هدف';

  @override
  String get p2GoalStrictHint =>
      'هدف سخت‌گیر: جمله نتیجه، تاریخ هدف و ۲ تا ۵ نتیجه کلیدی. نمره ۰٫۷ یعنی خوب.';

  @override
  String get p2KrSource => 'منبع خودکار';

  @override
  String get p2KrSourceNone => 'دستی';

  @override
  String get p2KrSourceHabit => 'پایبندی عادت';

  @override
  String get p2KrSourceEnvelope => 'موجودی پاکت';

  @override
  String get p2KrSourceTasks => 'تسک‌های کامل';

  @override
  String get p2KrSourceProject => 'تکمیل پروژه';

  @override
  String get p2KrSourceNote => 'صفحات یادداشت';

  @override
  String get p2KrSourcePick => 'انتخاب منبع';

  @override
  String get p2HealthOnTrack => 'در مسیر';

  @override
  String get p2HealthAtRisk => 'در خطر';

  @override
  String get p2HealthOffTrack => 'خارج از مسیر';

  @override
  String get p2HealthDone => 'انجام‌شده';

  @override
  String get p2HabitCap => 'سقف عادت فعال';

  @override
  String get p2HabitWaitlist => 'لیست انتظار';

  @override
  String get p2HabitWaitlisted => 'در انتظار';

  @override
  String get p2HabitKind => 'نوع';

  @override
  String get p2HabitBuild => 'بساز';

  @override
  String get p2HabitBreak => 'بشکن';

  @override
  String get p2HabitMaintain => 'نگه‌دار';

  @override
  String get p2HabitCue => 'نشانه';

  @override
  String get p2HabitCueHint => 'بعد از اینکه … (کی/کجا)';

  @override
  String get p2HabitStack => 'پشته روتین';

  @override
  String get p2HabitStackMorning => 'پشته صبح';

  @override
  String get p2HabitStackEvening => 'پشته عصر';

  @override
  String get p2HabitStackNone => 'بدون پشته';

  @override
  String get p2HabitCapReached =>
      'سقف پر است — عادت جدید به لیست انتظار می‌رود.';

  @override
  String get p2Cadence => 'ریتم تماس (روز)';

  @override
  String get p2CadenceOverdue => 'عقب‌افتاده';

  @override
  String get p2CadenceThisWeek => 'این هفته';

  @override
  String get p2CadenceGood => 'خوب';

  @override
  String get p2CadenceDormant => 'خفته';

  @override
  String get p2LastTouch => 'آخرین تماس';

  @override
  String get p2NextDue => 'سررسید بعدی';

  @override
  String get p2OpenPromise => 'قول باز';

  @override
  String get p2ReachOutToday => 'امروز تماس بگیر';

  @override
  String get p2RelationshipTimeline => 'تایم‌لاین رابطه';

  @override
  String get p2NeverContacted => 'هنوز تماسی نیست';

  @override
  String get p2FundingFunded => 'تأمین‌شده';

  @override
  String get p2FundingPartial => 'نیمه‌تأمین';

  @override
  String get p2FundingUnfunded => 'بدون تأمین';

  @override
  String get p2FundingOverspent => 'بیش‌خرج';

  @override
  String get p2Envelopes => 'پاکت‌ها';

  @override
  String get p2Recurring => 'تکراری';

  @override
  String get p2Payees => 'گیرنده‌ها';

  @override
  String get p2Journal => 'ژورنال';

  @override
  String get p2Reconciliation => 'مغایرت‌گیری';

  @override
  String get p2CatchUp => 'جبران دوره‌ها';

  @override
  String get p2MissedPeriods => 'دوره ازدست‌رفته';

  @override
  String get p2AddRecurring => 'افزودن تکراری';

  @override
  String get p2AddPayee => 'افزودن گیرنده';

  @override
  String get p2StartReconciliation => 'شروع مغایرت‌گیری';

  @override
  String get p2StatementBalance => 'موجودی صورت‌حساب';

  @override
  String get p2Difference => 'اختلاف';

  @override
  String get p2Para => 'سطل PARA';

  @override
  String get p2ParaProjects => 'پروژه‌ها';

  @override
  String get p2ParaAreas => 'حوزه‌ها';

  @override
  String get p2ParaResources => 'منابع';

  @override
  String get p2ParaArchives => 'بایگانی';

  @override
  String get p2ParaInbox => 'صندوق ورودی';

  @override
  String get p2Template => 'قالب';

  @override
  String get p2TemplateMeeting => 'جلسه';

  @override
  String get p2TemplateBook => 'کتاب';

  @override
  String get p2TemplateDecision => 'تصمیم';

  @override
  String get p2TemplateWeeklyReview => 'بازبینی هفتگی';

  @override
  String get p2TemplateBlank => 'خالی';

  @override
  String get p2MarkdownPreview => 'پیش‌نمایش';

  @override
  String get p2MarkdownEdit => 'ویرایش';

  @override
  String get p2SearchAllTypes => 'همه نوع‌ها';

  @override
  String get p2SearchRanked => 'بهترین نتیجه‌ها';

  @override
  String get p2TypeFinance => 'مالی';

  @override
  String get p2TypeEvent => 'رویداد';

  @override
  String get p2TypeAttachment => 'پیوست';

  @override
  String get p2TypeInteraction => 'تعامل';

  @override
  String get p2Orphans => 'یتیم‌ها';

  @override
  String get p2OrphanProjectsNoNext => 'پروژه‌های بدون اقدام بعدی';

  @override
  String get p2OrphanGoalsNoProject => 'اهداف بدون پروژه/عادت';

  @override
  String get p2OrphanHabitsNoGoal => 'عادت‌های بدون هدف';

  @override
  String get p2OrphanPeopleStale => 'افراد بدون تماس اخیر';

  @override
  String get p2OrphanNone => 'یتیمی نیست. تمیز است.';

  @override
  String get p2MoneySpent => 'خرج‌شده';

  @override
  String get p2MoneyBudget => 'بودجه';

  @override
  String get p2MoneyRemaining => 'باقی‌مانده';

  @override
  String get p2MoveFailed => 'جابه‌جایی نشد — کارت برگشت';

  @override
  String get p2Moved => 'جابه‌جا شد';

  @override
  String get p2Stage => 'مرحله';

  @override
  String get p3Gantt => 'گانت';

  @override
  String get p3GanttSub =>
      'پروژه، هدف و تسک روی تایم‌لاین شمسی. نوار را بکش تا جابه‌جا شود.';

  @override
  String get p3Hourly => 'تقویم ساعتی';

  @override
  String get p3HourlySub =>
      'بلاک‌ها را بکش و روزت را تایم‌بلاک کن. نگهبان ظرفیت هم هست.';

  @override
  String get p3Day => 'روز';

  @override
  String get p3Week => 'هفته';

  @override
  String get p3Today => 'امروز';

  @override
  String get p3Prev => 'قبلی';

  @override
  String get p3Next => 'بعدی';

  @override
  String get p3CriticalPath => 'مسیر بحرانی';

  @override
  String get p3Dependency => 'وابستگی';

  @override
  String get p3ShiftDependentsTitle => 'وابسته‌ها هم جابه‌جا شوند؟';

  @override
  String p3ShiftDependentsBody(String count, String days) {
    return '$count مورد وابسته $days روز جابه‌جا می‌شود تا وابستگی‌ها معتبر بمانند.';
  }

  @override
  String get p3ShiftAll => 'همه جابه‌جا شوند';

  @override
  String get p3ShiftOnly => 'فقط همین';

  @override
  String get p3Moved => 'جابه‌جا شد';

  @override
  String get p3MoveFailed => 'جابه‌جایی نشد — برگشت';

  @override
  String get p3Capacity => 'ظرفیت';

  @override
  String p3CapacityOf(String used, String total) {
    return '$used از $total';
  }

  @override
  String get p3OverCapacity => 'بیش از ظرفیت';

  @override
  String get p3GoalTree => 'درخت هدف';

  @override
  String get p3GoalTreeSub =>
      'زندگی ← سالانه ← فصل شمسی ← نتایج کلیدی ← پروژه و عادت.';

  @override
  String get p3Confidence => 'اطمینان';

  @override
  String get p3ConfidenceTrend => 'روند اطمینان';

  @override
  String get p3OnTrack => 'روی مسیر';

  @override
  String get p3AtRisk => 'در خطر';

  @override
  String get p3OffTrack => 'خارج از مسیر';

  @override
  String get p3LocalGraph => 'گراف محلی';

  @override
  String get p3GraphDepth => 'عمق ۲ · رنگ ماژول‌ها';

  @override
  String get p3GraphEmpty => 'هنوز موجودیت لینک‌شده‌ای نیست';

  @override
  String get p3DailyPage => 'صفحه روزانه';

  @override
  String get p3DailySub =>
      'امروز خودکار مونتاژ شده — بلاک، عادت، ژورنال، خرج، افراد.';

  @override
  String get p3Blocks => 'بلاک‌های زمانی';

  @override
  String get p3Habits => 'عادت‌ها';

  @override
  String get p3Journal => 'ژورنال';

  @override
  String get p3Spending => 'خرج‌ها';

  @override
  String get p3PeopleTouched => 'افراد لمس‌شده';

  @override
  String get p3JournalHint => 'درباره امروز آزاد بنویس…';

  @override
  String get p3Save => 'ذخیره';

  @override
  String get p3Saved => 'ذخیره شد';

  @override
  String get p3SaveFailed => 'ذخیره نشد';

  @override
  String get p3AreaBalance => 'تعادل حوزه‌ها';

  @override
  String get p3AreaBalanceSub => 'کدام حوزه زندگی این ماه شمسی مغفول مانده؟';

  @override
  String get p3Neglected => 'مغفول';

  @override
  String p3Rolled(String count) {
    return 'غلتیده ×$count';
  }

  @override
  String get p3WeeklyCycle => 'چرخه هفتگی';

  @override
  String get p3Ritual => 'آیین روزانه';

  @override
  String get p3Morning => 'آیین صبح';

  @override
  String get p3Evening => 'خاموشی عصر';

  @override
  String get p3MorningSub => 'انتخاب، برآورد، بلاک، چک ظرفیت.';

  @override
  String get p3EveningSub => 'بازبینی، غلتاندن، بستن روز.';

  @override
  String get p3StepSelect => '۱ · انتخاب';

  @override
  String get p3StepEstimate => '۲ · برآورد';

  @override
  String get p3StepBlock => '۳ · بلاک';

  @override
  String get p3StepCapacity => '۴ · ظرفیت';

  @override
  String get p3EstimateMin => 'برآورد (دقیقه)';

  @override
  String get p3BlockAt => 'بلاک در ساعت';

  @override
  String get p3FinishRitual => 'پایان آیین';

  @override
  String get p3RitualDone => 'آیین ذخیره شد';

  @override
  String get p3DoneToday => 'انجام‌شده امروز';

  @override
  String get p3RollOver => 'بغلتان به فردا';

  @override
  String get p3Energy => 'انرژی';

  @override
  String get p3ShutdownNote => 'یادداشت خاموشی';

  @override
  String get p3ScheduleProposal => 'پیشنهاد زمان‌بندی خودکار';

  @override
  String get p3ScheduleSub =>
      'بلاک‌های پیشنهادی در پنجره‌های مجاز — هرکدام را بپذیر یا رد کن.';

  @override
  String get p3Accept => 'بپذیر';

  @override
  String get p3Reject => 'رد کن';

  @override
  String get p3Accepted => 'پذیرفته شد';

  @override
  String get p3Rejected => 'رد شد';

  @override
  String get p3OvercommitTitle => 'بیش‌تعهدی';

  @override
  String p3OvercommitBody(String needed, String available) {
    return 'این برنامه $needed می‌خواهد ولی فقط $available آزاد است. چیزی را جابه‌جا یا حذف کنی؟';
  }

  @override
  String get p3DeadlineAtRisk => 'مهلت در خطر';

  @override
  String get p3KeepAnyway => 'به‌هرحال نگه دار';

  @override
  String get p3TrimPlan => 'برنامه را سبک کن';

  @override
  String get p3Workload => 'بار کاری';

  @override
  String get p3WorkloadSub =>
      'ساعت برآوردی در برابر ظرفیت روزانه و هفتگی. قرمز یعنی بیش از ظرفیت.';

  @override
  String get p3RecurringTasks => 'تسک‌های تکراری';

  @override
  String get p3Recurrence => 'تکرار';

  @override
  String get p3Occurrence => 'رخداد';

  @override
  String get p3OccPending => 'در انتظار';

  @override
  String get p3OccDone => 'انجام‌شده';

  @override
  String get p3OccSkipped => 'ردشده';

  @override
  String get p3OccMissed => 'ازدست‌رفته';

  @override
  String get p3Skip => 'رد کن';

  @override
  String get p3ProjectHealth => 'سلامت پروژه';

  @override
  String get p3HealthGood => 'سالم';

  @override
  String get p3HealthWatch => 'مراقب باش';

  @override
  String get p3HealthBad => 'در خطر';

  @override
  String get p3HealthNote => 'یادداشت سلامت';

  @override
  String get p3Roadmap => 'نقشه راه';

  @override
  String get p3StandingKpi => 'KPIهای ایستاده';

  @override
  String get p3StandingKpiSub =>
      'متریک‌های حوزه که تمام نمی‌شوند — جدا از هدف تغییری.';

  @override
  String get p3AddKpi => 'افزودن KPI';

  @override
  String get p3KpiName => 'نام KPI';

  @override
  String get p3KpiValue => 'مقدار فعلی';

  @override
  String get p3KpiTarget => 'هدف';

  @override
  String get p3KrCheckin => 'چک‌این نتیجه کلیدی';

  @override
  String get p3CheckIn => 'چک‌این';

  @override
  String get p3NewValue => 'مقدار جدید';

  @override
  String get p3PersonEvents => 'رویدادهای شخص';

  @override
  String get p3Birthday => 'تولد';

  @override
  String get p3AddEvent => 'افزودن رویداد';

  @override
  String get p3EventTitle => 'عنوان رویداد';

  @override
  String get p3ContactGroups => 'گروه‌های مخاطب';

  @override
  String get p3PeopleNetwork => 'شبکه افراد';

  @override
  String get p3AddGroup => 'افزودن گروه';

  @override
  String get p3GroupName => 'نام گروه';

  @override
  String p3Members(String count) {
    return '$count عضو';
  }

  @override
  String get p3Unassigned => 'ریال تخصیص‌نیافته';

  @override
  String get p3UnassignedSub => 'صفرمبنا: به هر ریال یک کار بده.';

  @override
  String get p3Allocate => 'تخصیص بده';

  @override
  String get p3AmountRial => 'مبلغ (ریال)';

  @override
  String get p3Envelopes => 'هدف‌های پاکتی';

  @override
  String get p3EnvelopesSub =>
      'پرکردن تکراری، پس‌انداز تا تاریخ، تسویه بدهی — سهم ماهانه خودکار.';

  @override
  String get p3MonthlyShare => 'سهم ماهانه';

  @override
  String get p3TargetDate => 'تاریخ هدف';

  @override
  String p3FundedOf(String funded, String target) {
    return '$funded از $target';
  }

  @override
  String get p3SinkingFunds => 'صندوق‌های غرق‌شده';

  @override
  String get p3SinkingSub =>
      'هزینه‌های نامنظم — بیمه، سفر، نوروز — پس‌انداز ماهانه.';

  @override
  String get p3AddEnvelope => 'افزودن پاکت';

  @override
  String get p3EnvelopeName => 'نام پاکت';

  @override
  String get p3KindRefill => 'پرکردن تکراری';

  @override
  String get p3KindSaveBy => 'پس‌انداز تا تاریخ';

  @override
  String get p3KindDebt => 'تسویه بدهی';

  @override
  String get p3KindSinking => 'صندوق غرق‌شده';

  @override
  String get p3OverspendCover => 'پوشش خرج اضافی';

  @override
  String get p3CoverFrom => 'پوشش از';

  @override
  String p3CoverBody(String amount, String source, String target) {
    return '$amount از $source منتقل شود تا $target پوشیده شود؟ بدون شرم — فقط بده‌بستان.';
  }

  @override
  String get p3Cover => 'پوشش بده';

  @override
  String get p3Overspent => 'خرج اضافی';

  @override
  String get p3ConvertNote => 'تبدیل یادداشت';

  @override
  String get p3ConvertTask => 'به تسک';

  @override
  String get p3ConvertProject => 'به پروژه';

  @override
  String get p3ConvertPerson => 'به شخص';

  @override
  String get p3ConvertExpense => 'به خرج';

  @override
  String get p3Converted => 'تبدیل شد';

  @override
  String get p3CaptureBarHint => 'هر چیزی را بگیر… تسک، یادداشت، خرج، شخص';

  @override
  String get p3Capture => 'بگیر';

  @override
  String get p3Captured => 'در inbox ثبت شد';

  @override
  String get p3InboxTriage => 'تریاژ inbox';

  @override
  String get p3TriageSub => 'گرفته‌ها را طبقه‌بندی کن — پیشنهاد هم هست.';

  @override
  String p3Suggested(String kind) {
    return 'پیشنهاد: $kind';
  }

  @override
  String get p3KindTask => 'تسک';

  @override
  String get p3KindNote => 'یادداشت';

  @override
  String get p3KindExpense => 'خرج';

  @override
  String get p3KindPerson => 'شخص';

  @override
  String get p3KindProject => 'پروژه';

  @override
  String get p3KindEvent => 'رویداد';

  @override
  String get p3Dismiss => 'حذف کن';

  @override
  String get p3InboxEmpty => 'inbox صفر است. همه طبقه‌بندی شدند.';

  @override
  String get p3Empty => 'هنوز چیزی اینجا نیست';

  @override
  String get p3Retry => 'تلاش دوباره';

  @override
  String get p3Loading => 'در حال بارگذاری…';

  @override
  String get p3NavDaily => 'صفحه روزانه';

  @override
  String get p3NavRitual => 'آیین';

  @override
  String get p3NavSchedule => 'زمان‌بندی';

  @override
  String get p3NavWorkload => 'بار کاری';

  @override
  String get p3NavCapture => 'inbox گرفتن';

  @override
  String get p3Free => 'آزاد';

  @override
  String get p3Planned => 'برنامه‌ریزی‌شده';

  @override
  String p3HoursShort(String hours) {
    return '$hours ساعت';
  }

  @override
  String get p4NavCanvas => 'بوم‌ها';

  @override
  String get p4NavAutomation => 'اتوماسیون';

  @override
  String get p4NavEstimateBias => 'سوگیری برآورد';

  @override
  String get p4NavNotifications => 'مرکز اعلان';

  @override
  String get p4NavFinanceFlow => 'جریان پول';

  @override
  String get p4Canvas => 'بوم‌های فضایی';

  @override
  String get p4CanvasSub =>
      'کارت‌های زنده موجودیت روی بوم. کارت را بکش، یال برچسب‌دار بکش و یال را به رابطه واقعی تبدیل کن.';

  @override
  String get p4NewBoard => 'بوم جدید';

  @override
  String get p4BoardTitle => 'عنوان بوم';

  @override
  String get p4BoardKind => 'نوع';

  @override
  String get p4KindStrategy => 'نقشه استراتژی';

  @override
  String get p4KindArchitecture => 'معماری';

  @override
  String get p4KindLifeAreas => 'حوزه‌های زندگی';

  @override
  String get p4KindFree => 'آزاد';

  @override
  String get p4MigrationTemplate => 'نقشه استراتژی مهاجرت آلمان';

  @override
  String get p4MigrationTemplateSub =>
      'anabin ← رزومه ← اپلای ← مصاحبه، به‌صورت کارت‌های زنده قابل جابه‌جایی.';

  @override
  String get p4UseTemplate => 'ساخت از قالب';

  @override
  String get p4BoardsEmpty =>
      'هنوز بومی نیست. یکی بساز یا از نقشه استراتژی مهاجرت شروع کن.';

  @override
  String get p4Cards => 'کارت';

  @override
  String get p4Edges => 'یال';

  @override
  String get p4AddCard => 'افزودن کارت';

  @override
  String get p4AddEdge => 'افزودن یال';

  @override
  String get p4EdgeFrom => 'از کارت';

  @override
  String get p4EdgeTo => 'به کارت';

  @override
  String get p4EdgeLabel => 'برچسب (مثلاً blocks)';

  @override
  String get p4ConvertEdgeTitle => 'یال به رابطه واقعی تبدیل شود؟';

  @override
  String p4ConvertEdgeBody(String from, String to) {
    return 'این یال $from ← $to را وصل می‌کند. به‌صورت رابطه تایپ‌دار هم ذخیره شود تا هر دو صفحه جزئیات نشانش دهند؟';
  }

  @override
  String get p4ConvertEdge => 'تبدیل به رابطه واقعی';

  @override
  String get p4KeepEdgeOnly => 'فقط یال بوم بماند';

  @override
  String get p4EdgeConverted => 'یال به رابطه واقعی تبدیل شد';

  @override
  String get p4EdgeSaved => 'یال روی بوم ذخیره شد';

  @override
  String get p4CardMoved => 'جای کارت ذخیره شد';

  @override
  String get p4SaveFailed => 'ذخیره نشد. دوباره تلاش کن.';

  @override
  String get p4DeleteBoard => 'حذف بوم';

  @override
  String get p4RemoveCard => 'حذف کارت';

  @override
  String get p4OpenEntity => 'باز کردن';

  @override
  String get p4ZoomIn => 'بزرگ‌نمایی';

  @override
  String get p4ZoomOut => 'کوچک‌نمایی';

  @override
  String get p4ZoomReset => 'بازنشانی نما';

  @override
  String get p4PanHint =>
      'فضای خالی را بکش تا جابه‌جا شوی · اسکرول یا نیشگون برای زوم · کارت را بکش تا حرکت کند';

  @override
  String get p4PickEntity => 'موجودیت کارت جدید را انتخاب کن';

  @override
  String get p4LiveCard => 'زنده';

  @override
  String get p4BoardNotFound => 'بوم پیدا نشد';

  @override
  String get p4EstimateBias => 'سوگیری برآورد';

  @override
  String get p4EstimateBiasSub =>
      'برآوردهایت چقدر از واقعیت فاصله دارند، به تفکیک پروژه و تگ. پد در آیین صبح و پیشنهاد زمان‌بندی اعمال می‌شود.';

  @override
  String get p4BiasOverall => 'سوگیری کلی';

  @override
  String p4BiasSamples(String count) {
    return '$count تسک تمام‌شده';
  }

  @override
  String get p4BiasPad => 'پد پیشنهادی';

  @override
  String p4BiasPadOf(String percent) {
    return 'پد $percent روی برآوردها';
  }

  @override
  String get p4BiasByProject => 'به تفکیک پروژه';

  @override
  String get p4BiasByTag => 'به تفکیک تگ';

  @override
  String get p4BiasEmpty =>
      'هنوز تسک تمام‌شده‌ای با برآورد و زمان واقعی هر دو نیست.';

  @override
  String get p4BiasUnder => 'کم‌برآورد می‌کنی';

  @override
  String get p4BiasOver => 'بیش‌برآورد می‌کنی';

  @override
  String get p4BiasAccurate => 'برآوردها دقیق‌اند';

  @override
  String p4EstimatePadBanner(
      String percent, String direction, String padded, String estimate) {
    return 'پد برآورد: کار تمام‌شده‌ات $percent $direction از برآورد طول می‌کشد؛ برای برآورد $estimate مقدار $padded برنامه‌ریزی کن.';
  }

  @override
  String get p4DirectionMore => 'بیشتر';

  @override
  String get p4DirectionLess => 'کمتر';

  @override
  String p4PaddedEstimate(String value) {
    return 'با پد: $value';
  }

  @override
  String get p4HabitShrinkTitle => 'پیشنهاد کوچک‌کردن';

  @override
  String p4HabitShrinkBody(
      String habit, String misses, String current, String suggested) {
    return '«$habit» $misses بار پشت سر هم از دست رفته. هدف از $current به $suggested کوچک شود تا زنجیره برگردد؟';
  }

  @override
  String get p4HabitShrinkAccept => 'پذیرش هدف کوچک‌تر';

  @override
  String get p4HabitShrinkDismiss => 'هدف فعلی بماند';

  @override
  String get p4HabitShrinkDone =>
      'هدف به‌روز شد. کوچک و روزانه بهتر از بزرگ و رهاشده است.';

  @override
  String get p4AgeOfMoney => 'سن پول';

  @override
  String get p4AgeOfMoneySub =>
      'ریال‌هایی که خرج می‌کنی چند روزه‌اند. پول پیرتر یعنی پشتوانه بیشتر.';

  @override
  String p4AgeDays(String days) {
    return '$days روز';
  }

  @override
  String get p4AgeTrend => 'روند';

  @override
  String get p4Sankey => 'درآمد ← پاکت ← خرج';

  @override
  String get p4SankeySub =>
      'ریال‌های این دوره کجا رفتند، به تفکیک پاکت و دسته.';

  @override
  String get p4Treemap => 'نقشه درختی خرج';

  @override
  String get p4TreemapSub => 'سهم خرج هر پروژه و حوزه زندگی.';

  @override
  String get p4ByProject => 'پروژه';

  @override
  String get p4ByArea => 'حوزه';

  @override
  String get p4FinanceFlow => 'جریان پول';

  @override
  String get p4FinanceFlowSub =>
      'سن پول، جریان Sankey و نقشه درختی خرج به ریال.';

  @override
  String get p4FlowEmpty => 'در این دوره هنوز درآمد یا خرجی نیست.';

  @override
  String get p4UnassignedFlow => 'تخصیص‌نیافته';

  @override
  String get p4OtherSpend => 'سایر';

  @override
  String get p4Rules => 'قواعد اتوماسیون';

  @override
  String get p4RulesSub =>
      'قواعد پیش‌فرض کوچک که حلقه‌های بین ماژول‌ها را می‌بندند. روشن/خاموش کن و لاگ اجرا را ببین.';

  @override
  String get p4RuleEnabled => 'روشن';

  @override
  String get p4RuleDisabled => 'خاموش';

  @override
  String p4RuleLastRun(String when) {
    return 'آخرین اجرا $when';
  }

  @override
  String get p4RuleNeverRun => 'هنوز اجرا نشده';

  @override
  String get p4RuleRunLog => 'لاگ اجرا';

  @override
  String get p4RuleRunNow => 'اجرای فوری';

  @override
  String get p4RuleRunsEmpty => 'هنوز اجرایی ثبت نشده.';

  @override
  String get p4RulesEmpty => 'هنوز قاعده اتوماسیونی نیست.';

  @override
  String get p4RuleTrigger => 'وقتی';

  @override
  String get p4RuleAction => 'آنگاه';

  @override
  String get p4NotifCenter => 'مرکز اعلان';

  @override
  String get p4NotifCenterSub =>
      'خلاصه صبحگاهی، گروه‌بندی‌شده بر اساس نوع، با ساعت سکوت و اقدام مستقیم.';

  @override
  String get p4DigestTitle => 'خلاصه';

  @override
  String get p4DigestEmpty => 'چیزی برای خلاصه نیست. همه‌چیز به‌روز است.';

  @override
  String p4DigestGroupCount(String count) {
    return '$count مورد';
  }

  @override
  String get p4QuietWindow => 'پنجره سکوت';

  @override
  String get p4QuietWindowSub =>
      'اعلان‌ها بین این ساعت‌ها بی‌صدا می‌مانند و در خلاصه صبح می‌آیند.';

  @override
  String get p4QuietFrom => 'از';

  @override
  String get p4QuietTo => 'تا';

  @override
  String get p4QuietEnabled => 'پنجره سکوت روشن';

  @override
  String get p4DigestTime => 'خلاصه ساعت';

  @override
  String get p4NotifSettingsSaved => 'تنظیمات اعلان ذخیره شد';

  @override
  String get p4MarkRead => 'خوانده شد';

  @override
  String get p4OpenAction => 'باز کردن';

  @override
  String get p4Correlation => 'همبستگی';

  @override
  String get p4CorrelationSub =>
      'در خلاصه‌های روزانه‌ات چه چیزهایی با هم حرکت می‌کنند.';

  @override
  String get p4CorrelationStrong => 'قوی';

  @override
  String get p4CorrelationModerate => 'متوسط';

  @override
  String get p4CorrelationWeak => 'ضعیف';

  @override
  String get p4CorrelationEmpty => 'هنوز خلاصه روزانه کافی برای همبستگی نیست.';

  @override
  String get p4YearHeatmap => 'هیت‌مپ سال';

  @override
  String get p4YearHeatmapSub =>
      'هر سلول یک روز شمسی: تسک، تمرکز، عادت و خرج در یک شدت.';

  @override
  String get p4Adherence => 'پایبندی هفتگی';

  @override
  String get p4AdherenceSub =>
      'سهم بلاک‌های برنامه‌ریزی‌شده‌ای که واقعاً نگه داشتی، به تفکیک هفته شمسی. نه شمار خام تسک.';

  @override
  String p4AdherenceScore(String percent) {
    return '$percent نگه داشته شد';
  }

  @override
  String get p4AdherenceShow => 'نمایش امتیاز پایبندی';

  @override
  String get p4AdherenceHidden =>
      'امتیاز پایبندی پنهان است. هر وقت خواستی روشنش کن.';

  @override
  String get p4InsightsPhase4 => 'بوم، اتوماسیون و بینش';

  @override
  String get p4Empty => 'هنوز چیزی اینجا نیست';

  @override
  String get p4Retry => 'تلاش دوباره';

  @override
  String get p4Loading => 'در حال بارگذاری…';

  @override
  String get p4Saved => 'ذخیره شد';

  @override
  String get p4Create => 'ساخت';

  @override
  String get p4Cancel => 'لغو';

  @override
  String get p5NavDayPlan => 'برنامه روز';

  @override
  String get p5NavWeeklyNarrative => 'روایت هفتگی';

  @override
  String get p5NavApprovals => 'تأییدها';

  @override
  String get p5DayPlanTitle => 'برنامه روز هوش مصنوعی';

  @override
  String get p5DayPlanSub =>
      'پیشنهاد قاعده‌محور در پنجره بیداری (۰۸:۰۰ تا ۰۱:۰۰) و ساعت کاری. تا وقتی بلاک‌ها را تأیید نکنی چیزی زمان‌بندی نمی‌شود.';

  @override
  String get p5Generate => 'ساخت پیشنهاد';

  @override
  String get p5Regenerate => 'ساخت دوباره';

  @override
  String get p5AcceptSelected => 'تأیید بلاک‌های انتخاب‌شده';

  @override
  String get p5BlockAccept => 'نگه دار';

  @override
  String get p5BlockReject => 'حذف کن';

  @override
  String get p5BlockTweak => 'تنظیم';

  @override
  String get p5BlockStart => 'شروع (HH:MM)';

  @override
  String get p5BlockMinutes => 'دقیقه';

  @override
  String get p5DayPlanEmpty =>
      'هنوز پیشنهادی نیست. برای امروز بساز؛ قبل از ساخت هر بلاک می‌توانی تنظیم، نگه یا حذفش کنی.';

  @override
  String get p5DayPlanNoBlocks =>
      'برای این روز بلاکی پیشنهاد نشد. تسک‌های باز با برآورد اینجا می‌آیند.';

  @override
  String p5Capacity(String planned, String capacity) {
    return '$planned از $capacity برنامه‌ریزی شده';
  }

  @override
  String get p5OverCapacity => 'بیش از ظرفیت است - یک بلاک را حذف یا کوتاه کن.';

  @override
  String p5AcceptedDone(String count) {
    return '$count بلاک در تقویمت ساخته شد.';
  }

  @override
  String get p5ModeLocal =>
      'قاعده‌محور محلی - کلید ارائه‌دهنده هوش مصنوعی تنظیم نشده';

  @override
  String p5ModePending(String reason) {
    return 'ارائه‌دهنده در انتظار: $reason';
  }

  @override
  String get p5Reason => 'چرا';

  @override
  String get p5Sources => 'منابع';

  @override
  String get p5WeeklyTitle => 'روایت بازبینی هفتگی';

  @override
  String get p5WeeklySub =>
      'روایت هفته شمسی‌ات از تسک، عادت، آدم‌ها و ریال واقعی. هر ادعا به موجودیتش لینک دارد.';

  @override
  String get p5WeeklyEmpty => 'برای این هفته هنوز روایتی نیست.';

  @override
  String get p5WeeklyRefresh => 'تازه‌سازی روایت';

  @override
  String p5SpentRial(String amount) {
    return 'خرج این هفته: $amount';
  }

  @override
  String p5TasksDone(String count) {
    return '$count تسک انجام شد';
  }

  @override
  String get p5ApprovalsTitle => 'تأییدهای هوش مصنوعی';

  @override
  String get p5ApprovalsSub =>
      'اقدام‌هایی که دستیار می‌خواهد اجرا کند. تأیید، اقدام را اجرا و نتیجه‌اش را همین‌جا نشان می‌دهد.';

  @override
  String get p5ApprovalsEmpty =>
      'تأییدی در انتظار نیست. اقدام‌های پیشنهادی قبل از اجرا اینجا می‌آیند.';

  @override
  String p5ApprovalResult(String result) {
    return 'نتیجه: $result';
  }

  @override
  String get p5ApprovalExecuted => 'اجرا شد';

  @override
  String get p5ApprovalRejected => 'رد شد';

  @override
  String get p5ApprovalPending => 'در انتظار';

  @override
  String get p5ChatCitations => 'موجودیت‌های ارجاع‌شده';

  @override
  String p5OpenEntity(String title) {
    return 'باز کردن $title';
  }

  @override
  String p5VoiceLinked(String type, String title) {
    return 'لینک‌شده $type: $title';
  }

  @override
  String p5VoiceConfirmDone(String title) {
    return 'ساخته و لینک شد: $title';
  }

  @override
  String get p5VoicePendingStt =>
      'رونویسی در انتظار است - هنوز ارائه‌دهنده تبدیل گفتار تنظیم نشده. دستور تایپی کار می‌کند.';

  @override
  String get p6NavExport => 'خروجی و اشتراک';

  @override
  String get p6ExportTitle => 'خروجی داده‌هایت';

  @override
  String get p6ExportSub =>
      'همه‌چیز را JSON یا CSV دانلود کن. فایل با نشست واردشده‌ات گرفته می‌شود، نه لینک عمومی.';

  @override
  String get p6ExportJson => 'دانلود JSON';

  @override
  String get p6ExportCsv => 'دانلود CSV';

  @override
  String p6ExportDone(String size) {
    return 'خروجی ذخیره شد ($size بایت).';
  }

  @override
  String get p6ExportClientAssembled =>
      'در خود برنامه از ماژول‌هایت ساخته شد (خروجی سرور در دسترس نبود).';

  @override
  String get p6ShareTitle => 'اشتراک این برد (فقط خواندنی)';

  @override
  String get p6ShareSub =>
      'هر کس لینک را داشته باشد برد را می‌بیند. نمی‌تواند ویرایش کند و هر وقت خواستی لینک را باطل می‌کنی.';

  @override
  String get p6ShareCreate => 'ساخت لینک اشتراک';

  @override
  String get p6ShareCopy => 'کپی لینک';

  @override
  String get p6ShareCopied => 'لینک اشتراک کپی شد';

  @override
  String get p6ShareRevoke => 'ابطال';

  @override
  String get p6ShareRevoked => 'لینک اشتراک باطل شد';

  @override
  String get p6ShareEmpty => 'برای این برد لینک اشتراک فعالی نیست.';

  @override
  String get p6ShareActive => 'لینک فعال';

  @override
  String get p6SharedBoardTitle => 'برد اشتراکی';

  @override
  String get p6ReadOnly => 'فقط خواندنی';

  @override
  String get p6SharedEmpty => 'این برد اشتراکی هنوز کارتی ندارد.';

  @override
  String get p6SharedEdges => 'اتصال‌ها';

  @override
  String get p6BackupTitle => 'پشتیبان و سخت‌سازی';

  @override
  String get p6BackupSub => 'وضعیت پشتیبان، نشست و امنیت که سرور گزارش می‌دهد.';

  @override
  String p6BackupLast(String when) {
    return 'آخرین پشتیبان: $when';
  }

  @override
  String get p6BackupNever => 'هنوز پشتیبانی ثبت نشده';

  @override
  String p6BackupStatus(String status) {
    return 'وضعیت: $status';
  }

  @override
  String get p6BackupPending =>
      'سرور هنوز وضعیت پشتیبان را گزارش نمی‌دهد - پشتیبان را تنظیم‌نشده بدان.';

  @override
  String p6SecuritySessions(String count) {
    return 'نشست‌های فعال: $count';
  }

  @override
  String p6SecurityRefreshCookie(String value) {
    return 'کوکی رفرش: $value';
  }

  @override
  String p6SecurityTwoFactor(String value) {
    return 'احراز دومرحله‌ای: $value';
  }

  @override
  String get p6SecurityUnknown => 'گزارش نشده';

  @override
  String get p6ExportModules =>
      'شامل تسک، پروژه، هدف، عادت، یادداشت، آدم‌ها و مالی (ریال).';

  @override
  String get areasNameHint => 'مثلاً شغل، سلامت، خانواده…';

  @override
  String get areasIconLabel => 'آیکون';

  @override
  String get areasOrderLabel => 'ترتیب';

  @override
  String get areasOrderHint => 'عدد کمتر اول می‌آید';

  @override
  String get areasMoveUp => 'انتقال به بالا';

  @override
  String get areasMoveDown => 'انتقال به پایین';

  @override
  String get areasDescriptionLabel => 'توضیح';

  @override
  String get areasAddProject => 'افزودن پروژه';

  @override
  String get areasAddGoal => 'افزودن هدف';

  @override
  String get areasAddTask => 'افزودن تسک';

  @override
  String get areasAddHabit => 'افزودن عادت';

  @override
  String get areasAddNote => 'افزودن یادداشت';

  @override
  String get areasAddPerson => 'افزودن آدم';

  @override
  String get areasAddTransaction => 'افزودن تراکنش';

  @override
  String get areasFinanceTitle => 'پول این حوزه';

  @override
  String get areasIncome => 'درآمد';

  @override
  String get areasExpense => 'هزینه';

  @override
  String get areasBalance => 'مانده';

  @override
  String get areasBudget => 'بودجه';

  @override
  String get areasAccounts => 'حساب‌ها';

  @override
  String get areasTransactions => 'تراکنش‌ها';

  @override
  String get areasBudgets => 'بودجه‌ها';

  @override
  String get areasEnvelopes => 'پاکت‌ها';

  @override
  String get areasEvents => 'رویدادها';

  @override
  String get areaFilterAll => 'همه حوزه‌ها';

  @override
  String get areaFilterLabel => 'فیلتر بر اساس حوزه';

  @override
  String get areaCreateFirst => 'اولین حوزه‌ات را بساز';

  @override
  String get hubTabOverview => 'نمای کلی';

  @override
  String get hubTabTasks => 'تسک‌ها';

  @override
  String get hubTabMilestones => 'مایلستون‌ها و نودها';

  @override
  String get hubTabFinance => 'مالی';

  @override
  String get hubTabGoals => 'هدف‌ها';

  @override
  String get hubTabPeople => 'آدم‌ها';

  @override
  String get hubTabNotesFiles => 'یادداشت‌ها و فایل‌ها';

  @override
  String get hubTabTimeline => 'خط زمانی';

  @override
  String get hubTabRelated => 'مرتبط‌ها';

  @override
  String get hubHealth => 'سلامت پروژه';

  @override
  String get hubProgress => 'پیشرفت';

  @override
  String get hubBudgetVsActual => 'بودجه در برابر واقعی';

  @override
  String get hubSpent => 'خرج‌شده';

  @override
  String get hubIncome => 'درآمد';

  @override
  String get hubNet => 'خالص';

  @override
  String get hubRemaining => 'باقی‌مانده';

  @override
  String get hubStartDate => 'شروع';

  @override
  String get hubTargetDate => 'هدف زمانی';

  @override
  String get hubAddTask => 'افزودن تسک';

  @override
  String get hubAddIncome => 'افزودن درآمد';

  @override
  String get hubAddExpense => 'افزودن هزینه';

  @override
  String get hubAddBudget => 'افزودن بودجه';

  @override
  String get hubCreateGoal => 'ساخت هدف';

  @override
  String get hubLinkGoal => 'وصل کردن هدف';

  @override
  String get hubAddPerson => 'افزودن آدم';

  @override
  String get hubLinkPerson => 'وصل کردن آدم';

  @override
  String get hubCreateNote => 'ساخت یادداشت';

  @override
  String get hubUploadFile => 'آپلود فایل';

  @override
  String get hubRecentTransactions => 'تراکنش‌های اخیر';

  @override
  String get hubNoTransactions => 'هنوز تراکنشی برای این پروژه نیست.';

  @override
  String get hubTaskBoard => 'بورد';

  @override
  String get hubTaskList => 'لیست';

  @override
  String get hubNoteCreated => 'یادداشت در این پروژه ساخته شد';

  @override
  String get hubNoteTitleHint => 'عنوان یادداشت';

  @override
  String get hubLinkCreated => 'وصل شد';

  @override
  String get hubQuickAdd => 'افزودن سریع';

  @override
  String get directAddTask => 'افزودن تسک';

  @override
  String get directAddNote => 'افزودن یادداشت';

  @override
  String get directAddTransaction => 'افزودن تراکنش';

  @override
  String get directAddProject => 'افزودن پروژه';

  @override
  String get navMore => 'بیشتر';

  @override
  String get navGroupToday => 'امروز و برنامه';

  @override
  String get navGroupWork => 'پروژه‌ها و اهداف';

  @override
  String get navGroupLife => 'زندگی';

  @override
  String get navGroupMoney => 'پول';

  @override
  String get navGroupTools => 'ابزارها و بینش';

  @override
  String get overviewOverdue => 'عقب‌افتاده';

  @override
  String get overviewOnboardingTitle => 'با اولین حوزه‌تان شروع کنید';

  @override
  String get overviewOnboardingBody =>
      'هیچ‌چیز از قبل پر نشده است. برای بخشی از زندگی‌تان که مدیریت می‌کنید یک حوزه بسازید، بعد داخل آن یک پروژه و یک کار اضافه کنید — بقیه از همان‌جا به هم وصل می‌شوند.';

  @override
  String get overviewOnboardingArea => 'اولین حوزه را بسازید';

  @override
  String get overviewOnboardingProject => 'ساخت پروژه';

  @override
  String get overviewOnboardingTask => 'افزودن کار';

  @override
  String get overviewNextActions => 'اقدام‌های بعدی';

  @override
  String get searchShortcutHint => 'جستجو (Ctrl/⌘ K)';

  @override
  String get quickCaptureShortcutHint => 'ثبت سریع (Ctrl/⌘ J)';

  @override
  String get areasEnvelopeTarget => 'هدف پاکت‌ها';

  @override
  String get areasEnvelopeBalance => 'موجودی پاکت‌ها';

  @override
  String get hubTasksByStatus => 'کارها بر اساس وضعیت';

  @override
  String errorCodeLabel(String code) {
    return 'کد خطا: $code';
  }

  @override
  String get pageNotFound => 'صفحه یافت نشد';

  @override
  String get taskMarkDone => 'علامت‌گذاری به‌عنوان انجام‌شده';

  @override
  String get taskMarkNotDone => 'علامت‌گذاری به‌عنوان انجام‌نشده';

  @override
  String get tasksNew => 'کار جدید';

  @override
  String get tasksEdit => 'ویرایش کار';

  @override
  String get tasksCreate => 'ساخت کار';

  @override
  String get tasksDeleteTitle => 'کار حذف شود؟';

  @override
  String tasksDeleteBody(String title) {
    return '«$title» برای همیشه حذف می‌شود و قابل بازگشت نیست.';
  }

  @override
  String get tasksDeleted => 'کار حذف شد';

  @override
  String get tasksTitleRequired => 'عنوان الزامی است';

  @override
  String get tasksEstimateLabel => 'برآورد (دقیقه)';

  @override
  String get tasksEstimateHint => 'مثلاً ۴۵';

  @override
  String get tasksEstimateInvalid =>
      'عدد صحیح دقیقه وارد کنید یا خالی بگذارید.';

  @override
  String get tasksDueDate => 'تاریخ سررسید';

  @override
  String get tasksNoDate => 'بدون تاریخ';

  @override
  String get tasksClearDate => 'پاک کردن تاریخ';

  @override
  String get tasksLoadMore => 'نمایش بیشتر';

  @override
  String tasksTotal(int count) {
    return '$count مورد';
  }

  @override
  String get tasksDescriptionHint => 'یادداشت اختیاری';

  @override
  String get edit => 'ویرایش';

  @override
  String get daftarShab => 'دفترِ شب';

  @override
  String get todayIntentionHint => 'نیت امروزت چیه؟';

  @override
  String get todayPlanDay => 'برنامه‌ریزی روز';

  @override
  String todayDoneOf(String done, String total) {
    return '$done از $total انجام شده';
  }

  @override
  String get todayNextUp => 'قدم بعدی';

  @override
  String get todayThreadTitle => 'نخ امروز';

  @override
  String get palettePlaceholder => 'فرمان، جستجو، یا بپرس…';

  @override
  String get paletteActions => 'اقدام‌ها';

  @override
  String get paletteGoTo => 'رفتن به';

  @override
  String get paletteCreateTask => 'ساخت کار';

  @override
  String get paletteCreateNote => 'ساخت یادداشت';

  @override
  String get paletteAskAi => 'از هوش مصنوعی بپرس';

  @override
  String get paletteFooter => '↑↓ انتخاب · Enter اجرا · Esc بستن';

  @override
  String get shortcutsTitle => 'میانبرهای صفحه‌کلید';

  @override
  String get areasConstellation => 'صورت فلکی زندگی';

  @override
  String get projectNextAction => 'قدم بعدی';

  @override
  String get financeMonthNet => 'خالص این ماه';

  @override
  String get areaRoomPulse => 'نبض حوزه';

  @override
  String areaRoomShare(String percent) {
    return '$percent٪ از سیستم زندگی تو';
  }

  @override
  String areaRoomCreated(String date) {
    return 'ساخته‌شده در $date';
  }

  @override
  String get areaRoomNext => 'اقدام بعدی';

  @override
  String get areaRoomAttention => 'نیاز به توجه';

  @override
  String get areaRoomAllClear => 'همه‌چیز مرتب است؛ چیزی نیاز به توجه ندارد.';

  @override
  String get areaRoomKpis => 'این اتاق در یک نگاه';

  @override
  String get areaKpiProjects => 'پروژه فعال';

  @override
  String get areaKpiOpenTasks => 'کار باز';

  @override
  String get areaKpiOverdue => 'عقب‌افتاده';

  @override
  String get areaKpiDueToday => 'سررسید امروز';

  @override
  String get areaKpiGoals => 'پیشرفت هدف‌ها';

  @override
  String get areaKpiHabits => 'عادت‌های امروز';

  @override
  String get areaKpiStreak => 'بهترین زنجیره';

  @override
  String get areaKpiMonthNet => 'خالص این ماه شمسی';

  @override
  String get areaKpiPeople => 'آدم‌ها';

  @override
  String get areaKpiNotes => 'یادداشت‌ها';

  @override
  String get areaKpiEvents => 'رویدادهای پیش رو';

  @override
  String get areaLensOverview => 'نمای کلی';

  @override
  String get areaLensWork => 'کار';

  @override
  String get areaLensMoney => 'پول';

  @override
  String get areaLensLife => 'زندگی';

  @override
  String get areaLensTimeline => 'تایم‌لاین';

  @override
  String get areaChartActivity => 'فعالیت — ۱۲ هفته اخیر';

  @override
  String get areaChartFinance => 'پول — ۶ ماه شمسی اخیر';

  @override
  String get areaChartTasks => 'کارهای تمام‌شده هر هفته';

  @override
  String get areaChartDistribution => 'چه چیزهایی اینجا زندگی می‌کنند';

  @override
  String get areaChartHeatmap => 'تیک عادت‌ها — ۱۲ هفته';

  @override
  String get areaPulseThriving => 'سرحال';

  @override
  String get areaPulseSteady => 'پایدار';

  @override
  String get areaPulseStrained => 'تحت فشار';

  @override
  String get areaPulseCritical => 'بحرانی';

  @override
  String get areaPulseNone =>
      'هنوز سیگنالی نیست؛ چیزی اضافه کن تا نبض شروع شود.';

  @override
  String get areaPulseTasks => 'کارها';

  @override
  String get areaPulseProjects => 'پروژه‌ها';

  @override
  String get areaPulseGoals => 'هدف‌ها';

  @override
  String get areaPulseHabits => 'عادت‌ها';

  @override
  String get areaPulseBudget => 'بودجه';

  @override
  String get areaAttOverdue => 'کار عقب‌افتاده';

  @override
  String get areaAttDeadline => 'سررسید نزدیک';

  @override
  String get areaAttStalled => 'پروژه خوابیده';

  @override
  String get areaAttBudget => 'فشار بودجه';

  @override
  String get areaAttStaleContact => 'مدت‌هاست تماس نگرفته‌ای';

  @override
  String get areaAttKr => 'نتیجه کلیدی نیاز به چک‌این دارد';

  @override
  String get areaAttDueToday => 'سررسید امروز';

  @override
  String areaDaysAgo(String days) {
    return '$days روز';
  }

  @override
  String areaDaysLeft(String days) {
    return 'تا $days روز دیگر';
  }

  @override
  String get areaEmptyProjects =>
      'هنوز پروژه‌ای اینجا نیست؛ اولین را در همین اتاق بساز.';

  @override
  String get areaEmptyGoals =>
      'هنوز هدفی اینجا نیست؛ اولین نتیجه این اتاق را تعیین کن.';

  @override
  String get areaEmptyTasks => 'کار بازی نیست؛ قدم بعدی را ثبت کن.';

  @override
  String get areaEmptyHabits =>
      'هنوز عادتی اینجا نیست؛ یک تیک روزانه کوچک شروع کن.';

  @override
  String get areaEmptyPeople =>
      'هنوز کسی اینجا نیست؛ آدم‌های این اتاق را اضافه کن.';

  @override
  String get areaEmptyNotes => 'هنوز یادداشتی نیست؛ اولین فکر را بنویس.';

  @override
  String get areaEmptyEvents => 'در دو هفته آینده چیزی زمان‌بندی نشده.';

  @override
  String get areaEmptyFinance =>
      'هنوز گردش پولی نیست؛ اولین هزینه یا درآمد را ثبت کن.';

  @override
  String get areaEmptyTimeline =>
      'هنوز فعالیتی نیست؛ هر کاری اینجا بکنی دیده می‌شود.';

  @override
  String get areaMoneyRiver => 'رود پول';

  @override
  String get areaBudgetPressure => 'بودجه مصرف‌شده این ماه';

  @override
  String get areaEnvelopeProgress => 'پاکت‌ها';

  @override
  String get areaHabitDoneToday => 'امروز انجام شد';

  @override
  String areaLastContact(String date) {
    return 'آخرین تماس $date';
  }

  @override
  String get areaNeverContacted => 'بدون تماس';

  @override
  String areaOpenPromises(String count) {
    return '$count قول باز';
  }

  @override
  String areaStalledBadge(String days) {
    return 'خوابیده $days روز';
  }

  @override
  String get areaHealthOnTrack => 'در مسیر';

  @override
  String get areaHealthAtRisk => 'در خطر';

  @override
  String get areaHealthDone => 'تمام‌شده';

  @override
  String get areaTasksBoard => 'کارهای باز';

  @override
  String get areaCompleteTask => 'انجام شد';

  @override
  String get areaArchive => 'بایگانی حوزه';

  @override
  String get areaUnarchive => 'خروج از بایگانی';

  @override
  String get areaIncomeMonth => 'درآمد این ماه';

  @override
  String get areaExpenseMonth => 'هزینه این ماه';

  @override
  String get settingsTokensTitle => 'توکن‌های دسترسی (MCP / API)';

  @override
  String get settingsTokensHint =>
      'توکن به Muse و دیگر کلاینت‌های MCP اجازه می‌دهد Personal OS شما را بخوانند یا به‌روزرسانی کنند. راز توکن فقط یک بار نشان داده می‌شود.';

  @override
  String get settingsTokensEmpty => 'هنوز توکن دسترسی ندارید.';

  @override
  String get settingsTokenCreate => 'ساخت توکن';

  @override
  String get settingsTokenName => 'نام توکن';

  @override
  String get settingsTokenNameHint => 'مثلاً Muse MCP';

  @override
  String get settingsTokenWrite => 'اجازه نوشتن (ساخت/ویرایش)';

  @override
  String get settingsTokenExpiry => 'انقضا';

  @override
  String get settingsTokenExpiry30 => '۳۰ روز';

  @override
  String get settingsTokenExpiry90 => '۹۰ روز';

  @override
  String get settingsTokenExpiry365 => '۱ سال';

  @override
  String get settingsTokenExpiryNever => 'بدون انقضا';

  @override
  String get settingsTokenCreatedTitle => 'توکن را همین حالا کپی کنید';

  @override
  String get settingsTokenCreatedBody =>
      'این راز فقط یک بار نشان داده می‌شود و قابل بازیابی نیست. آن را در صفحه امن اتصال وارد کنید، هرگز در چت نفرستید.';

  @override
  String get settingsTokenCopy => 'کپی';

  @override
  String get settingsTokenCopied => 'توکن کپی شد.';

  @override
  String get settingsTokenRevoke => 'لغو';

  @override
  String get settingsTokenRevokeTitle => 'این توکن لغو شود؟';

  @override
  String get settingsTokenRevokeBody =>
      'کلاینت‌هایی که از آن استفاده می‌کنند فوراً دسترسی را از دست می‌دهند.';

  @override
  String get settingsTokenRevoked => 'توکن لغو شد.';

  @override
  String get settingsTokenReadOnly => 'فقط خواندن';

  @override
  String get settingsTokenReadWrite => 'خواندن + نوشتن';

  @override
  String get settingsTokenLastUsed => 'آخرین استفاده';

  @override
  String get settingsTokenNeverUsed => 'استفاده نشده';

  @override
  String get settingsTokenExpires => 'انقضا';

  @override
  String get settingsTokenInactive => 'غیرفعال';
}
