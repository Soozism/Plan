import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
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
/// import 'generated/app_localizations.dart';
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
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fa')
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Personal OS'**
  String get appName;

  /// No description provided for @navOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get navOverview;

  /// No description provided for @navPlanner.
  ///
  /// In en, this message translates to:
  /// **'Planner'**
  String get navPlanner;

  /// No description provided for @navMyDay.
  ///
  /// In en, this message translates to:
  /// **'My Day'**
  String get navMyDay;

  /// No description provided for @navCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get navCalendar;

  /// No description provided for @navTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get navTasks;

  /// No description provided for @navInbox.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get navInbox;

  /// No description provided for @navProjects.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get navProjects;

  /// No description provided for @navPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get navPeople;

  /// No description provided for @navFinance.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get navFinance;

  /// No description provided for @navAi.
  ///
  /// In en, this message translates to:
  /// **'AI Assistant'**
  String get navAi;

  /// No description provided for @navInsights.
  ///
  /// In en, this message translates to:
  /// **'Insights & Reports'**
  String get navInsights;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @searchPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Search everything…'**
  String get searchPlaceholder;

  /// No description provided for @quickCapture.
  ///
  /// In en, this message translates to:
  /// **'Quick capture'**
  String get quickCapture;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @accountMenu.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountMenu;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @expandSidebar.
  ///
  /// In en, this message translates to:
  /// **'Expand sidebar'**
  String get expandSidebar;

  /// No description provided for @collapseSidebar.
  ///
  /// In en, this message translates to:
  /// **'Collapse sidebar'**
  String get collapseSidebar;

  /// No description provided for @openNavigation.
  ///
  /// In en, this message translates to:
  /// **'Open navigation'**
  String get openNavigation;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to your Personal OS.'**
  String get loginSubtitle;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signingIn.
  ///
  /// In en, this message translates to:
  /// **'Signing in…'**
  String get signingIn;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @noAccount.
  ///
  /// In en, this message translates to:
  /// **'New here?'**
  String get noAccount;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get createAccount;

  /// No description provided for @registerTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get registerTitle;

  /// No description provided for @registerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'One owner, one workspace.'**
  String get registerSubtitle;

  /// No description provided for @firstNameLabel.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get firstNameLabel;

  /// No description provided for @lastNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get lastNameLabel;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPasswordLabel;

  /// No description provided for @registerCta.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get registerCta;

  /// No description provided for @haveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get haveAccount;

  /// No description provided for @signInInstead.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInInstead;

  /// No description provided for @registerCheckEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your email'**
  String get registerCheckEmailTitle;

  /// No description provided for @registerCheckEmailBody.
  ///
  /// In en, this message translates to:
  /// **'We sent a verification link to {email}. Open it, then sign in.'**
  String registerCheckEmailBody(String email);

  /// No description provided for @verifyEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Verifying your email'**
  String get verifyEmailTitle;

  /// No description provided for @verifyEmailSuccess.
  ///
  /// In en, this message translates to:
  /// **'Your email is verified. You can sign in now.'**
  String get verifyEmailSuccess;

  /// No description provided for @verifyEmailFailed.
  ///
  /// In en, this message translates to:
  /// **'This verification link is invalid or has expired.'**
  String get verifyEmailFailed;

  /// No description provided for @resetPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get resetPasswordTitle;

  /// No description provided for @resetPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and we will send a reset link.'**
  String get resetPasswordSubtitle;

  /// No description provided for @sendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get sendResetLink;

  /// No description provided for @resetSent.
  ///
  /// In en, this message translates to:
  /// **'If that email exists, a reset link is on its way.'**
  String get resetSent;

  /// No description provided for @newPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPasswordLabel;

  /// No description provided for @resetPasswordCta.
  ///
  /// In en, this message translates to:
  /// **'Set new password'**
  String get resetPasswordCta;

  /// No description provided for @passwordResetDone.
  ///
  /// In en, this message translates to:
  /// **'Password updated. Sign in with your new password.'**
  String get passwordResetDone;

  /// No description provided for @backToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get backToSignIn;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'This module is not wired up yet in this build.'**
  String get comingSoon;

  /// No description provided for @backToOverview.
  ///
  /// In en, this message translates to:
  /// **'Back to overview'**
  String get backToOverview;

  /// No description provided for @errorNetworkUnavailable.
  ///
  /// In en, this message translates to:
  /// **'You appear to be offline. Check your connection and try again.'**
  String get errorNetworkUnavailable;

  /// No description provided for @errorTimeout.
  ///
  /// In en, this message translates to:
  /// **'The server took too long to respond.'**
  String get errorTimeout;

  /// No description provided for @errorSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Please sign in again.'**
  String get errorSessionExpired;

  /// No description provided for @errorUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'Please sign in to continue.'**
  String get errorUnauthorized;

  /// No description provided for @errorForbidden.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have access to this.'**
  String get errorForbidden;

  /// No description provided for @errorNotFound.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find that.'**
  String get errorNotFound;

  /// No description provided for @errorValidationFailed.
  ///
  /// In en, this message translates to:
  /// **'Please fix the highlighted fields.'**
  String get errorValidationFailed;

  /// No description provided for @errorConflict.
  ///
  /// In en, this message translates to:
  /// **'That conflicts with the current state. Refresh and try again.'**
  String get errorConflict;

  /// No description provided for @errorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a moment and try again.'**
  String get errorRateLimited;

  /// No description provided for @errorServer.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong on our side. Try again.'**
  String get errorServer;

  /// No description provided for @errorBusinessRule.
  ///
  /// In en, this message translates to:
  /// **'That action isn\'t allowed.'**
  String get errorBusinessRule;

  /// No description provided for @errorBackendUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This feature isn\'t available on the server yet.'**
  String get errorBackendUnavailable;

  /// No description provided for @errorUnexpected.
  ///
  /// In en, this message translates to:
  /// **'Something unexpected happened.'**
  String get errorUnexpected;

  /// No description provided for @validationEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address.'**
  String get validationEmailRequired;

  /// No description provided for @validationEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get validationEmailInvalid;

  /// No description provided for @validationPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get validationPasswordRequired;

  /// No description provided for @validationPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters.'**
  String get validationPasswordShort;

  /// No description provided for @validationPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords don\'t match.'**
  String get validationPasswordMismatch;

  /// No description provided for @overviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overviewTitle;

  /// No description provided for @overviewSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your day at a glance.'**
  String get overviewSubtitle;

  /// No description provided for @overviewGreetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get overviewGreetingMorning;

  /// No description provided for @overviewGreetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get overviewGreetingAfternoon;

  /// No description provided for @overviewGreetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get overviewGreetingEvening;

  /// No description provided for @overviewTodayTasks.
  ///
  /// In en, this message translates to:
  /// **'Today\'s tasks'**
  String get overviewTodayTasks;

  /// No description provided for @overviewUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get overviewUpcoming;

  /// No description provided for @overviewBackendNotice.
  ///
  /// In en, this message translates to:
  /// **'Dashboard widgets load from the analytics aggregate.'**
  String get overviewBackendNotice;

  /// No description provided for @overviewEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing scheduled today'**
  String get overviewEmptyTitle;

  /// No description provided for @overviewEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'When you add tasks or events they will show up here.'**
  String get overviewEmptyBody;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @calendarNewEvent.
  ///
  /// In en, this message translates to:
  /// **'New event'**
  String get calendarNewEvent;

  /// No description provided for @calendarNewBlock.
  ///
  /// In en, this message translates to:
  /// **'New time block'**
  String get calendarNewBlock;

  /// No description provided for @calendarEditEvent.
  ///
  /// In en, this message translates to:
  /// **'Edit event'**
  String get calendarEditEvent;

  /// No description provided for @calendarEditBlock.
  ///
  /// In en, this message translates to:
  /// **'Edit time block'**
  String get calendarEditBlock;

  /// No description provided for @calendarDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get calendarDay;

  /// No description provided for @calendarWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get calendarWeek;

  /// No description provided for @calendarMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get calendarMonth;

  /// No description provided for @calendarToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get calendarToday;

  /// No description provided for @calendarPrev.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get calendarPrev;

  /// No description provided for @calendarNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get calendarNext;

  /// No description provided for @calendarNoItems.
  ///
  /// In en, this message translates to:
  /// **'No items'**
  String get calendarNoItems;

  /// No description provided for @calendarEvents.
  ///
  /// In en, this message translates to:
  /// **'events'**
  String get calendarEvents;

  /// No description provided for @calendarBlocks.
  ///
  /// In en, this message translates to:
  /// **'blocks'**
  String get calendarBlocks;

  /// No description provided for @calendarTimeBlock.
  ///
  /// In en, this message translates to:
  /// **'Time block'**
  String get calendarTimeBlock;

  /// No description provided for @calendarAllDay.
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get calendarAllDay;

  /// No description provided for @calendarEventTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get calendarEventTitle;

  /// No description provided for @calendarDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get calendarDescription;

  /// No description provided for @calendarLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get calendarLocation;

  /// No description provided for @calendarEventType.
  ///
  /// In en, this message translates to:
  /// **'Event type'**
  String get calendarEventType;

  /// No description provided for @calendarStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get calendarStart;

  /// No description provided for @calendarEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get calendarEnd;

  /// No description provided for @calendarPickTime.
  ///
  /// In en, this message translates to:
  /// **'Pick date/time'**
  String get calendarPickTime;

  /// No description provided for @calendarCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get calendarCreate;

  /// No description provided for @calendarCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get calendarCompleted;

  /// No description provided for @calendarTaskId.
  ///
  /// In en, this message translates to:
  /// **'Task ID (optional)'**
  String get calendarTaskId;

  /// No description provided for @calendarTaskIdHint.
  ///
  /// In en, this message translates to:
  /// **'Paste a task ID to link this block'**
  String get calendarTaskIdHint;

  /// No description provided for @calendarDeleteEventTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete event?'**
  String get calendarDeleteEventTitle;

  /// No description provided for @calendarDeleteEventBody.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" will be permanently deleted.'**
  String calendarDeleteEventBody(String title);

  /// No description provided for @calendarDeleteBlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete time block?'**
  String get calendarDeleteBlockTitle;

  /// No description provided for @calendarDeleteBlockBody.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" will be permanently deleted.'**
  String calendarDeleteBlockBody(String title);

  /// No description provided for @calendarEventDeleted.
  ///
  /// In en, this message translates to:
  /// **'Event deleted'**
  String get calendarEventDeleted;

  /// No description provided for @calendarBlockDeleted.
  ///
  /// In en, this message translates to:
  /// **'Time block deleted'**
  String get calendarBlockDeleted;

  /// No description provided for @calendarEndAfterStart.
  ///
  /// In en, this message translates to:
  /// **'End must be after start.'**
  String get calendarEndAfterStart;

  /// No description provided for @eventTypePersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get eventTypePersonal;

  /// No description provided for @eventTypeWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get eventTypeWork;

  /// No description provided for @eventTypeMeeting.
  ///
  /// In en, this message translates to:
  /// **'Meeting'**
  String get eventTypeMeeting;

  /// No description provided for @eventTypeDeadline.
  ///
  /// In en, this message translates to:
  /// **'Deadline'**
  String get eventTypeDeadline;

  /// No description provided for @eventTypeReminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get eventTypeReminder;

  /// No description provided for @eventTypeBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get eventTypeBlocked;

  /// No description provided for @eventTypeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get eventTypeOther;

  /// No description provided for @inboxSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Capture now, process later.'**
  String get inboxSubtitle;

  /// No description provided for @inboxNewTask.
  ///
  /// In en, this message translates to:
  /// **'New inbox task'**
  String get inboxNewTask;

  /// No description provided for @inboxEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Inbox is clear'**
  String get inboxEmptyTitle;

  /// No description provided for @inboxEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Tasks captured as inbox will appear here for triage.'**
  String get inboxEmptyBody;

  /// No description provided for @inboxMoveToTodo.
  ///
  /// In en, this message translates to:
  /// **'To do'**
  String get inboxMoveToTodo;

  /// No description provided for @inboxMoveToInProgress.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get inboxMoveToInProgress;

  /// No description provided for @inboxMoveToDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get inboxMoveToDone;

  /// No description provided for @projectsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Plan and track projects, nodes and milestones.'**
  String get projectsSubtitle;

  /// No description provided for @projectsNew.
  ///
  /// In en, this message translates to:
  /// **'New project'**
  String get projectsNew;

  /// No description provided for @projectsCreate.
  ///
  /// In en, this message translates to:
  /// **'Create project'**
  String get projectsCreate;

  /// No description provided for @projectsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search projects…'**
  String get projectsSearchHint;

  /// No description provided for @projectsAllStatuses.
  ///
  /// In en, this message translates to:
  /// **'All statuses'**
  String get projectsAllStatuses;

  /// No description provided for @projectsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No projects yet'**
  String get projectsEmptyTitle;

  /// No description provided for @projectsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create your first project to break work into nodes and milestones.'**
  String get projectsEmptyBody;

  /// No description provided for @projectsEmptyFilteredTitle.
  ///
  /// In en, this message translates to:
  /// **'No projects match these filters'**
  String get projectsEmptyFilteredTitle;

  /// No description provided for @projectsEmptyFilteredBody.
  ///
  /// In en, this message translates to:
  /// **'Try a different search or status.'**
  String get projectsEmptyFilteredBody;

  /// No description provided for @projectsClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get projectsClearFilters;

  /// No description provided for @projectsDeleted.
  ///
  /// In en, this message translates to:
  /// **'Project deleted'**
  String get projectsDeleted;

  /// No description provided for @projectsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete project?'**
  String get projectsDeleteTitle;

  /// No description provided for @projectsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" will be permanently deleted, along with its nodes and milestones.'**
  String projectsDeleteBody(String title);

  /// No description provided for @projectCreated.
  ///
  /// In en, this message translates to:
  /// **'Project created'**
  String get projectCreated;

  /// No description provided for @projectSaved.
  ///
  /// In en, this message translates to:
  /// **'Project saved'**
  String get projectSaved;

  /// No description provided for @projectEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit project'**
  String get projectEdit;

  /// No description provided for @projectTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get projectTitleLabel;

  /// No description provided for @projectDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get projectDescriptionLabel;

  /// No description provided for @projectStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get projectStatusLabel;

  /// No description provided for @projectPriorityLabel.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get projectPriorityLabel;

  /// No description provided for @projectStartDate.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get projectStartDate;

  /// No description provided for @projectTargetDate.
  ///
  /// In en, this message translates to:
  /// **'Target date'**
  String get projectTargetDate;

  /// No description provided for @projectNoDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get projectNoDate;

  /// No description provided for @projectClearDate.
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get projectClearDate;

  /// No description provided for @projectCompleteAction.
  ///
  /// In en, this message translates to:
  /// **'Mark complete'**
  String get projectCompleteAction;

  /// No description provided for @projectCancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel project'**
  String get projectCancelAction;

  /// No description provided for @projectCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Complete project?'**
  String get projectCompleteTitle;

  /// No description provided for @projectCompleteBody.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" will be marked as completed.'**
  String projectCompleteBody(String title);

  /// No description provided for @projectCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel project?'**
  String get projectCancelTitle;

  /// No description provided for @projectCancelBody.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" will be marked as cancelled.'**
  String projectCancelBody(String title);

  /// No description provided for @projectCompleted.
  ///
  /// In en, this message translates to:
  /// **'Project completed'**
  String get projectCompleted;

  /// No description provided for @projectCancelled.
  ///
  /// In en, this message translates to:
  /// **'Project cancelled'**
  String get projectCancelled;

  /// No description provided for @projectBack.
  ///
  /// In en, this message translates to:
  /// **'Back to projects'**
  String get projectBack;

  /// No description provided for @projectActions.
  ///
  /// In en, this message translates to:
  /// **'Project actions'**
  String get projectActions;

  /// No description provided for @projectProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get projectProgressTitle;

  /// No description provided for @projectOverallProgress.
  ///
  /// In en, this message translates to:
  /// **'Overall progress'**
  String get projectOverallProgress;

  /// No description provided for @projectProgressNodes.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} nodes done'**
  String projectProgressNodes(int done, int total);

  /// No description provided for @projectProgressMilestones.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} milestones done'**
  String projectProgressMilestones(int done, int total);

  /// No description provided for @projectNodesTitle.
  ///
  /// In en, this message translates to:
  /// **'Nodes'**
  String get projectNodesTitle;

  /// No description provided for @projectMilestonesTitle.
  ///
  /// In en, this message translates to:
  /// **'Milestones'**
  String get projectMilestonesTitle;

  /// No description provided for @projectAddNode.
  ///
  /// In en, this message translates to:
  /// **'Add node'**
  String get projectAddNode;

  /// No description provided for @projectAddChildNode.
  ///
  /// In en, this message translates to:
  /// **'Add child node'**
  String get projectAddChildNode;

  /// No description provided for @projectEditNode.
  ///
  /// In en, this message translates to:
  /// **'Edit node'**
  String get projectEditNode;

  /// No description provided for @projectNodeNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get projectNodeNameLabel;

  /// No description provided for @projectNodeDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get projectNodeDescriptionLabel;

  /// No description provided for @projectNodeStageLabel.
  ///
  /// In en, this message translates to:
  /// **'Stage'**
  String get projectNodeStageLabel;

  /// No description provided for @projectNodeDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete node?'**
  String get projectNodeDeleteTitle;

  /// No description provided for @projectNodeDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" and its child nodes will be permanently deleted.'**
  String projectNodeDeleteBody(String name);

  /// No description provided for @projectNodeDeleted.
  ///
  /// In en, this message translates to:
  /// **'Node deleted'**
  String get projectNodeDeleted;

  /// No description provided for @projectNodeSaved.
  ///
  /// In en, this message translates to:
  /// **'Node saved'**
  String get projectNodeSaved;

  /// No description provided for @projectNodeDeactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get projectNodeDeactivate;

  /// No description provided for @projectNodeActivate.
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get projectNodeActivate;

  /// No description provided for @projectNodeActions.
  ///
  /// In en, this message translates to:
  /// **'Node actions'**
  String get projectNodeActions;

  /// No description provided for @projectNodeCount.
  ///
  /// In en, this message translates to:
  /// **'{count} nodes'**
  String projectNodeCount(int count);

  /// No description provided for @projectMilestoneCount.
  ///
  /// In en, this message translates to:
  /// **'{count} milestones'**
  String projectMilestoneCount(int count);

  /// No description provided for @projectInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get projectInactive;

  /// No description provided for @projectExpand.
  ///
  /// In en, this message translates to:
  /// **'Expand'**
  String get projectExpand;

  /// No description provided for @projectCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get projectCollapse;

  /// No description provided for @projectNodesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No nodes yet'**
  String get projectNodesEmpty;

  /// No description provided for @projectNodesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add nodes to break the project into parts.'**
  String get projectNodesEmptyBody;

  /// No description provided for @projectStatusIdea.
  ///
  /// In en, this message translates to:
  /// **'Idea'**
  String get projectStatusIdea;

  /// No description provided for @projectStatusResearch.
  ///
  /// In en, this message translates to:
  /// **'Research'**
  String get projectStatusResearch;

  /// No description provided for @projectStatusPlanning.
  ///
  /// In en, this message translates to:
  /// **'Planning'**
  String get projectStatusPlanning;

  /// No description provided for @projectStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get projectStatusInProgress;

  /// No description provided for @projectStatusTesting.
  ///
  /// In en, this message translates to:
  /// **'Testing'**
  String get projectStatusTesting;

  /// No description provided for @projectStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get projectStatusCompleted;

  /// No description provided for @projectStatusOnHold.
  ///
  /// In en, this message translates to:
  /// **'On hold'**
  String get projectStatusOnHold;

  /// No description provided for @projectStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get projectStatusCancelled;

  /// No description provided for @projectPriorityLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get projectPriorityLow;

  /// No description provided for @projectPriorityMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get projectPriorityMedium;

  /// No description provided for @projectPriorityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get projectPriorityHigh;

  /// No description provided for @projectPriorityUrgent.
  ///
  /// In en, this message translates to:
  /// **'Urgent'**
  String get projectPriorityUrgent;

  /// No description provided for @milestoneStatusNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get milestoneStatusNotStarted;

  /// No description provided for @milestoneStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get milestoneStatusInProgress;

  /// No description provided for @milestoneStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get milestoneStatusCompleted;

  /// No description provided for @milestoneStatusOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get milestoneStatusOverdue;

  /// No description provided for @milestoneStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get milestoneStatusCancelled;

  /// No description provided for @workflowStageBacklog.
  ///
  /// In en, this message translates to:
  /// **'Backlog'**
  String get workflowStageBacklog;

  /// No description provided for @workflowStageTodo.
  ///
  /// In en, this message translates to:
  /// **'To do'**
  String get workflowStageTodo;

  /// No description provided for @workflowStageInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get workflowStageInProgress;

  /// No description provided for @workflowStageReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get workflowStageReview;

  /// No description provided for @workflowStageDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get workflowStageDone;

  /// No description provided for @projectAddMilestone.
  ///
  /// In en, this message translates to:
  /// **'Add milestone'**
  String get projectAddMilestone;

  /// No description provided for @projectEditMilestone.
  ///
  /// In en, this message translates to:
  /// **'Edit milestone'**
  String get projectEditMilestone;

  /// No description provided for @projectMilestoneTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get projectMilestoneTitleLabel;

  /// No description provided for @projectMilestoneDueLabel.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get projectMilestoneDueLabel;

  /// No description provided for @projectMilestoneStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get projectMilestoneStatusLabel;

  /// No description provided for @projectMilestoneDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete milestone?'**
  String get projectMilestoneDeleteTitle;

  /// No description provided for @projectMilestoneDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" will be permanently deleted.'**
  String projectMilestoneDeleteBody(String title);

  /// No description provided for @projectMilestoneDeleted.
  ///
  /// In en, this message translates to:
  /// **'Milestone deleted'**
  String get projectMilestoneDeleted;

  /// No description provided for @projectMilestoneSaved.
  ///
  /// In en, this message translates to:
  /// **'Milestone saved'**
  String get projectMilestoneSaved;

  /// No description provided for @projectMilestoneCompleted.
  ///
  /// In en, this message translates to:
  /// **'Milestone completed'**
  String get projectMilestoneCompleted;

  /// No description provided for @projectMilestoneCancelled.
  ///
  /// In en, this message translates to:
  /// **'Milestone cancelled'**
  String get projectMilestoneCancelled;

  /// No description provided for @projectMilestoneCompleteAction.
  ///
  /// In en, this message translates to:
  /// **'Mark complete'**
  String get projectMilestoneCompleteAction;

  /// No description provided for @projectMilestoneCancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel milestone'**
  String get projectMilestoneCancelAction;

  /// No description provided for @projectMilestoneActions.
  ///
  /// In en, this message translates to:
  /// **'Milestone actions'**
  String get projectMilestoneActions;

  /// No description provided for @projectMilestonesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No milestones yet'**
  String get projectMilestonesEmpty;

  /// No description provided for @projectMilestonesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add checkpoints with due dates to track the project.'**
  String get projectMilestonesEmptyBody;

  /// No description provided for @peopleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Contacts, groups, availability and interaction history.'**
  String get peopleSubtitle;

  /// No description provided for @peopleNew.
  ///
  /// In en, this message translates to:
  /// **'New contact'**
  String get peopleNew;

  /// No description provided for @peopleCreate.
  ///
  /// In en, this message translates to:
  /// **'Create contact'**
  String get peopleCreate;

  /// No description provided for @peopleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit contact'**
  String get peopleEdit;

  /// No description provided for @peopleSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search contacts'**
  String get peopleSearchHint;

  /// No description provided for @peopleFilterTooltip.
  ///
  /// In en, this message translates to:
  /// **'Filter contacts'**
  String get peopleFilterTooltip;

  /// No description provided for @peopleFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All contacts'**
  String get peopleFilterAll;

  /// No description provided for @peopleFilterFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get peopleFilterFavorites;

  /// No description provided for @peopleFilterArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get peopleFilterArchived;

  /// No description provided for @peopleClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get peopleClearFilters;

  /// No description provided for @peopleUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Unnamed contact'**
  String get peopleUnnamed;

  /// No description provided for @peopleActions.
  ///
  /// In en, this message translates to:
  /// **'Contact actions'**
  String get peopleActions;

  /// No description provided for @peopleArchiveAction.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get peopleArchiveAction;

  /// No description provided for @peopleUnarchiveAction.
  ///
  /// In en, this message translates to:
  /// **'Unarchive'**
  String get peopleUnarchiveAction;

  /// No description provided for @peopleArchivedBadge.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get peopleArchivedBadge;

  /// No description provided for @peopleArchivedToast.
  ///
  /// In en, this message translates to:
  /// **'Contact archived'**
  String get peopleArchivedToast;

  /// No description provided for @peopleUnarchivedToast.
  ///
  /// In en, this message translates to:
  /// **'Contact unarchived'**
  String get peopleUnarchivedToast;

  /// No description provided for @peopleDeleted.
  ///
  /// In en, this message translates to:
  /// **'Contact deleted'**
  String get peopleDeleted;

  /// No description provided for @peopleCreated.
  ///
  /// In en, this message translates to:
  /// **'Contact created'**
  String get peopleCreated;

  /// No description provided for @peopleSaved.
  ///
  /// In en, this message translates to:
  /// **'Contact saved'**
  String get peopleSaved;

  /// No description provided for @peopleDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete contact?'**
  String get peopleDeleteTitle;

  /// No description provided for @peopleDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Delete {name} and all of their history? This cannot be undone.'**
  String peopleDeleteBody(String name);

  /// No description provided for @peopleFirstNameLabel.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get peopleFirstNameLabel;

  /// No description provided for @peopleLastNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get peopleLastNameLabel;

  /// No description provided for @peopleEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get peopleEmailLabel;

  /// No description provided for @peoplePhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get peoplePhoneLabel;

  /// No description provided for @peopleAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get peopleAddressLabel;

  /// No description provided for @peopleBirthdayLabel.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get peopleBirthdayLabel;

  /// No description provided for @peopleTimezoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Timezone'**
  String get peopleTimezoneLabel;

  /// No description provided for @peopleRelationshipLabel.
  ///
  /// In en, this message translates to:
  /// **'Relationship'**
  String get peopleRelationshipLabel;

  /// No description provided for @peopleDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get peopleDescriptionLabel;

  /// No description provided for @peopleNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get peopleNotesLabel;

  /// No description provided for @peopleFavoriteLabel.
  ///
  /// In en, this message translates to:
  /// **'Favorite'**
  String get peopleFavoriteLabel;

  /// No description provided for @peopleFirstNameRequired.
  ///
  /// In en, this message translates to:
  /// **'First name is required'**
  String get peopleFirstNameRequired;

  /// No description provided for @peopleLastNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Last name is required'**
  String get peopleLastNameRequired;

  /// No description provided for @peopleFavoriteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get peopleFavoriteTooltip;

  /// No description provided for @peopleUnfavoriteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get peopleUnfavoriteTooltip;

  /// No description provided for @peopleBack.
  ///
  /// In en, this message translates to:
  /// **'Back to people'**
  String get peopleBack;

  /// No description provided for @peopleOverviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get peopleOverviewTitle;

  /// No description provided for @peopleOverviewEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No details yet'**
  String get peopleOverviewEmptyTitle;

  /// No description provided for @peopleOverviewEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Edit this contact to add contact details and notes.'**
  String get peopleOverviewEmptyBody;

  /// No description provided for @peopleEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No contacts yet'**
  String get peopleEmptyTitle;

  /// No description provided for @peopleEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add people you interact with to track context, events and follow-ups.'**
  String get peopleEmptyBody;

  /// No description provided for @peopleEmptyFilteredTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching contacts'**
  String get peopleEmptyFilteredTitle;

  /// No description provided for @peopleEmptyFilteredBody.
  ///
  /// In en, this message translates to:
  /// **'Try a different search or filter.'**
  String get peopleEmptyFilteredBody;

  /// No description provided for @peopleInteractionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Interactions'**
  String get peopleInteractionsTitle;

  /// No description provided for @peopleInteractionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No interactions yet'**
  String get peopleInteractionsEmpty;

  /// No description provided for @peopleInteractionsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Log calls, meetings and notes to build a history.'**
  String get peopleInteractionsEmptyBody;

  /// No description provided for @peopleAddInteraction.
  ///
  /// In en, this message translates to:
  /// **'Add interaction'**
  String get peopleAddInteraction;

  /// No description provided for @peopleEditInteraction.
  ///
  /// In en, this message translates to:
  /// **'Edit interaction'**
  String get peopleEditInteraction;

  /// No description provided for @peopleInteractionTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get peopleInteractionTitleLabel;

  /// No description provided for @peopleInteractionTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Title is required'**
  String get peopleInteractionTitleRequired;

  /// No description provided for @peopleInteractionTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Interaction type'**
  String get peopleInteractionTypeLabel;

  /// No description provided for @peopleInteractionFollowUpLabel.
  ///
  /// In en, this message translates to:
  /// **'Follow-up date'**
  String get peopleInteractionFollowUpLabel;

  /// No description provided for @peopleInteractionFollowUpNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Follow-up notes'**
  String get peopleInteractionFollowUpNotesLabel;

  /// No description provided for @peopleInteractionOccurredLabel.
  ///
  /// In en, this message translates to:
  /// **'Occurred'**
  String get peopleInteractionOccurredLabel;

  /// No description provided for @peopleInteractionFollowUpDue.
  ///
  /// In en, this message translates to:
  /// **'Follow-up due'**
  String get peopleInteractionFollowUpDue;

  /// No description provided for @peopleInteractionFollowUpOn.
  ///
  /// In en, this message translates to:
  /// **'Follow-up {date}'**
  String peopleInteractionFollowUpOn(String date);

  /// No description provided for @peopleInteractionAdded.
  ///
  /// In en, this message translates to:
  /// **'Interaction added'**
  String get peopleInteractionAdded;

  /// No description provided for @peopleInteractionSaved.
  ///
  /// In en, this message translates to:
  /// **'Interaction saved'**
  String get peopleInteractionSaved;

  /// No description provided for @peopleInteractionDeleted.
  ///
  /// In en, this message translates to:
  /// **'Interaction deleted'**
  String get peopleInteractionDeleted;

  /// No description provided for @peopleInteractionDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete interaction?'**
  String get peopleInteractionDeleteTitle;

  /// No description provided for @peopleInteractionDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{title}\"? This cannot be undone.'**
  String peopleInteractionDeleteBody(String title);

  /// No description provided for @peopleInteractionTypeCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get peopleInteractionTypeCall;

  /// No description provided for @peopleInteractionTypeMeeting.
  ///
  /// In en, this message translates to:
  /// **'Meeting'**
  String get peopleInteractionTypeMeeting;

  /// No description provided for @peopleInteractionTypeMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get peopleInteractionTypeMessage;

  /// No description provided for @peopleInteractionTypeNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get peopleInteractionTypeNote;

  /// No description provided for @peopleInteractionTypeFollowUp.
  ///
  /// In en, this message translates to:
  /// **'Follow-up'**
  String get peopleInteractionTypeFollowUp;

  /// No description provided for @peopleInteractionTypeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get peopleInteractionTypeOther;

  /// No description provided for @peopleEventsTitle.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get peopleEventsTitle;

  /// No description provided for @peopleEventsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No events yet'**
  String get peopleEventsEmpty;

  /// No description provided for @peopleEventsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add important dates and meetings for this contact.'**
  String get peopleEventsEmptyBody;

  /// No description provided for @peopleAddEvent.
  ///
  /// In en, this message translates to:
  /// **'Add event'**
  String get peopleAddEvent;

  /// No description provided for @peopleEventTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get peopleEventTitleLabel;

  /// No description provided for @peopleEventTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Title is required'**
  String get peopleEventTitleRequired;

  /// No description provided for @peopleEventTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Event type'**
  String get peopleEventTypeLabel;

  /// No description provided for @peopleEventStartLabel.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get peopleEventStartLabel;

  /// No description provided for @peopleEventEndLabel.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get peopleEventEndLabel;

  /// No description provided for @peopleEventEndAfterStart.
  ///
  /// In en, this message translates to:
  /// **'End must be after start'**
  String get peopleEventEndAfterStart;

  /// No description provided for @peopleEventLocationLabel.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get peopleEventLocationLabel;

  /// No description provided for @peopleEventAllDay.
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get peopleEventAllDay;

  /// No description provided for @peopleEventAdded.
  ///
  /// In en, this message translates to:
  /// **'Event added'**
  String get peopleEventAdded;

  /// No description provided for @peopleEventDeleted.
  ///
  /// In en, this message translates to:
  /// **'Event deleted'**
  String get peopleEventDeleted;

  /// No description provided for @peopleEventDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete event?'**
  String get peopleEventDeleteTitle;

  /// No description provided for @peopleEventDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{title}\"? This cannot be undone.'**
  String peopleEventDeleteBody(String title);

  /// No description provided for @peopleEventTypeMeeting.
  ///
  /// In en, this message translates to:
  /// **'Meeting'**
  String get peopleEventTypeMeeting;

  /// No description provided for @peopleEventTypeAppointment.
  ///
  /// In en, this message translates to:
  /// **'Appointment'**
  String get peopleEventTypeAppointment;

  /// No description provided for @peopleEventTypeWorkSchedule.
  ///
  /// In en, this message translates to:
  /// **'Work schedule'**
  String get peopleEventTypeWorkSchedule;

  /// No description provided for @peopleEventTypePersonalEvent.
  ///
  /// In en, this message translates to:
  /// **'Personal event'**
  String get peopleEventTypePersonalEvent;

  /// No description provided for @peopleEventTypeHoliday.
  ///
  /// In en, this message translates to:
  /// **'Holiday'**
  String get peopleEventTypeHoliday;

  /// No description provided for @peopleEventTypeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get peopleEventTypeOther;

  /// No description provided for @peopleAvailabilityTitle.
  ///
  /// In en, this message translates to:
  /// **'Availability'**
  String get peopleAvailabilityTitle;

  /// No description provided for @peopleAvailabilityEmpty.
  ///
  /// In en, this message translates to:
  /// **'No availability rules'**
  String get peopleAvailabilityEmpty;

  /// No description provided for @peopleAvailabilityEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add weekly free or busy slots for this contact.'**
  String get peopleAvailabilityEmptyBody;

  /// No description provided for @peopleAddAvailabilityRule.
  ///
  /// In en, this message translates to:
  /// **'Add availability rule'**
  String get peopleAddAvailabilityRule;

  /// No description provided for @peopleAvailabilityWeekdayLabel.
  ///
  /// In en, this message translates to:
  /// **'Weekday'**
  String get peopleAvailabilityWeekdayLabel;

  /// No description provided for @peopleAvailabilityStartLabel.
  ///
  /// In en, this message translates to:
  /// **'Start time'**
  String get peopleAvailabilityStartLabel;

  /// No description provided for @peopleAvailabilityEndLabel.
  ///
  /// In en, this message translates to:
  /// **'End time'**
  String get peopleAvailabilityEndLabel;

  /// No description provided for @peopleAvailabilityStartBeforeEnd.
  ///
  /// In en, this message translates to:
  /// **'Start time must be before end time'**
  String get peopleAvailabilityStartBeforeEnd;

  /// No description provided for @peopleAvailabilityTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Availability'**
  String get peopleAvailabilityTypeLabel;

  /// No description provided for @peopleAvailabilitySourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get peopleAvailabilitySourceLabel;

  /// No description provided for @peopleAvailabilityValidFrom.
  ///
  /// In en, this message translates to:
  /// **'Valid from {date}'**
  String peopleAvailabilityValidFrom(String date);

  /// No description provided for @peopleAvailabilityValidUntil.
  ///
  /// In en, this message translates to:
  /// **'Valid until {date}'**
  String peopleAvailabilityValidUntil(String date);

  /// No description provided for @peopleAvailabilityRuleAdded.
  ///
  /// In en, this message translates to:
  /// **'Availability rule added'**
  String get peopleAvailabilityRuleAdded;

  /// No description provided for @peopleAvailabilityRuleDeleted.
  ///
  /// In en, this message translates to:
  /// **'Availability rule deleted'**
  String get peopleAvailabilityRuleDeleted;

  /// No description provided for @peopleAvailabilityDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete availability rule?'**
  String get peopleAvailabilityDeleteTitle;

  /// No description provided for @peopleAvailabilityDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Delete this weekly availability rule?'**
  String get peopleAvailabilityDeleteBody;

  /// No description provided for @peopleAvailabilityFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get peopleAvailabilityFree;

  /// No description provided for @peopleAvailabilityBusy.
  ///
  /// In en, this message translates to:
  /// **'Busy'**
  String get peopleAvailabilityBusy;

  /// No description provided for @peopleAvailabilityUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get peopleAvailabilityUnknown;

  /// No description provided for @peopleSourceConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get peopleSourceConfirmed;

  /// No description provided for @peopleSourceEstimated.
  ///
  /// In en, this message translates to:
  /// **'Estimated'**
  String get peopleSourceEstimated;

  /// No description provided for @peopleSourceAssumed.
  ///
  /// In en, this message translates to:
  /// **'Assumed'**
  String get peopleSourceAssumed;

  /// No description provided for @peopleWeekdayMonday.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get peopleWeekdayMonday;

  /// No description provided for @peopleWeekdayTuesday.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get peopleWeekdayTuesday;

  /// No description provided for @peopleWeekdayWednesday.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get peopleWeekdayWednesday;

  /// No description provided for @peopleWeekdayThursday.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get peopleWeekdayThursday;

  /// No description provided for @peopleWeekdayFriday.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get peopleWeekdayFriday;

  /// No description provided for @peopleWeekdaySaturday.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get peopleWeekdaySaturday;

  /// No description provided for @peopleWeekdaySunday.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get peopleWeekdaySunday;

  /// No description provided for @peopleNoDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get peopleNoDate;

  /// No description provided for @peopleClearDate.
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get peopleClearDate;

  /// No description provided for @peopleRelationshipFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get peopleRelationshipFamily;

  /// No description provided for @peopleRelationshipFriend.
  ///
  /// In en, this message translates to:
  /// **'Friend'**
  String get peopleRelationshipFriend;

  /// No description provided for @peopleRelationshipColleague.
  ///
  /// In en, this message translates to:
  /// **'Colleague'**
  String get peopleRelationshipColleague;

  /// No description provided for @peopleRelationshipClient.
  ///
  /// In en, this message translates to:
  /// **'Client'**
  String get peopleRelationshipClient;

  /// No description provided for @peopleRelationshipVendor.
  ///
  /// In en, this message translates to:
  /// **'Vendor'**
  String get peopleRelationshipVendor;

  /// No description provided for @peopleRelationshipOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get peopleRelationshipOther;

  /// No description provided for @financeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Accounts, transactions, budgets and reports'**
  String get financeSubtitle;

  /// No description provided for @financeTabOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get financeTabOverview;

  /// No description provided for @financeTabAccounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get financeTabAccounts;

  /// No description provided for @financeTabTransactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get financeTabTransactions;

  /// No description provided for @financeTabBudgets.
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get financeTabBudgets;

  /// No description provided for @financeTabReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get financeTabReports;

  /// No description provided for @financeAddTransaction.
  ///
  /// In en, this message translates to:
  /// **'Add transaction'**
  String get financeAddTransaction;

  /// No description provided for @financeNewAccount.
  ///
  /// In en, this message translates to:
  /// **'New account'**
  String get financeNewAccount;

  /// No description provided for @financeNewBudget.
  ///
  /// In en, this message translates to:
  /// **'New budget'**
  String get financeNewBudget;

  /// No description provided for @financeNetWorthTitle.
  ///
  /// In en, this message translates to:
  /// **'Net worth'**
  String get financeNetWorthTitle;

  /// No description provided for @financeTotalAssets.
  ///
  /// In en, this message translates to:
  /// **'Total assets'**
  String get financeTotalAssets;

  /// No description provided for @financeTotalLiabilities.
  ///
  /// In en, this message translates to:
  /// **'Total liabilities'**
  String get financeTotalLiabilities;

  /// No description provided for @financeNetWorth.
  ///
  /// In en, this message translates to:
  /// **'Net worth'**
  String get financeNetWorth;

  /// No description provided for @financeAsOf.
  ///
  /// In en, this message translates to:
  /// **'As of {date}'**
  String financeAsOf(String date);

  /// No description provided for @financeCashFlowSummary.
  ///
  /// In en, this message translates to:
  /// **'Cash flow this period'**
  String get financeCashFlowSummary;

  /// No description provided for @financeTotalIncome.
  ///
  /// In en, this message translates to:
  /// **'Total income'**
  String get financeTotalIncome;

  /// No description provided for @financeTotalExpenses.
  ///
  /// In en, this message translates to:
  /// **'Total expenses'**
  String get financeTotalExpenses;

  /// No description provided for @financeNetCashFlow.
  ///
  /// In en, this message translates to:
  /// **'Net cash flow'**
  String get financeNetCashFlow;

  /// No description provided for @financeSpendingByCategory.
  ///
  /// In en, this message translates to:
  /// **'Spending by category'**
  String get financeSpendingByCategory;

  /// No description provided for @financeSpendingByCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Spending by category'**
  String get financeSpendingByCategoryTitle;

  /// No description provided for @financeRecentTransactions.
  ///
  /// In en, this message translates to:
  /// **'Recent transactions'**
  String get financeRecentTransactions;

  /// No description provided for @financeViewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get financeViewAll;

  /// No description provided for @financeNoTransactions.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet'**
  String get financeNoTransactions;

  /// No description provided for @financeNoTransactionsBody.
  ///
  /// In en, this message translates to:
  /// **'Add your first transaction to see it here.'**
  String get financeNoTransactionsBody;

  /// No description provided for @financeNoSpending.
  ///
  /// In en, this message translates to:
  /// **'No spending data'**
  String get financeNoSpending;

  /// No description provided for @financeNoSpendingBody.
  ///
  /// In en, this message translates to:
  /// **'No spending was recorded for this range.'**
  String get financeNoSpendingBody;

  /// No description provided for @financeNoAccounts.
  ///
  /// In en, this message translates to:
  /// **'No accounts yet'**
  String get financeNoAccounts;

  /// No description provided for @financeNoAccountsBody.
  ///
  /// In en, this message translates to:
  /// **'Create your first account to track balances.'**
  String get financeNoAccountsBody;

  /// No description provided for @financeNoBudgets.
  ///
  /// In en, this message translates to:
  /// **'No budgets yet'**
  String get financeNoBudgets;

  /// No description provided for @financeNoBudgetsBody.
  ///
  /// In en, this message translates to:
  /// **'Create your first budget to track spending limits.'**
  String get financeNoBudgetsBody;

  /// No description provided for @financeDateRange.
  ///
  /// In en, this message translates to:
  /// **'{start} – {end}'**
  String financeDateRange(String start, String end);

  /// No description provided for @financePercentValue.
  ///
  /// In en, this message translates to:
  /// **'{value}%'**
  String financePercentValue(String value);

  /// No description provided for @financeUnknown.
  ///
  /// In en, this message translates to:
  /// **'—'**
  String get financeUnknown;

  /// No description provided for @financeAccountName.
  ///
  /// In en, this message translates to:
  /// **'Account name'**
  String get financeAccountName;

  /// No description provided for @financeAccountType.
  ///
  /// In en, this message translates to:
  /// **'Account type'**
  String get financeAccountType;

  /// No description provided for @financeCurrencyCode.
  ///
  /// In en, this message translates to:
  /// **'Currency code'**
  String get financeCurrencyCode;

  /// No description provided for @financeInitialBalance.
  ///
  /// In en, this message translates to:
  /// **'Initial balance'**
  String get financeInitialBalance;

  /// No description provided for @financeInstitution.
  ///
  /// In en, this message translates to:
  /// **'Institution'**
  String get financeInstitution;

  /// No description provided for @financeDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get financeDescription;

  /// No description provided for @financeFunctionalBalance.
  ///
  /// In en, this message translates to:
  /// **'Functional balance'**
  String get financeFunctionalBalance;

  /// No description provided for @financeAccountCreated.
  ///
  /// In en, this message translates to:
  /// **'Account created'**
  String get financeAccountCreated;

  /// No description provided for @financeAccountSaved.
  ///
  /// In en, this message translates to:
  /// **'Account saved'**
  String get financeAccountSaved;

  /// No description provided for @financeAccountDeleted.
  ///
  /// In en, this message translates to:
  /// **'Account deleted'**
  String get financeAccountDeleted;

  /// No description provided for @financeDeleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete account?'**
  String get financeDeleteAccountTitle;

  /// No description provided for @financeDeleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? This cannot be undone.'**
  String financeDeleteAccountBody(String name);

  /// No description provided for @financeAccountTypeChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking'**
  String get financeAccountTypeChecking;

  /// No description provided for @financeAccountTypeSavings.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get financeAccountTypeSavings;

  /// No description provided for @financeAccountTypeCreditCard.
  ///
  /// In en, this message translates to:
  /// **'Credit card'**
  String get financeAccountTypeCreditCard;

  /// No description provided for @financeAccountTypeInvestment.
  ///
  /// In en, this message translates to:
  /// **'Investment'**
  String get financeAccountTypeInvestment;

  /// No description provided for @financeAccountTypeLoan.
  ///
  /// In en, this message translates to:
  /// **'Loan'**
  String get financeAccountTypeLoan;

  /// No description provided for @financeAccountTypeCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get financeAccountTypeCash;

  /// No description provided for @financeAccountTypeCrypto.
  ///
  /// In en, this message translates to:
  /// **'Crypto'**
  String get financeAccountTypeCrypto;

  /// No description provided for @financeAccountTypeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get financeAccountTypeOther;

  /// No description provided for @financeInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get financeInactive;

  /// No description provided for @financeEditAccount.
  ///
  /// In en, this message translates to:
  /// **'Edit account'**
  String get financeEditAccount;

  /// No description provided for @financeTransactionType.
  ///
  /// In en, this message translates to:
  /// **'Transaction type'**
  String get financeTransactionType;

  /// No description provided for @financeAllTypes.
  ///
  /// In en, this message translates to:
  /// **'All types'**
  String get financeAllTypes;

  /// No description provided for @financeTypeIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get financeTypeIncome;

  /// No description provided for @financeTypeExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get financeTypeExpense;

  /// No description provided for @financeTypeTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get financeTypeTransfer;

  /// No description provided for @financeTypeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get financeTypeOther;

  /// No description provided for @financeAllAccounts.
  ///
  /// In en, this message translates to:
  /// **'All accounts'**
  String get financeAllAccounts;

  /// No description provided for @financeAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get financeAccount;

  /// No description provided for @financeFromAccount.
  ///
  /// In en, this message translates to:
  /// **'From account'**
  String get financeFromAccount;

  /// No description provided for @financeToAccount.
  ///
  /// In en, this message translates to:
  /// **'To account'**
  String get financeToAccount;

  /// No description provided for @financeAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get financeAmount;

  /// No description provided for @financeDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get financeDate;

  /// No description provided for @financeCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get financeCategory;

  /// No description provided for @financePayee.
  ///
  /// In en, this message translates to:
  /// **'Payee'**
  String get financePayee;

  /// No description provided for @financeNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get financeNone;

  /// No description provided for @financeFee.
  ///
  /// In en, this message translates to:
  /// **'Fee'**
  String get financeFee;

  /// No description provided for @financeTransactionCreated.
  ///
  /// In en, this message translates to:
  /// **'Transaction created'**
  String get financeTransactionCreated;

  /// No description provided for @financeTransactionDeleted.
  ///
  /// In en, this message translates to:
  /// **'Transaction deleted'**
  String get financeTransactionDeleted;

  /// No description provided for @financeDeleteTransactionTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete transaction?'**
  String get financeDeleteTransactionTitle;

  /// No description provided for @financeDeleteTransactionBody.
  ///
  /// In en, this message translates to:
  /// **'Delete this transaction? This cannot be undone.'**
  String get financeDeleteTransactionBody;

  /// No description provided for @financeReconciled.
  ///
  /// In en, this message translates to:
  /// **'Reconciled'**
  String get financeReconciled;

  /// No description provided for @financeUnreconciled.
  ///
  /// In en, this message translates to:
  /// **'Unreconciled'**
  String get financeUnreconciled;

  /// No description provided for @financeReconcileAction.
  ///
  /// In en, this message translates to:
  /// **'Mark reconciled'**
  String get financeReconcileAction;

  /// No description provided for @financeUnreconcileAction.
  ///
  /// In en, this message translates to:
  /// **'Mark unreconciled'**
  String get financeUnreconcileAction;

  /// No description provided for @financeTransactionReconciled.
  ///
  /// In en, this message translates to:
  /// **'Transaction reconciled'**
  String get financeTransactionReconciled;

  /// No description provided for @financeTransactionUnreconciled.
  ///
  /// In en, this message translates to:
  /// **'Transaction unreconciled'**
  String get financeTransactionUnreconciled;

  /// No description provided for @financeNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Name is required'**
  String get financeNameRequired;

  /// No description provided for @financeAmountRequired.
  ///
  /// In en, this message translates to:
  /// **'Amount is required'**
  String get financeAmountRequired;

  /// No description provided for @financeAccountRequired.
  ///
  /// In en, this message translates to:
  /// **'Select an account'**
  String get financeAccountRequired;

  /// No description provided for @financeToAccountRequired.
  ///
  /// In en, this message translates to:
  /// **'Select a destination account'**
  String get financeToAccountRequired;

  /// No description provided for @financeBudgetName.
  ///
  /// In en, this message translates to:
  /// **'Budget name'**
  String get financeBudgetName;

  /// No description provided for @financePeriod.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get financePeriod;

  /// No description provided for @financePeriodStart.
  ///
  /// In en, this message translates to:
  /// **'Period start'**
  String get financePeriodStart;

  /// No description provided for @financePeriodEnd.
  ///
  /// In en, this message translates to:
  /// **'Period end'**
  String get financePeriodEnd;

  /// No description provided for @financeAlertThreshold.
  ///
  /// In en, this message translates to:
  /// **'Alert threshold'**
  String get financeAlertThreshold;

  /// No description provided for @financeAlertThresholdHint.
  ///
  /// In en, this message translates to:
  /// **'Between 0 and 1, for example 0.80'**
  String get financeAlertThresholdHint;

  /// No description provided for @financeRollover.
  ///
  /// In en, this message translates to:
  /// **'Roll over unused amount'**
  String get financeRollover;

  /// No description provided for @financeBudgetCreated.
  ///
  /// In en, this message translates to:
  /// **'Budget created'**
  String get financeBudgetCreated;

  /// No description provided for @financeBudgetSaved.
  ///
  /// In en, this message translates to:
  /// **'Budget saved'**
  String get financeBudgetSaved;

  /// No description provided for @financeBudgetDeleted.
  ///
  /// In en, this message translates to:
  /// **'Budget deleted'**
  String get financeBudgetDeleted;

  /// No description provided for @financeDeleteBudgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete budget?'**
  String get financeDeleteBudgetTitle;

  /// No description provided for @financeDeleteBudgetBody.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? This cannot be undone.'**
  String financeDeleteBudgetBody(String name);

  /// No description provided for @financeSpent.
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get financeSpent;

  /// No description provided for @financeRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get financeRemaining;

  /// No description provided for @financePercentUsed.
  ///
  /// In en, this message translates to:
  /// **'Used'**
  String get financePercentUsed;

  /// No description provided for @financeOverBudget.
  ///
  /// In en, this message translates to:
  /// **'Over budget'**
  String get financeOverBudget;

  /// No description provided for @financeNearLimit.
  ///
  /// In en, this message translates to:
  /// **'Near limit'**
  String get financeNearLimit;

  /// No description provided for @financePerformanceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Performance unavailable'**
  String get financePerformanceUnavailable;

  /// No description provided for @financeBudgetPeriodWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get financeBudgetPeriodWeekly;

  /// No description provided for @financeBudgetPeriodMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get financeBudgetPeriodMonthly;

  /// No description provided for @financeBudgetPeriodQuarterly.
  ///
  /// In en, this message translates to:
  /// **'Quarterly'**
  String get financeBudgetPeriodQuarterly;

  /// No description provided for @financeBudgetPeriodYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get financeBudgetPeriodYearly;

  /// No description provided for @financeBudgetPeriodCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get financeBudgetPeriodCustom;

  /// No description provided for @financeEditBudget.
  ///
  /// In en, this message translates to:
  /// **'Edit budget'**
  String get financeEditBudget;

  /// No description provided for @financeReportRange.
  ///
  /// In en, this message translates to:
  /// **'Report range'**
  String get financeReportRange;

  /// No description provided for @financeFromDate.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get financeFromDate;

  /// No description provided for @financeToDate.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get financeToDate;

  /// No description provided for @financeCashFlowTitle.
  ///
  /// In en, this message translates to:
  /// **'Cash flow'**
  String get financeCashFlowTitle;

  /// No description provided for @financeIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get financeIncome;

  /// No description provided for @financeExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get financeExpenses;

  /// No description provided for @financeNet.
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get financeNet;

  /// No description provided for @financeNoCashFlow.
  ///
  /// In en, this message translates to:
  /// **'No cash flow for this range'**
  String get financeNoCashFlow;

  /// No description provided for @financeTransactionCount.
  ///
  /// In en, this message translates to:
  /// **'{count} transactions'**
  String financeTransactionCount(int count);

  /// No description provided for @financeTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get financeTotal;

  /// No description provided for @financeActions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get financeActions;

  /// No description provided for @navGoals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get navGoals;

  /// No description provided for @navHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get navHabits;

  /// No description provided for @goalStatusNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get goalStatusNotStarted;

  /// No description provided for @goalStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get goalStatusInProgress;

  /// No description provided for @goalStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get goalStatusCompleted;

  /// No description provided for @goalStatusOnHold.
  ///
  /// In en, this message translates to:
  /// **'On hold'**
  String get goalStatusOnHold;

  /// No description provided for @goalStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get goalStatusCancelled;

  /// No description provided for @goalTypeLongTerm.
  ///
  /// In en, this message translates to:
  /// **'Long-term'**
  String get goalTypeLongTerm;

  /// No description provided for @goalTypeShortTerm.
  ///
  /// In en, this message translates to:
  /// **'Short-term'**
  String get goalTypeShortTerm;

  /// No description provided for @goalTypeObjective.
  ///
  /// In en, this message translates to:
  /// **'Objective'**
  String get goalTypeObjective;

  /// No description provided for @goalKeyResultTypeNumber.
  ///
  /// In en, this message translates to:
  /// **'Number'**
  String get goalKeyResultTypeNumber;

  /// No description provided for @goalKeyResultTypePercentage.
  ///
  /// In en, this message translates to:
  /// **'Percentage'**
  String get goalKeyResultTypePercentage;

  /// No description provided for @goalKeyResultTypeBoolean.
  ///
  /// In en, this message translates to:
  /// **'Yes / No'**
  String get goalKeyResultTypeBoolean;

  /// No description provided for @goalKeyResultTypeCurrency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get goalKeyResultTypeCurrency;

  /// No description provided for @goalKeyResultTypeDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get goalKeyResultTypeDuration;

  /// No description provided for @goalMilestoneStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get goalMilestoneStatusPending;

  /// No description provided for @goalMilestoneStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get goalMilestoneStatusInProgress;

  /// No description provided for @goalMilestoneStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get goalMilestoneStatusCompleted;

  /// No description provided for @goalMilestoneStatusOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get goalMilestoneStatusOverdue;

  /// No description provided for @goalsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Track long-term goals, key results and milestones.'**
  String get goalsSubtitle;

  /// No description provided for @goalsNew.
  ///
  /// In en, this message translates to:
  /// **'New goal'**
  String get goalsNew;

  /// No description provided for @goalsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit goal'**
  String get goalsEdit;

  /// No description provided for @goalsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No goals yet'**
  String get goalsEmptyTitle;

  /// No description provided for @goalsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create your first goal to track outcomes and key results.'**
  String get goalsEmptyBody;

  /// No description provided for @goalsEmptyFilteredTitle.
  ///
  /// In en, this message translates to:
  /// **'No goals match these filters'**
  String get goalsEmptyFilteredTitle;

  /// No description provided for @goalsEmptyFilteredBody.
  ///
  /// In en, this message translates to:
  /// **'Try a different status.'**
  String get goalsEmptyFilteredBody;

  /// No description provided for @goalsAllStatuses.
  ///
  /// In en, this message translates to:
  /// **'All statuses'**
  String get goalsAllStatuses;

  /// No description provided for @goalsBack.
  ///
  /// In en, this message translates to:
  /// **'Back to goals'**
  String get goalsBack;

  /// No description provided for @goalsCreated.
  ///
  /// In en, this message translates to:
  /// **'Goal created'**
  String get goalsCreated;

  /// No description provided for @goalsSaved.
  ///
  /// In en, this message translates to:
  /// **'Goal saved'**
  String get goalsSaved;

  /// No description provided for @goalsDeleted.
  ///
  /// In en, this message translates to:
  /// **'Goal deleted'**
  String get goalsDeleted;

  /// No description provided for @goalsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete goal?'**
  String get goalsDeleteTitle;

  /// No description provided for @goalsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" will be permanently deleted, along with its key results and milestones.'**
  String goalsDeleteBody(String title);

  /// No description provided for @goalsTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get goalsTitleLabel;

  /// No description provided for @goalsTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Goal type'**
  String get goalsTypeLabel;

  /// No description provided for @goalsDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get goalsDescriptionLabel;

  /// No description provided for @goalsStartDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get goalsStartDateLabel;

  /// No description provided for @goalsTargetDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Target date'**
  String get goalsTargetDateLabel;

  /// No description provided for @goalsParentLabel.
  ///
  /// In en, this message translates to:
  /// **'Parent goal ID (optional)'**
  String get goalsParentLabel;

  /// No description provided for @goalsParentHint.
  ///
  /// In en, this message translates to:
  /// **'Paste a goal ID to nest this goal'**
  String get goalsParentHint;

  /// No description provided for @goalsTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Title is required'**
  String get goalsTitleRequired;

  /// No description provided for @goalsNoDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get goalsNoDate;

  /// No description provided for @goalsClearDate.
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get goalsClearDate;

  /// No description provided for @goalsProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get goalsProgressTitle;

  /// No description provided for @goalsProgressSummary.
  ///
  /// In en, this message translates to:
  /// **'{completed} of {total} done'**
  String goalsProgressSummary(int completed, int total);

  /// No description provided for @goalsKeyResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'Key results'**
  String get goalsKeyResultsTitle;

  /// No description provided for @goalsKeyResultsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No key results yet'**
  String get goalsKeyResultsEmpty;

  /// No description provided for @goalsKeyResultsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Key results added for this goal will appear here.'**
  String get goalsKeyResultsEmptyBody;

  /// No description provided for @goalsKeyResultAdd.
  ///
  /// In en, this message translates to:
  /// **'Add key result'**
  String get goalsKeyResultAdd;

  /// No description provided for @goalsKeyResultEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit key result'**
  String get goalsKeyResultEdit;

  /// No description provided for @goalsKeyResultTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get goalsKeyResultTitleLabel;

  /// No description provided for @goalsKeyResultDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get goalsKeyResultDescriptionLabel;

  /// No description provided for @goalsKeyResultTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get goalsKeyResultTypeLabel;

  /// No description provided for @goalsKeyResultTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Target value'**
  String get goalsKeyResultTargetLabel;

  /// No description provided for @goalsKeyResultUnitLabel.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get goalsKeyResultUnitLabel;

  /// No description provided for @goalsKeyResultWeightLabel.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get goalsKeyResultWeightLabel;

  /// No description provided for @goalsKeyResultCreated.
  ///
  /// In en, this message translates to:
  /// **'Key result created'**
  String get goalsKeyResultCreated;

  /// No description provided for @goalsKeyResultSaved.
  ///
  /// In en, this message translates to:
  /// **'Key result saved'**
  String get goalsKeyResultSaved;

  /// No description provided for @goalsKeyResultDeleted.
  ///
  /// In en, this message translates to:
  /// **'Key result deleted'**
  String get goalsKeyResultDeleted;

  /// No description provided for @goalsKeyResultDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete key result?'**
  String get goalsKeyResultDeleteTitle;

  /// No description provided for @goalsKeyResultDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{title}\"? This cannot be undone.'**
  String goalsKeyResultDeleteBody(String title);

  /// No description provided for @goalsKeyResultProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Update current value'**
  String get goalsKeyResultProgressTitle;

  /// No description provided for @goalsKeyResultProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'Current value'**
  String get goalsKeyResultProgressLabel;

  /// No description provided for @goalsKeyResultProgressUpdated.
  ///
  /// In en, this message translates to:
  /// **'Progress updated'**
  String get goalsKeyResultProgressUpdated;

  /// No description provided for @goalsKeyResultCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get goalsKeyResultCurrent;

  /// No description provided for @goalsKeyResultTarget.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get goalsKeyResultTarget;

  /// No description provided for @goalsMilestonesTitle.
  ///
  /// In en, this message translates to:
  /// **'Milestones'**
  String get goalsMilestonesTitle;

  /// No description provided for @goalsMilestonesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No milestones yet'**
  String get goalsMilestonesEmpty;

  /// No description provided for @goalsMilestonesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Milestones added for this goal will appear here.'**
  String get goalsMilestonesEmptyBody;

  /// No description provided for @goalsMilestoneAdd.
  ///
  /// In en, this message translates to:
  /// **'Add milestone'**
  String get goalsMilestoneAdd;

  /// No description provided for @goalsMilestoneEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit milestone'**
  String get goalsMilestoneEdit;

  /// No description provided for @goalsMilestoneTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get goalsMilestoneTitleLabel;

  /// No description provided for @goalsMilestoneDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get goalsMilestoneDescriptionLabel;

  /// No description provided for @goalsMilestoneDueLabel.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get goalsMilestoneDueLabel;

  /// No description provided for @goalsMilestoneCreated.
  ///
  /// In en, this message translates to:
  /// **'Milestone created'**
  String get goalsMilestoneCreated;

  /// No description provided for @goalsMilestoneSaved.
  ///
  /// In en, this message translates to:
  /// **'Milestone saved'**
  String get goalsMilestoneSaved;

  /// No description provided for @goalsMilestoneDeleted.
  ///
  /// In en, this message translates to:
  /// **'Milestone deleted'**
  String get goalsMilestoneDeleted;

  /// No description provided for @goalsMilestoneCompleted.
  ///
  /// In en, this message translates to:
  /// **'Milestone completed'**
  String get goalsMilestoneCompleted;

  /// No description provided for @goalsMilestoneCompleteAction.
  ///
  /// In en, this message translates to:
  /// **'Mark complete'**
  String get goalsMilestoneCompleteAction;

  /// No description provided for @goalsMilestoneDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete milestone?'**
  String get goalsMilestoneDeleteTitle;

  /// No description provided for @goalsMilestoneDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{title}\"? This cannot be undone.'**
  String goalsMilestoneDeleteBody(String title);

  /// No description provided for @goalsStartAction.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get goalsStartAction;

  /// No description provided for @goalsCompleteAction.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get goalsCompleteAction;

  /// No description provided for @goalsPauseAction.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get goalsPauseAction;

  /// No description provided for @goalsCancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel goal'**
  String get goalsCancelAction;

  /// No description provided for @goalsStarted.
  ///
  /// In en, this message translates to:
  /// **'Goal started'**
  String get goalsStarted;

  /// No description provided for @goalsCompleted.
  ///
  /// In en, this message translates to:
  /// **'Goal completed'**
  String get goalsCompleted;

  /// No description provided for @goalsPaused.
  ///
  /// In en, this message translates to:
  /// **'Goal paused'**
  String get goalsPaused;

  /// No description provided for @goalsCancelled.
  ///
  /// In en, this message translates to:
  /// **'Goal cancelled'**
  String get goalsCancelled;

  /// No description provided for @goalsCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Complete goal?'**
  String get goalsCompleteTitle;

  /// No description provided for @goalsCompleteBody.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" will be marked as completed.'**
  String goalsCompleteBody(String title);

  /// No description provided for @goalsCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel goal?'**
  String get goalsCancelTitle;

  /// No description provided for @goalsCancelBody.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" will be marked as cancelled.'**
  String goalsCancelBody(String title);

  /// No description provided for @goalsNumberRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a number'**
  String get goalsNumberRequired;

  /// No description provided for @goalsActions.
  ///
  /// In en, this message translates to:
  /// **'Goal actions'**
  String get goalsActions;

  /// No description provided for @habitsStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get habitsStatusActive;

  /// No description provided for @habitsStatusPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get habitsStatusPaused;

  /// No description provided for @habitsStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get habitsStatusCompleted;

  /// No description provided for @habitsStatusArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get habitsStatusArchived;

  /// No description provided for @habitsScheduleDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get habitsScheduleDaily;

  /// No description provided for @habitsScheduleWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get habitsScheduleWeekly;

  /// No description provided for @habitsScheduleMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get habitsScheduleMonthly;

  /// No description provided for @habitsScheduleCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get habitsScheduleCustom;

  /// No description provided for @habitsFrequencyDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get habitsFrequencyDaily;

  /// No description provided for @habitsFrequencyWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get habitsFrequencyWeekly;

  /// No description provided for @habitsFrequencyMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get habitsFrequencyMonthly;

  /// No description provided for @habitsFrequencyCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get habitsFrequencyCustom;

  /// No description provided for @habitsGoalTypeStreak.
  ///
  /// In en, this message translates to:
  /// **'Streak'**
  String get habitsGoalTypeStreak;

  /// No description provided for @habitsGoalTypeTargetCount.
  ///
  /// In en, this message translates to:
  /// **'Target count'**
  String get habitsGoalTypeTargetCount;

  /// No description provided for @habitsGoalTypeConsistency.
  ///
  /// In en, this message translates to:
  /// **'Consistency'**
  String get habitsGoalTypeConsistency;

  /// No description provided for @habitsCompletionPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get habitsCompletionPending;

  /// No description provided for @habitsCompletionCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get habitsCompletionCompleted;

  /// No description provided for @habitsCompletionSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get habitsCompletionSkipped;

  /// No description provided for @habitsCompletionFailed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get habitsCompletionFailed;

  /// No description provided for @habitsWeekdayMon.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get habitsWeekdayMon;

  /// No description provided for @habitsWeekdayTue.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get habitsWeekdayTue;

  /// No description provided for @habitsWeekdayWed.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get habitsWeekdayWed;

  /// No description provided for @habitsWeekdayThu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get habitsWeekdayThu;

  /// No description provided for @habitsWeekdayFri.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get habitsWeekdayFri;

  /// No description provided for @habitsWeekdaySat.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get habitsWeekdaySat;

  /// No description provided for @habitsWeekdaySun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get habitsWeekdaySun;

  /// No description provided for @habitsEveryDays.
  ///
  /// In en, this message translates to:
  /// **'Every {count} days'**
  String habitsEveryDays(int count);

  /// No description provided for @habitsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Build routines and keep streaks going.'**
  String get habitsSubtitle;

  /// No description provided for @habitsTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get habitsTodayTitle;

  /// No description provided for @habitsAllTitle.
  ///
  /// In en, this message translates to:
  /// **'All habits'**
  String get habitsAllTitle;

  /// No description provided for @habitsNew.
  ///
  /// In en, this message translates to:
  /// **'New habit'**
  String get habitsNew;

  /// No description provided for @habitsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit habit'**
  String get habitsEdit;

  /// No description provided for @habitsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No habits yet'**
  String get habitsEmptyTitle;

  /// No description provided for @habitsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create a habit to start tracking daily and weekly routines.'**
  String get habitsEmptyBody;

  /// No description provided for @habitsTodayEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing due today'**
  String get habitsTodayEmptyTitle;

  /// No description provided for @habitsTodayEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Habits scheduled for today will appear here.'**
  String get habitsTodayEmptyBody;

  /// No description provided for @habitsTodaySummary.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done today'**
  String habitsTodaySummary(int done, int total);

  /// No description provided for @habitsCompleteAction.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get habitsCompleteAction;

  /// No description provided for @habitsSkipAction.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get habitsSkipAction;

  /// No description provided for @habitsCompletedToday.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get habitsCompletedToday;

  /// No description provided for @habitsSkippedToday.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get habitsSkippedToday;

  /// No description provided for @habitsStreakBadge.
  ///
  /// In en, this message translates to:
  /// **'{count}-day streak'**
  String habitsStreakBadge(int count);

  /// No description provided for @habitsCurrentStreak.
  ///
  /// In en, this message translates to:
  /// **'Current streak'**
  String get habitsCurrentStreak;

  /// No description provided for @habitsLongestStreakLabel.
  ///
  /// In en, this message translates to:
  /// **'Longest streak'**
  String get habitsLongestStreakLabel;

  /// No description provided for @habitsTotalCompletions.
  ///
  /// In en, this message translates to:
  /// **'Total completions'**
  String get habitsTotalCompletions;

  /// No description provided for @habitsTotalScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get habitsTotalScheduled;

  /// No description provided for @habitsCompletionRate.
  ///
  /// In en, this message translates to:
  /// **'Completion rate'**
  String get habitsCompletionRate;

  /// No description provided for @habitsRateValue.
  ///
  /// In en, this message translates to:
  /// **'{value}%'**
  String habitsRateValue(String value);

  /// No description provided for @habitsHistoryAction.
  ///
  /// In en, this message translates to:
  /// **'History and statistics'**
  String get habitsHistoryAction;

  /// No description provided for @habitsCompletionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No completions yet'**
  String get habitsCompletionsEmpty;

  /// No description provided for @habitsCompletionsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Completed and skipped days will appear here.'**
  String get habitsCompletionsEmptyBody;

  /// No description provided for @habitsTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get habitsTitleLabel;

  /// No description provided for @habitsDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get habitsDescriptionLabel;

  /// No description provided for @habitsScheduleTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Schedule type'**
  String get habitsScheduleTypeLabel;

  /// No description provided for @habitsFrequencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get habitsFrequencyLabel;

  /// No description provided for @habitsIntervalLabel.
  ///
  /// In en, this message translates to:
  /// **'Every N days'**
  String get habitsIntervalLabel;

  /// No description provided for @habitsWeekdaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Weekdays'**
  String get habitsWeekdaysLabel;

  /// No description provided for @habitsGoalTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Goal type'**
  String get habitsGoalTypeLabel;

  /// No description provided for @habitsGoalTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Goal target'**
  String get habitsGoalTargetLabel;

  /// No description provided for @habitsGoalTargetHint.
  ///
  /// In en, this message translates to:
  /// **'Optional number such as 30'**
  String get habitsGoalTargetHint;

  /// No description provided for @habitsStartDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get habitsStartDateLabel;

  /// No description provided for @habitsTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Title is required'**
  String get habitsTitleRequired;

  /// No description provided for @habitsNone.
  ///
  /// In en, this message translates to:
  /// **'No goal'**
  String get habitsNone;

  /// No description provided for @habitsCreated.
  ///
  /// In en, this message translates to:
  /// **'Habit created'**
  String get habitsCreated;

  /// No description provided for @habitsSaved.
  ///
  /// In en, this message translates to:
  /// **'Habit saved'**
  String get habitsSaved;

  /// No description provided for @habitsDeleted.
  ///
  /// In en, this message translates to:
  /// **'Habit deleted'**
  String get habitsDeleted;

  /// No description provided for @habitsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete habit?'**
  String get habitsDeleteTitle;

  /// No description provided for @habitsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{title}\" and its completion history? This cannot be undone.'**
  String habitsDeleteBody(String title);

  /// No description provided for @habitsActivateAction.
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get habitsActivateAction;

  /// No description provided for @habitsPauseAction.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get habitsPauseAction;

  /// No description provided for @habitsArchiveAction.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get habitsArchiveAction;

  /// No description provided for @habitsUnarchiveAction.
  ///
  /// In en, this message translates to:
  /// **'Unarchive'**
  String get habitsUnarchiveAction;

  /// No description provided for @habitsActivated.
  ///
  /// In en, this message translates to:
  /// **'Habit activated'**
  String get habitsActivated;

  /// No description provided for @habitsPaused.
  ///
  /// In en, this message translates to:
  /// **'Habit paused'**
  String get habitsPaused;

  /// No description provided for @habitsArchived.
  ///
  /// In en, this message translates to:
  /// **'Habit archived'**
  String get habitsArchived;

  /// No description provided for @habitsUnarchived.
  ///
  /// In en, this message translates to:
  /// **'Habit unarchived'**
  String get habitsUnarchived;

  /// No description provided for @habitsCompletedToast.
  ///
  /// In en, this message translates to:
  /// **'Habit completed'**
  String get habitsCompletedToast;

  /// No description provided for @habitsSkippedToast.
  ///
  /// In en, this message translates to:
  /// **'Habit skipped'**
  String get habitsSkippedToast;

  /// No description provided for @habitsActions.
  ///
  /// In en, this message translates to:
  /// **'Habit actions'**
  String get habitsActions;

  /// No description provided for @habitsNumberInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number'**
  String get habitsNumberInvalid;

  /// No description provided for @habitsNoDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get habitsNoDate;

  /// No description provided for @habitsClearDate.
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get habitsClearDate;

  /// No description provided for @navNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get navNotes;

  /// No description provided for @navVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get navVoice;

  /// No description provided for @backendModuleBlocked.
  ///
  /// In en, this message translates to:
  /// **'Waiting on backend'**
  String get backendModuleBlocked;

  /// No description provided for @backendModuleNoticeDetail.
  ///
  /// In en, this message translates to:
  /// **'This screen is ready, but the {module} backend module is not available yet. Change request {request} must be implemented before real data can load.'**
  String backendModuleNoticeDetail(String module, String request);

  /// No description provided for @backendModuleCapabilitiesTitle.
  ///
  /// In en, this message translates to:
  /// **'What this module will do'**
  String get backendModuleCapabilitiesTitle;

  /// No description provided for @backendModuleChangeRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'Pending backend change request'**
  String get backendModuleChangeRequestTitle;

  /// No description provided for @backendModuleChangeRequestBody.
  ///
  /// In en, this message translates to:
  /// **'Tracked as {request}. Until the backend implements this contract, this screen makes no requests and shows no placeholder data.'**
  String backendModuleChangeRequestBody(String request);

  /// No description provided for @notesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Capture and organize notes, folders and versions.'**
  String get notesSubtitle;

  /// No description provided for @notesCapabilityEditorTitle.
  ///
  /// In en, this message translates to:
  /// **'Note editor'**
  String get notesCapabilityEditorTitle;

  /// No description provided for @notesCapabilityEditorDetail.
  ///
  /// In en, this message translates to:
  /// **'Write notes with autosave states and restore earlier versions.'**
  String get notesCapabilityEditorDetail;

  /// No description provided for @notesCapabilityOrganizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Folders, tags and search'**
  String get notesCapabilityOrganizeTitle;

  /// No description provided for @notesCapabilityOrganizeDetail.
  ///
  /// In en, this message translates to:
  /// **'Group notes by folder and tag, pin important notes, archive old ones and search.'**
  String get notesCapabilityOrganizeDetail;

  /// No description provided for @notesCapabilityVersionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Version history'**
  String get notesCapabilityVersionsTitle;

  /// No description provided for @notesCapabilityVersionsDetail.
  ///
  /// In en, this message translates to:
  /// **'Review and restore previous revisions of each note.'**
  String get notesCapabilityVersionsDetail;

  /// No description provided for @aiAssistantSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Conversations with the assistant and tool approvals.'**
  String get aiAssistantSubtitle;

  /// No description provided for @aiAssistantCapabilityConversationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Conversations'**
  String get aiAssistantCapabilityConversationsTitle;

  /// No description provided for @aiAssistantCapabilityConversationsDetail.
  ///
  /// In en, this message translates to:
  /// **'Start and revisit assistant conversations with your workspace context.'**
  String get aiAssistantCapabilityConversationsDetail;

  /// No description provided for @aiAssistantCapabilityStreamingTitle.
  ///
  /// In en, this message translates to:
  /// **'Streaming responses'**
  String get aiAssistantCapabilityStreamingTitle;

  /// No description provided for @aiAssistantCapabilityStreamingDetail.
  ///
  /// In en, this message translates to:
  /// **'Read replies as they stream, including retries and structured responses.'**
  String get aiAssistantCapabilityStreamingDetail;

  /// No description provided for @aiAssistantCapabilityToolsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tool timeline and approvals'**
  String get aiAssistantCapabilityToolsTitle;

  /// No description provided for @aiAssistantCapabilityToolsDetail.
  ///
  /// In en, this message translates to:
  /// **'Follow tool runs in a timeline and approve or reject actions before they execute.'**
  String get aiAssistantCapabilityToolsDetail;

  /// No description provided for @voiceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Upload audio, transcribe it and run interpreted commands.'**
  String get voiceSubtitle;

  /// No description provided for @voiceCapabilityCaptureTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice capture'**
  String get voiceCapabilityCaptureTitle;

  /// No description provided for @voiceCapabilityCaptureDetail.
  ///
  /// In en, this message translates to:
  /// **'Request microphone permission and record a voice note or command.'**
  String get voiceCapabilityCaptureDetail;

  /// No description provided for @voiceCapabilityTranscribeTitle.
  ///
  /// In en, this message translates to:
  /// **'Transcription'**
  String get voiceCapabilityTranscribeTitle;

  /// No description provided for @voiceCapabilityTranscribeDetail.
  ///
  /// In en, this message translates to:
  /// **'Upload audio and follow transcription status until the text is ready.'**
  String get voiceCapabilityTranscribeDetail;

  /// No description provided for @voiceCapabilityCommandsTitle.
  ///
  /// In en, this message translates to:
  /// **'Command preview'**
  String get voiceCapabilityCommandsTitle;

  /// No description provided for @voiceCapabilityCommandsDetail.
  ///
  /// In en, this message translates to:
  /// **'Review the interpreted command and confirm it before anything executes.'**
  String get voiceCapabilityCommandsDetail;

  /// No description provided for @insightsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Live summaries from analytics, Planner, Finance, Habits and Goals.'**
  String get insightsSubtitle;

  /// No description provided for @insightsPlannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Planner tasks'**
  String get insightsPlannerTitle;

  /// No description provided for @insightsTotalTasks.
  ///
  /// In en, this message translates to:
  /// **'Total tasks'**
  String get insightsTotalTasks;

  /// No description provided for @insightsDoneTasks.
  ///
  /// In en, this message translates to:
  /// **'Done tasks'**
  String get insightsDoneTasks;

  /// No description provided for @insightsOverdueTasks.
  ///
  /// In en, this message translates to:
  /// **'Overdue tasks'**
  String get insightsOverdueTasks;

  /// No description provided for @insightsNoTasksTitle.
  ///
  /// In en, this message translates to:
  /// **'No tasks yet'**
  String get insightsNoTasksTitle;

  /// No description provided for @insightsNoTasksBody.
  ///
  /// In en, this message translates to:
  /// **'Task totals from the backend will appear here once tasks exist.'**
  String get insightsNoTasksBody;

  /// No description provided for @insightsHabitsStreaksTitle.
  ///
  /// In en, this message translates to:
  /// **'Habit streaks'**
  String get insightsHabitsStreaksTitle;

  /// No description provided for @insightsNoStreaksTitle.
  ///
  /// In en, this message translates to:
  /// **'No habit streaks yet'**
  String get insightsNoStreaksTitle;

  /// No description provided for @insightsNoStreaksBody.
  ///
  /// In en, this message translates to:
  /// **'Complete habits to build streaks. Backend streak data will appear here.'**
  String get insightsNoStreaksBody;

  /// No description provided for @insightsGoalsProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Goal progress'**
  String get insightsGoalsProgressTitle;

  /// No description provided for @insightsGoalNoProgress.
  ///
  /// In en, this message translates to:
  /// **'No progress reported by the backend'**
  String get insightsGoalNoProgress;

  /// No description provided for @insightsNoGoalsTitle.
  ///
  /// In en, this message translates to:
  /// **'No goals yet'**
  String get insightsNoGoalsTitle;

  /// No description provided for @insightsNoGoalsBody.
  ///
  /// In en, this message translates to:
  /// **'Create a goal to see backend-computed progress here.'**
  String get insightsNoGoalsBody;

  /// No description provided for @insightsNoFinanceTitle.
  ///
  /// In en, this message translates to:
  /// **'No finance data'**
  String get insightsNoFinanceTitle;

  /// No description provided for @insightsNoFinanceBody.
  ///
  /// In en, this message translates to:
  /// **'The finance reports returned no amounts for this range.'**
  String get insightsNoFinanceBody;

  /// No description provided for @settingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Profile, preferences, security and sessions.'**
  String get settingsSubtitle;

  /// No description provided for @settingsAppearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance & language'**
  String get settingsAppearanceTitle;

  /// No description provided for @settingsThemeLabel.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsThemeLabel;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsLanguageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguageLabel;

  /// No description provided for @settingsLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English (LTR)'**
  String get settingsLanguageEnglish;

  /// No description provided for @settingsLanguagePersian.
  ///
  /// In en, this message translates to:
  /// **'فارسی (RTL)'**
  String get settingsLanguagePersian;

  /// No description provided for @settingsAppearanceHint.
  ///
  /// In en, this message translates to:
  /// **'The entire interface mirrors to right-to-left with the Vazirmatn typeface in Persian.'**
  String get settingsAppearanceHint;

  /// No description provided for @settingsAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsAccountTitle;

  /// No description provided for @settingsVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get settingsVerified;

  /// No description provided for @settingsUnverified.
  ///
  /// In en, this message translates to:
  /// **'Unverified'**
  String get settingsUnverified;

  /// No description provided for @settingsTimezoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Timezone'**
  String get settingsTimezoneLabel;

  /// No description provided for @settingsLocaleLabel.
  ///
  /// In en, this message translates to:
  /// **'Locale'**
  String get settingsLocaleLabel;

  /// No description provided for @settingsProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get settingsProfileTitle;

  /// No description provided for @settingsProfileHint.
  ///
  /// In en, this message translates to:
  /// **'Your name appears across the workspace. Use an IANA timezone name.'**
  String get settingsProfileHint;

  /// No description provided for @settingsSaveProfile.
  ///
  /// In en, this message translates to:
  /// **'Save profile'**
  String get settingsSaveProfile;

  /// No description provided for @settingsProfileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile saved.'**
  String get settingsProfileSaved;

  /// No description provided for @settingsPreferencesTitle.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get settingsPreferencesTitle;

  /// No description provided for @settingsRegionalTitle.
  ///
  /// In en, this message translates to:
  /// **'Regional'**
  String get settingsRegionalTitle;

  /// No description provided for @settingsWeekStartLabel.
  ///
  /// In en, this message translates to:
  /// **'Week starts on'**
  String get settingsWeekStartLabel;

  /// No description provided for @settingsDateFormatLabel.
  ///
  /// In en, this message translates to:
  /// **'Date format'**
  String get settingsDateFormatLabel;

  /// No description provided for @settingsTimeFormatLabel.
  ///
  /// In en, this message translates to:
  /// **'Time format'**
  String get settingsTimeFormatLabel;

  /// No description provided for @settingsDatetimeFormatLabel.
  ///
  /// In en, this message translates to:
  /// **'Date & time format'**
  String get settingsDatetimeFormatLabel;

  /// No description provided for @settingsDefaultCurrencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Default currency'**
  String get settingsDefaultCurrencyLabel;

  /// No description provided for @settingsLocaleEnglishUS.
  ///
  /// In en, this message translates to:
  /// **'English (US)'**
  String get settingsLocaleEnglishUS;

  /// No description provided for @settingsLocalePersianIran.
  ///
  /// In en, this message translates to:
  /// **'فارسی (ایران)'**
  String get settingsLocalePersianIran;

  /// No description provided for @settingsNotificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsNotificationsTitle;

  /// No description provided for @settingsEmailNotifications.
  ///
  /// In en, this message translates to:
  /// **'Email notifications'**
  String get settingsEmailNotifications;

  /// No description provided for @settingsPushNotifications.
  ///
  /// In en, this message translates to:
  /// **'Push notifications'**
  String get settingsPushNotifications;

  /// No description provided for @settingsTaskReminders.
  ///
  /// In en, this message translates to:
  /// **'Task reminders'**
  String get settingsTaskReminders;

  /// No description provided for @settingsDeadlineReminders.
  ///
  /// In en, this message translates to:
  /// **'Deadline reminders'**
  String get settingsDeadlineReminders;

  /// No description provided for @settingsCalendarReminders.
  ///
  /// In en, this message translates to:
  /// **'Calendar reminders'**
  String get settingsCalendarReminders;

  /// No description provided for @settingsBudgetAlerts.
  ///
  /// In en, this message translates to:
  /// **'Budget alerts'**
  String get settingsBudgetAlerts;

  /// No description provided for @settingsGoalReminders.
  ///
  /// In en, this message translates to:
  /// **'Goal reminders'**
  String get settingsGoalReminders;

  /// No description provided for @settingsHabitReminders.
  ///
  /// In en, this message translates to:
  /// **'Habit reminders'**
  String get settingsHabitReminders;

  /// No description provided for @settingsTasksTitle.
  ///
  /// In en, this message translates to:
  /// **'Task defaults'**
  String get settingsTasksTitle;

  /// No description provided for @settingsShowCompleted.
  ///
  /// In en, this message translates to:
  /// **'Show completed tasks'**
  String get settingsShowCompleted;

  /// No description provided for @settingsAutoArchive.
  ///
  /// In en, this message translates to:
  /// **'Auto-archive completed tasks'**
  String get settingsAutoArchive;

  /// No description provided for @settingsAutoArchiveDays.
  ///
  /// In en, this message translates to:
  /// **'Archive after (days)'**
  String get settingsAutoArchiveDays;

  /// No description provided for @settingsDefaultDuration.
  ///
  /// In en, this message translates to:
  /// **'Default duration (minutes)'**
  String get settingsDefaultDuration;

  /// No description provided for @settingsAiTitle.
  ///
  /// In en, this message translates to:
  /// **'AI preferences'**
  String get settingsAiTitle;

  /// No description provided for @settingsAiEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enable AI features'**
  String get settingsAiEnabled;

  /// No description provided for @settingsAiModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get settingsAiModel;

  /// No description provided for @settingsAiTemperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature (0–2)'**
  String get settingsAiTemperature;

  /// No description provided for @settingsAiMaxTokens.
  ///
  /// In en, this message translates to:
  /// **'Max tokens'**
  String get settingsAiMaxTokens;

  /// No description provided for @settingsAiApprovalRequests.
  ///
  /// In en, this message translates to:
  /// **'Request approval for AI actions'**
  String get settingsAiApprovalRequests;

  /// No description provided for @settingsAiAutoRead.
  ///
  /// In en, this message translates to:
  /// **'Auto-execute read-only actions'**
  String get settingsAiAutoRead;

  /// No description provided for @settingsAiAutoControlled.
  ///
  /// In en, this message translates to:
  /// **'Auto-execute controlled actions'**
  String get settingsAiAutoControlled;

  /// No description provided for @settingsAiApprovalSensitive.
  ///
  /// In en, this message translates to:
  /// **'Require approval for sensitive actions'**
  String get settingsAiApprovalSensitive;

  /// No description provided for @settingsPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get settingsPrivacyTitle;

  /// No description provided for @settingsAnalytics.
  ///
  /// In en, this message translates to:
  /// **'Usage analytics'**
  String get settingsAnalytics;

  /// No description provided for @settingsCrashReporting.
  ///
  /// In en, this message translates to:
  /// **'Crash reporting'**
  String get settingsCrashReporting;

  /// No description provided for @settingsDataSharing.
  ///
  /// In en, this message translates to:
  /// **'Share anonymized data'**
  String get settingsDataSharing;

  /// No description provided for @settingsSavePreferences.
  ///
  /// In en, this message translates to:
  /// **'Save preferences'**
  String get settingsSavePreferences;

  /// No description provided for @settingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Preferences saved.'**
  String get settingsSaved;

  /// No description provided for @settingsInvalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number.'**
  String get settingsInvalidNumber;

  /// No description provided for @settingsNoChanges.
  ///
  /// In en, this message translates to:
  /// **'No changes to save.'**
  String get settingsNoChanges;

  /// No description provided for @settingsSecurityTitle.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get settingsSecurityTitle;

  /// No description provided for @settingsChangePasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get settingsChangePasswordTitle;

  /// No description provided for @settingsCurrentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get settingsCurrentPassword;

  /// No description provided for @settingsChangePasswordCta.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get settingsChangePasswordCta;

  /// No description provided for @settingsPasswordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed.'**
  String get settingsPasswordChanged;

  /// No description provided for @settingsSessionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Active sessions'**
  String get settingsSessionsTitle;

  /// No description provided for @settingsSessionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No active sessions were returned.'**
  String get settingsSessionsEmpty;

  /// No description provided for @settingsSessionCurrent.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get settingsSessionCurrent;

  /// No description provided for @settingsSessionIp.
  ///
  /// In en, this message translates to:
  /// **'IP {ip}'**
  String settingsSessionIp(String ip);

  /// No description provided for @settingsSessionStarted.
  ///
  /// In en, this message translates to:
  /// **'Started {date}'**
  String settingsSessionStarted(String date);

  /// No description provided for @settingsSessionExpires.
  ///
  /// In en, this message translates to:
  /// **'Expires {date}'**
  String settingsSessionExpires(String date);

  /// No description provided for @settingsRevokeSession.
  ///
  /// In en, this message translates to:
  /// **'Revoke session'**
  String get settingsRevokeSession;

  /// No description provided for @settingsRevokeSessionTitle.
  ///
  /// In en, this message translates to:
  /// **'Revoke this session?'**
  String get settingsRevokeSessionTitle;

  /// No description provided for @settingsRevokeSessionBody.
  ///
  /// In en, this message translates to:
  /// **'The session will be revoked and removed from the list.'**
  String get settingsRevokeSessionBody;

  /// No description provided for @settingsSessionRevoked.
  ///
  /// In en, this message translates to:
  /// **'Session revoked.'**
  String get settingsSessionRevoked;

  /// No description provided for @settingsRevokeAll.
  ///
  /// In en, this message translates to:
  /// **'Revoke all sessions'**
  String get settingsRevokeAll;

  /// No description provided for @settingsRevokeAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Revoke all sessions?'**
  String get settingsRevokeAllTitle;

  /// No description provided for @settingsRevokeAllBody.
  ///
  /// In en, this message translates to:
  /// **'All active sessions will be revoked and removed from the list, including this device\'s session.'**
  String get settingsRevokeAllBody;

  /// No description provided for @settingsRevokeAllDone.
  ///
  /// In en, this message translates to:
  /// **'Sessions revoked.'**
  String get settingsRevokeAllDone;

  /// No description provided for @notesNew.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get notesNew;

  /// No description provided for @notesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search notes…'**
  String get notesSearchHint;

  /// No description provided for @notesAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get notesAll;

  /// No description provided for @notesPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get notesPinned;

  /// No description provided for @notesArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get notesArchived;

  /// No description provided for @notesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get notesEmptyTitle;

  /// No description provided for @notesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create your first note to capture ideas and references.'**
  String get notesEmptyBody;

  /// No description provided for @notesNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'No notes match'**
  String get notesNoMatchTitle;

  /// No description provided for @notesNoMatchBody.
  ///
  /// In en, this message translates to:
  /// **'Try a different search or filter.'**
  String get notesNoMatchBody;

  /// No description provided for @notesUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled note'**
  String get notesUntitled;

  /// No description provided for @notesNewFolder.
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get notesNewFolder;

  /// No description provided for @notesFolderName.
  ///
  /// In en, this message translates to:
  /// **'Folder name'**
  String get notesFolderName;

  /// No description provided for @notesAllFolders.
  ///
  /// In en, this message translates to:
  /// **'All folders'**
  String get notesAllFolders;

  /// No description provided for @notesTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get notesTitleLabel;

  /// No description provided for @notesBodyLabel.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get notesBodyLabel;

  /// No description provided for @notesBodyHint.
  ///
  /// In en, this message translates to:
  /// **'Write… use [[…]] to mention a project, goal or person.'**
  String get notesBodyHint;

  /// No description provided for @notesSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get notesSaving;

  /// No description provided for @notesSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get notesSaved;

  /// No description provided for @notesSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Save failed'**
  String get notesSaveFailed;

  /// No description provided for @notesPin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get notesPin;

  /// No description provided for @notesUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get notesUnpin;

  /// No description provided for @notesArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get notesArchive;

  /// No description provided for @notesUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Unarchive'**
  String get notesUnarchive;

  /// No description provided for @notesVersions.
  ///
  /// In en, this message translates to:
  /// **'Version history'**
  String get notesVersions;

  /// No description provided for @notesVersionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No earlier versions yet.'**
  String get notesVersionsEmpty;

  /// No description provided for @notesDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete note?'**
  String get notesDeleteTitle;

  /// No description provided for @notesDeleted.
  ///
  /// In en, this message translates to:
  /// **'Note deleted'**
  String get notesDeleted;

  /// No description provided for @notesSelectTitle.
  ///
  /// In en, this message translates to:
  /// **'Select a note'**
  String get notesSelectTitle;

  /// No description provided for @notesSelectBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a note from the list, or create a new one.'**
  String get notesSelectBody;

  /// No description provided for @notesVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String notesVersionLabel(int version);

  /// No description provided for @attachmentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Attachments'**
  String get attachmentsTitle;

  /// No description provided for @attachmentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No attachments yet.'**
  String get attachmentsEmpty;

  /// No description provided for @attachmentsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add attachment'**
  String get attachmentsAdd;

  /// No description provided for @attachmentsDeleted.
  ///
  /// In en, this message translates to:
  /// **'Attachment deleted'**
  String get attachmentsDeleted;

  /// No description provided for @attachmentsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete attachment?'**
  String get attachmentsDeleteTitle;

  /// No description provided for @notificationsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No notifications'**
  String get notificationsEmptyTitle;

  /// No description provided for @notificationsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'New notifications will appear here.'**
  String get notificationsEmptyBody;

  /// No description provided for @notificationsMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get notificationsMarkAllRead;

  /// No description provided for @notificationsUnreadOnly.
  ///
  /// In en, this message translates to:
  /// **'Unread only'**
  String get notificationsUnreadOnly;

  /// No description provided for @notificationsAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get notificationsAll;

  /// No description provided for @searchNoResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get searchNoResultsTitle;

  /// No description provided for @searchNoResultsBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing matched your search.'**
  String get searchNoResultsBody;

  /// No description provided for @searchHintBody.
  ///
  /// In en, this message translates to:
  /// **'Search tasks, projects, people, notes and more from one place.'**
  String get searchHintBody;

  /// No description provided for @aiNewConversation.
  ///
  /// In en, this message translates to:
  /// **'New conversation'**
  String get aiNewConversation;

  /// No description provided for @aiEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No conversations yet'**
  String get aiEmptyTitle;

  /// No description provided for @aiEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Start a conversation with the assistant.'**
  String get aiEmptyBody;

  /// No description provided for @aiMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Message the assistant…'**
  String get aiMessageHint;

  /// No description provided for @aiSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get aiSend;

  /// No description provided for @aiYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get aiYou;

  /// No description provided for @aiAssistantLabel.
  ///
  /// In en, this message translates to:
  /// **'Assistant'**
  String get aiAssistantLabel;

  /// No description provided for @aiNoMessages.
  ///
  /// In en, this message translates to:
  /// **'No messages yet. Send the first one below.'**
  String get aiNoMessages;

  /// No description provided for @aiConversationTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Conversation title'**
  String get aiConversationTitleLabel;

  /// No description provided for @aiDeleteConversationTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete conversation?'**
  String get aiDeleteConversationTitle;

  /// No description provided for @aiConversationDeleted.
  ///
  /// In en, this message translates to:
  /// **'Conversation deleted'**
  String get aiConversationDeleted;

  /// No description provided for @aiApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get aiApprove;

  /// No description provided for @aiReject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get aiReject;

  /// No description provided for @aiApprovalPending.
  ///
  /// In en, this message translates to:
  /// **'Approval requested'**
  String get aiApprovalPending;

  /// No description provided for @aiSelectTitle.
  ///
  /// In en, this message translates to:
  /// **'Select a conversation'**
  String get aiSelectTitle;

  /// No description provided for @aiSelectBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a conversation, or start a new one.'**
  String get aiSelectBody;

  /// No description provided for @aiUntitledConversation.
  ///
  /// In en, this message translates to:
  /// **'Untitled conversation'**
  String get aiUntitledConversation;

  /// No description provided for @voiceUploadAudio.
  ///
  /// In en, this message translates to:
  /// **'Upload audio'**
  String get voiceUploadAudio;

  /// No description provided for @voicePickAudio.
  ///
  /// In en, this message translates to:
  /// **'Choose an audio file to transcribe.'**
  String get voicePickAudio;

  /// No description provided for @voiceTranscriptionTitle.
  ///
  /// In en, this message translates to:
  /// **'Transcription'**
  String get voiceTranscriptionTitle;

  /// No description provided for @voiceNoTranscription.
  ///
  /// In en, this message translates to:
  /// **'No transcription yet. Upload audio to start one.'**
  String get voiceNoTranscription;

  /// No description provided for @voiceRefreshStatus.
  ///
  /// In en, this message translates to:
  /// **'Refresh status'**
  String get voiceRefreshStatus;

  /// No description provided for @voiceInterpretTitle.
  ///
  /// In en, this message translates to:
  /// **'Interpret a command'**
  String get voiceInterpretTitle;

  /// No description provided for @voiceCommandHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Add a task to call Sara tomorrow'**
  String get voiceCommandHint;

  /// No description provided for @voiceInterpret.
  ///
  /// In en, this message translates to:
  /// **'Interpret'**
  String get voiceInterpret;

  /// No description provided for @voiceIntent.
  ///
  /// In en, this message translates to:
  /// **'Intent'**
  String get voiceIntent;

  /// No description provided for @voiceConfidence.
  ///
  /// In en, this message translates to:
  /// **'Confidence'**
  String get voiceConfidence;

  /// No description provided for @voiceTranscriptLabel.
  ///
  /// In en, this message translates to:
  /// **'Transcript'**
  String get voiceTranscriptLabel;

  /// No description provided for @voiceCommandLabel.
  ///
  /// In en, this message translates to:
  /// **'Command'**
  String get voiceCommandLabel;

  /// No description provided for @voiceStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get voiceStatusLabel;

  /// No description provided for @insightsAnalyticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get insightsAnalyticsTitle;

  /// No description provided for @insightsSeriesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No series data for this range.'**
  String get insightsSeriesEmpty;

  /// No description provided for @overviewSchedule.
  ///
  /// In en, this message translates to:
  /// **'Today\'s schedule'**
  String get overviewSchedule;

  /// No description provided for @overviewProjects.
  ///
  /// In en, this message translates to:
  /// **'Active projects'**
  String get overviewProjects;

  /// No description provided for @overviewGoals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get overviewGoals;

  /// No description provided for @overviewHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get overviewHabits;

  /// No description provided for @overviewFinance.
  ///
  /// In en, this message translates to:
  /// **'Finance snapshot'**
  String get overviewFinance;

  /// No description provided for @overviewTimeAllocation.
  ///
  /// In en, this message translates to:
  /// **'Time allocation'**
  String get overviewTimeAllocation;

  /// No description provided for @overviewNoData.
  ///
  /// In en, this message translates to:
  /// **'No data yet.'**
  String get overviewNoData;

  /// No description provided for @overviewEvents.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get overviewEvents;

  /// No description provided for @overviewTasksCount.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get overviewTasksCount;

  /// No description provided for @quickCaptureNoteSaved.
  ///
  /// In en, this message translates to:
  /// **'Note saved'**
  String get quickCaptureNoteSaved;

  /// No description provided for @quickCaptureReminderSaved.
  ///
  /// In en, this message translates to:
  /// **'Reminder saved'**
  String get quickCaptureReminderSaved;

  /// No description provided for @voiceConfirmCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get voiceConfirmCreate;

  /// No description provided for @navAreas.
  ///
  /// In en, this message translates to:
  /// **'Areas'**
  String get navAreas;

  /// No description provided for @areasTitle.
  ///
  /// In en, this message translates to:
  /// **'Life areas'**
  String get areasTitle;

  /// No description provided for @areasSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Ongoing responsibilities that connect projects, goals, habits and people.'**
  String get areasSubtitle;

  /// No description provided for @areasNew.
  ///
  /// In en, this message translates to:
  /// **'New area'**
  String get areasNew;

  /// No description provided for @areasEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit area'**
  String get areasEdit;

  /// No description provided for @areasNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Area name'**
  String get areasNameLabel;

  /// No description provided for @areasColorLabel.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get areasColorLabel;

  /// No description provided for @areasEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No areas yet'**
  String get areasEmptyTitle;

  /// No description provided for @areasEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Areas are yours to define — nothing is prefilled. Create your first area, then attach projects, goals, tasks, habits, notes, people and money to it.'**
  String get areasEmptyBody;

  /// No description provided for @areasCreated.
  ///
  /// In en, this message translates to:
  /// **'Area created'**
  String get areasCreated;

  /// No description provided for @areasSaved.
  ///
  /// In en, this message translates to:
  /// **'Area saved'**
  String get areasSaved;

  /// No description provided for @areasDeleted.
  ///
  /// In en, this message translates to:
  /// **'Area deleted'**
  String get areasDeleted;

  /// No description provided for @areasDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete area?'**
  String get areasDeleteTitle;

  /// No description provided for @areasDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”? Linked items keep existing; they just lose this area.'**
  String areasDeleteBody(String name);

  /// No description provided for @areasArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get areasArchived;

  /// No description provided for @areasArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get areasArchive;

  /// No description provided for @areasUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Unarchive'**
  String get areasUnarchive;

  /// No description provided for @areasBack.
  ///
  /// In en, this message translates to:
  /// **'Back to areas'**
  String get areasBack;

  /// No description provided for @areasLinkedTitle.
  ///
  /// In en, this message translates to:
  /// **'Linked items'**
  String get areasLinkedTitle;

  /// No description provided for @areasLinkedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing is linked to this area yet.'**
  String get areasLinkedEmpty;

  /// No description provided for @areasCountsTitle.
  ///
  /// In en, this message translates to:
  /// **'At a glance'**
  String get areasCountsTitle;

  /// No description provided for @areaLabel.
  ///
  /// In en, this message translates to:
  /// **'Area'**
  String get areaLabel;

  /// No description provided for @areaNone.
  ///
  /// In en, this message translates to:
  /// **'No area'**
  String get areaNone;

  /// No description provided for @relationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Related'**
  String get relationsTitle;

  /// No description provided for @relationsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add link'**
  String get relationsAdd;

  /// No description provided for @relationsOutgoing.
  ///
  /// In en, this message translates to:
  /// **'Outgoing'**
  String get relationsOutgoing;

  /// No description provided for @relationsIncoming.
  ///
  /// In en, this message translates to:
  /// **'Incoming'**
  String get relationsIncoming;

  /// No description provided for @relationsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No links yet'**
  String get relationsEmpty;

  /// No description provided for @relationsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Link this to a project, goal, person or note.'**
  String get relationsEmptyBody;

  /// No description provided for @relationsAdded.
  ///
  /// In en, this message translates to:
  /// **'Link added'**
  String get relationsAdded;

  /// No description provided for @relationsDeleted.
  ///
  /// In en, this message translates to:
  /// **'Link removed'**
  String get relationsDeleted;

  /// No description provided for @relationsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove link?'**
  String get relationsDeleteTitle;

  /// No description provided for @relationsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Remove the link to “{title}”?'**
  String relationsDeleteBody(String title);

  /// No description provided for @relationTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Relation'**
  String get relationTypeLabel;

  /// No description provided for @relationsPickEntity.
  ///
  /// In en, this message translates to:
  /// **'Choose an item'**
  String get relationsPickEntity;

  /// No description provided for @relationsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search tasks, projects, goals, people…'**
  String get relationsSearchHint;

  /// No description provided for @relationsNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matching items'**
  String get relationsNoResults;

  /// No description provided for @backlinksTitle.
  ///
  /// In en, this message translates to:
  /// **'Backlinks'**
  String get backlinksTitle;

  /// No description provided for @backlinksEmpty.
  ///
  /// In en, this message translates to:
  /// **'No mentions yet. Reference this with [[…]] in a note.'**
  String get backlinksEmpty;

  /// No description provided for @activityTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activityTitle;

  /// No description provided for @activityGlobalTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent activity'**
  String get activityGlobalTitle;

  /// No description provided for @activityEmpty.
  ///
  /// In en, this message translates to:
  /// **'No activity yet.'**
  String get activityEmpty;

  /// No description provided for @entityTypeTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get entityTypeTask;

  /// No description provided for @entityTypeProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get entityTypeProject;

  /// No description provided for @entityTypeProjectNode.
  ///
  /// In en, this message translates to:
  /// **'Project node'**
  String get entityTypeProjectNode;

  /// No description provided for @entityTypeGoal.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get entityTypeGoal;

  /// No description provided for @entityTypeHabit.
  ///
  /// In en, this message translates to:
  /// **'Habit'**
  String get entityTypeHabit;

  /// No description provided for @entityTypeContact.
  ///
  /// In en, this message translates to:
  /// **'Person'**
  String get entityTypeContact;

  /// No description provided for @entityTypeNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get entityTypeNote;

  /// No description provided for @entityTypeEvent.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get entityTypeEvent;

  /// No description provided for @entityTypeTransaction.
  ///
  /// In en, this message translates to:
  /// **'Transaction'**
  String get entityTypeTransaction;

  /// No description provided for @entityTypeArea.
  ///
  /// In en, this message translates to:
  /// **'Area'**
  String get entityTypeArea;

  /// No description provided for @entityTypeTag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get entityTypeTag;

  /// No description provided for @relationBelongsTo.
  ///
  /// In en, this message translates to:
  /// **'Belongs to'**
  String get relationBelongsTo;

  /// No description provided for @relationBlocks.
  ///
  /// In en, this message translates to:
  /// **'Blocks'**
  String get relationBlocks;

  /// No description provided for @relationRelated.
  ///
  /// In en, this message translates to:
  /// **'Related'**
  String get relationRelated;

  /// No description provided for @relationMentions.
  ///
  /// In en, this message translates to:
  /// **'Mentions'**
  String get relationMentions;

  /// No description provided for @relationWaitingOn.
  ///
  /// In en, this message translates to:
  /// **'Waiting on'**
  String get relationWaitingOn;

  /// No description provided for @relationFunds.
  ///
  /// In en, this message translates to:
  /// **'Funds'**
  String get relationFunds;

  /// No description provided for @relationServes.
  ///
  /// In en, this message translates to:
  /// **'Serves'**
  String get relationServes;

  /// No description provided for @relationInvolves.
  ///
  /// In en, this message translates to:
  /// **'Involves'**
  String get relationInvolves;

  /// No description provided for @pickerSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get pickerSelect;

  /// No description provided for @pickerClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get pickerClear;

  /// No description provided for @pickerAllTypes.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get pickerAllTypes;

  /// No description provided for @pickerSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String pickerSelectedCount(int count);

  /// No description provided for @tagsLabel.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tagsLabel;

  /// No description provided for @tagsAddHint.
  ///
  /// In en, this message translates to:
  /// **'New tag name'**
  String get tagsAddHint;

  /// No description provided for @tagsCreate.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get tagsCreate;

  /// No description provided for @tagsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tags yet'**
  String get tagsEmpty;

  /// No description provided for @rollupTasks.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} tasks'**
  String rollupTasks(int done, int total);

  /// No description provided for @rollupHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h logged'**
  String rollupHours(String hours);

  /// No description provided for @rollupSpent.
  ///
  /// In en, this message translates to:
  /// **'Spent {amount}'**
  String rollupSpent(String amount);

  /// No description provided for @rollupBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget {amount}'**
  String rollupBudget(String amount);

  /// No description provided for @rollupNextDeadline.
  ///
  /// In en, this message translates to:
  /// **'Next deadline {date}'**
  String rollupNextDeadline(String date);

  /// No description provided for @rollupLastContact.
  ///
  /// In en, this message translates to:
  /// **'Last contact {date}'**
  String rollupLastContact(String date);

  /// No description provided for @rollupOpenPromises.
  ///
  /// In en, this message translates to:
  /// **'{count} open promises'**
  String rollupOpenPromises(int count);

  /// No description provided for @rollupAdherence.
  ///
  /// In en, this message translates to:
  /// **'{percent}% adherence'**
  String rollupAdherence(int percent);

  /// No description provided for @rollupKr.
  ///
  /// In en, this message translates to:
  /// **'{percent}% key results'**
  String rollupKr(int percent);

  /// No description provided for @rollupLinked.
  ///
  /// In en, this message translates to:
  /// **'{count} linked'**
  String rollupLinked(int count);

  /// No description provided for @projSecTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get projSecTasks;

  /// No description provided for @projSecGoals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get projSecGoals;

  /// No description provided for @projSecPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get projSecPeople;

  /// No description provided for @projSecMoney.
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get projSecMoney;

  /// No description provided for @projSecNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get projSecNotes;

  /// No description provided for @projSecAttachments.
  ///
  /// In en, this message translates to:
  /// **'Attachments'**
  String get projSecAttachments;

  /// No description provided for @projSecEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing linked yet.'**
  String get projSecEmpty;

  /// No description provided for @notesEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get notesEdit;

  /// No description provided for @notesCreated.
  ///
  /// In en, this message translates to:
  /// **'Note created'**
  String get notesCreated;

  /// No description provided for @notesDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Delete “{title}”?'**
  String notesDeleteBody(String title);

  /// No description provided for @notesBack.
  ///
  /// In en, this message translates to:
  /// **'Back to notes'**
  String get notesBack;

  /// No description provided for @notesLinkEntity.
  ///
  /// In en, this message translates to:
  /// **'Link to item'**
  String get notesLinkEntity;

  /// No description provided for @notesInsertMention.
  ///
  /// In en, this message translates to:
  /// **'Insert mention'**
  String get notesInsertMention;

  /// No description provided for @formProjectLabel.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get formProjectLabel;

  /// No description provided for @formProjectNodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Project node'**
  String get formProjectNodeLabel;

  /// No description provided for @formGoalLabel.
  ///
  /// In en, this message translates to:
  /// **'Goal'**
  String get formGoalLabel;

  /// No description provided for @formPersonLabel.
  ///
  /// In en, this message translates to:
  /// **'Person'**
  String get formPersonLabel;

  /// No description provided for @formPeopleLabel.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get formPeopleLabel;

  /// No description provided for @formTaskLabel.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get formTaskLabel;

  /// No description provided for @formHabitLabel.
  ///
  /// In en, this message translates to:
  /// **'Habit'**
  String get formHabitLabel;

  /// No description provided for @navWeekBoard.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get navWeekBoard;

  /// No description provided for @navWeeklyReview.
  ///
  /// In en, this message translates to:
  /// **'Weekly review'**
  String get navWeeklyReview;

  /// No description provided for @p2List.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get p2List;

  /// No description provided for @p2Board.
  ///
  /// In en, this message translates to:
  /// **'Board'**
  String get p2Board;

  /// No description provided for @p2SavedViews.
  ///
  /// In en, this message translates to:
  /// **'Saved views'**
  String get p2SavedViews;

  /// No description provided for @p2SaveView.
  ///
  /// In en, this message translates to:
  /// **'Save view'**
  String get p2SaveView;

  /// No description provided for @p2ViewName.
  ///
  /// In en, this message translates to:
  /// **'View name'**
  String get p2ViewName;

  /// No description provided for @p2NoSavedViews.
  ///
  /// In en, this message translates to:
  /// **'No saved views yet'**
  String get p2NoSavedViews;

  /// No description provided for @p2DeleteView.
  ///
  /// In en, this message translates to:
  /// **'Delete view'**
  String get p2DeleteView;

  /// No description provided for @p2All.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get p2All;

  /// No description provided for @p2WeekBoardTitle.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get p2WeekBoardTitle;

  /// No description provided for @p2WeekBoardSub.
  ///
  /// In en, this message translates to:
  /// **'Saturday–Friday, Jalali. Drag a card to another day.'**
  String get p2WeekBoardSub;

  /// No description provided for @p2PrevWeek.
  ///
  /// In en, this message translates to:
  /// **'Previous week'**
  String get p2PrevWeek;

  /// No description provided for @p2NextWeek.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get p2NextWeek;

  /// No description provided for @p2Today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get p2Today;

  /// No description provided for @p2CardTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get p2CardTask;

  /// No description provided for @p2CardHabit.
  ///
  /// In en, this message translates to:
  /// **'Habit'**
  String get p2CardHabit;

  /// No description provided for @p2CardEvent.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get p2CardEvent;

  /// No description provided for @p2CardPromise.
  ///
  /// In en, this message translates to:
  /// **'Promise'**
  String get p2CardPromise;

  /// No description provided for @p2CardAlert.
  ///
  /// In en, this message translates to:
  /// **'Budget alert'**
  String get p2CardAlert;

  /// No description provided for @p2EmptyDay.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned'**
  String get p2EmptyDay;

  /// No description provided for @p2Dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get p2Dashboard;

  /// No description provided for @p2KpiDelta.
  ///
  /// In en, this message translates to:
  /// **'vs previous'**
  String get p2KpiDelta;

  /// No description provided for @p2LinkedToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get p2LinkedToday;

  /// No description provided for @p2GoalsAtRisk.
  ///
  /// In en, this message translates to:
  /// **'Goals at risk'**
  String get p2GoalsAtRisk;

  /// No description provided for @p2OverduePeople.
  ///
  /// In en, this message translates to:
  /// **'People overdue'**
  String get p2OverduePeople;

  /// No description provided for @p2BudgetAlerts.
  ///
  /// In en, this message translates to:
  /// **'Budget alerts'**
  String get p2BudgetAlerts;

  /// No description provided for @p2ProjectsNoNext.
  ///
  /// In en, this message translates to:
  /// **'Projects with no next action'**
  String get p2ProjectsNoNext;

  /// No description provided for @p2Open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get p2Open;

  /// No description provided for @p2Heatmap.
  ///
  /// In en, this message translates to:
  /// **'Year heatmap'**
  String get p2Heatmap;

  /// No description provided for @p2Streak.
  ///
  /// In en, this message translates to:
  /// **'Streak'**
  String get p2Streak;

  /// No description provided for @p2Strength.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get p2Strength;

  /// No description provided for @p2Days.
  ///
  /// In en, this message translates to:
  /// **'days'**
  String get p2Days;

  /// No description provided for @p2Cashflow.
  ///
  /// In en, this message translates to:
  /// **'Cash flow'**
  String get p2Cashflow;

  /// No description provided for @p2SpendCategory.
  ///
  /// In en, this message translates to:
  /// **'Spend by category'**
  String get p2SpendCategory;

  /// No description provided for @p2SpendProject.
  ///
  /// In en, this message translates to:
  /// **'Spend by project'**
  String get p2SpendProject;

  /// No description provided for @p2NetWorthTrend.
  ///
  /// In en, this message translates to:
  /// **'Net worth trend'**
  String get p2NetWorthTrend;

  /// No description provided for @p2DailySeries.
  ///
  /// In en, this message translates to:
  /// **'Daily series'**
  String get p2DailySeries;

  /// No description provided for @p2Income.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get p2Income;

  /// No description provided for @p2Expenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get p2Expenses;

  /// No description provided for @p2Net.
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get p2Net;

  /// No description provided for @p2NoChartData.
  ///
  /// In en, this message translates to:
  /// **'No chart data yet'**
  String get p2NoChartData;

  /// No description provided for @p2Horizons.
  ///
  /// In en, this message translates to:
  /// **'Horizons'**
  String get p2Horizons;

  /// No description provided for @p2HorizonInbox.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get p2HorizonInbox;

  /// No description provided for @p2HorizonToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get p2HorizonToday;

  /// No description provided for @p2HorizonEvening.
  ///
  /// In en, this message translates to:
  /// **'This evening'**
  String get p2HorizonEvening;

  /// No description provided for @p2HorizonUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get p2HorizonUpcoming;

  /// No description provided for @p2HorizonAnytime.
  ///
  /// In en, this message translates to:
  /// **'Anytime'**
  String get p2HorizonAnytime;

  /// No description provided for @p2HorizonSomeday.
  ///
  /// In en, this message translates to:
  /// **'Someday'**
  String get p2HorizonSomeday;

  /// No description provided for @p2HorizonLogbook.
  ///
  /// In en, this message translates to:
  /// **'Logbook'**
  String get p2HorizonLogbook;

  /// No description provided for @p2Rollover.
  ///
  /// In en, this message translates to:
  /// **'rolled ×{count}'**
  String p2Rollover(String count);

  /// No description provided for @p2SmartFilters.
  ///
  /// In en, this message translates to:
  /// **'Smart filters'**
  String get p2SmartFilters;

  /// No description provided for @p2FilterNextActions.
  ///
  /// In en, this message translates to:
  /// **'Next actions'**
  String get p2FilterNextActions;

  /// No description provided for @p2FilterBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get p2FilterBlocked;

  /// No description provided for @p2FilterOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get p2FilterOverdue;

  /// No description provided for @p2FilterDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get p2FilterDueToday;

  /// No description provided for @p2FilterHighPriority.
  ///
  /// In en, this message translates to:
  /// **'High priority'**
  String get p2FilterHighPriority;

  /// No description provided for @p2FilterNoProject.
  ///
  /// In en, this message translates to:
  /// **'No project'**
  String get p2FilterNoProject;

  /// No description provided for @p2FilterWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting on people'**
  String get p2FilterWaiting;

  /// No description provided for @p2Blocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get p2Blocked;

  /// No description provided for @p2NextAction.
  ///
  /// In en, this message translates to:
  /// **'Next action'**
  String get p2NextAction;

  /// No description provided for @p2Outcome.
  ///
  /// In en, this message translates to:
  /// **'Outcome'**
  String get p2Outcome;

  /// No description provided for @p2OutcomeHint.
  ///
  /// In en, this message translates to:
  /// **'One sentence: what done looks like'**
  String get p2OutcomeHint;

  /// No description provided for @p2TargetDate.
  ///
  /// In en, this message translates to:
  /// **'Target date'**
  String get p2TargetDate;

  /// No description provided for @p2GoalStrictHint.
  ///
  /// In en, this message translates to:
  /// **'Strict goal: an outcome sentence, a target date and 2–5 key results. Scoring 0.7 means good.'**
  String get p2GoalStrictHint;

  /// No description provided for @p2KrSource.
  ///
  /// In en, this message translates to:
  /// **'Auto source'**
  String get p2KrSource;

  /// No description provided for @p2KrSourceNone.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get p2KrSourceNone;

  /// No description provided for @p2KrSourceHabit.
  ///
  /// In en, this message translates to:
  /// **'Habit adherence'**
  String get p2KrSourceHabit;

  /// No description provided for @p2KrSourceEnvelope.
  ///
  /// In en, this message translates to:
  /// **'Envelope balance'**
  String get p2KrSourceEnvelope;

  /// No description provided for @p2KrSourceTasks.
  ///
  /// In en, this message translates to:
  /// **'Completed tasks'**
  String get p2KrSourceTasks;

  /// No description provided for @p2KrSourceProject.
  ///
  /// In en, this message translates to:
  /// **'Project completion'**
  String get p2KrSourceProject;

  /// No description provided for @p2KrSourceNote.
  ///
  /// In en, this message translates to:
  /// **'Note pages'**
  String get p2KrSourceNote;

  /// No description provided for @p2KrSourcePick.
  ///
  /// In en, this message translates to:
  /// **'Pick source'**
  String get p2KrSourcePick;

  /// No description provided for @p2HealthOnTrack.
  ///
  /// In en, this message translates to:
  /// **'On track'**
  String get p2HealthOnTrack;

  /// No description provided for @p2HealthAtRisk.
  ///
  /// In en, this message translates to:
  /// **'At risk'**
  String get p2HealthAtRisk;

  /// No description provided for @p2HealthOffTrack.
  ///
  /// In en, this message translates to:
  /// **'Off track'**
  String get p2HealthOffTrack;

  /// No description provided for @p2HealthDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get p2HealthDone;

  /// No description provided for @p2HabitCap.
  ///
  /// In en, this message translates to:
  /// **'Active habit cap'**
  String get p2HabitCap;

  /// No description provided for @p2HabitWaitlist.
  ///
  /// In en, this message translates to:
  /// **'Waitlist'**
  String get p2HabitWaitlist;

  /// No description provided for @p2HabitWaitlisted.
  ///
  /// In en, this message translates to:
  /// **'Waitlisted'**
  String get p2HabitWaitlisted;

  /// No description provided for @p2HabitKind.
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get p2HabitKind;

  /// No description provided for @p2HabitBuild.
  ///
  /// In en, this message translates to:
  /// **'Build'**
  String get p2HabitBuild;

  /// No description provided for @p2HabitBreak.
  ///
  /// In en, this message translates to:
  /// **'Break'**
  String get p2HabitBreak;

  /// No description provided for @p2HabitMaintain.
  ///
  /// In en, this message translates to:
  /// **'Maintain'**
  String get p2HabitMaintain;

  /// No description provided for @p2HabitCue.
  ///
  /// In en, this message translates to:
  /// **'Cue'**
  String get p2HabitCue;

  /// No description provided for @p2HabitCueHint.
  ///
  /// In en, this message translates to:
  /// **'After I … (when/where)'**
  String get p2HabitCueHint;

  /// No description provided for @p2HabitStack.
  ///
  /// In en, this message translates to:
  /// **'Routine stack'**
  String get p2HabitStack;

  /// No description provided for @p2HabitStackMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning stack'**
  String get p2HabitStackMorning;

  /// No description provided for @p2HabitStackEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening stack'**
  String get p2HabitStackEvening;

  /// No description provided for @p2HabitStackNone.
  ///
  /// In en, this message translates to:
  /// **'No stack'**
  String get p2HabitStackNone;

  /// No description provided for @p2HabitCapReached.
  ///
  /// In en, this message translates to:
  /// **'Cap reached — new habits go to the waitlist.'**
  String get p2HabitCapReached;

  /// No description provided for @p2Cadence.
  ///
  /// In en, this message translates to:
  /// **'Contact cadence (days)'**
  String get p2Cadence;

  /// No description provided for @p2CadenceOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get p2CadenceOverdue;

  /// No description provided for @p2CadenceThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get p2CadenceThisWeek;

  /// No description provided for @p2CadenceGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get p2CadenceGood;

  /// No description provided for @p2CadenceDormant.
  ///
  /// In en, this message translates to:
  /// **'Dormant'**
  String get p2CadenceDormant;

  /// No description provided for @p2LastTouch.
  ///
  /// In en, this message translates to:
  /// **'Last touch'**
  String get p2LastTouch;

  /// No description provided for @p2NextDue.
  ///
  /// In en, this message translates to:
  /// **'Next due'**
  String get p2NextDue;

  /// No description provided for @p2OpenPromise.
  ///
  /// In en, this message translates to:
  /// **'Open promise'**
  String get p2OpenPromise;

  /// No description provided for @p2ReachOutToday.
  ///
  /// In en, this message translates to:
  /// **'Reach out today'**
  String get p2ReachOutToday;

  /// No description provided for @p2RelationshipTimeline.
  ///
  /// In en, this message translates to:
  /// **'Relationship timeline'**
  String get p2RelationshipTimeline;

  /// No description provided for @p2NeverContacted.
  ///
  /// In en, this message translates to:
  /// **'No contact yet'**
  String get p2NeverContacted;

  /// No description provided for @p2FundingFunded.
  ///
  /// In en, this message translates to:
  /// **'Funded'**
  String get p2FundingFunded;

  /// No description provided for @p2FundingPartial.
  ///
  /// In en, this message translates to:
  /// **'Partially funded'**
  String get p2FundingPartial;

  /// No description provided for @p2FundingUnfunded.
  ///
  /// In en, this message translates to:
  /// **'Unfunded'**
  String get p2FundingUnfunded;

  /// No description provided for @p2FundingOverspent.
  ///
  /// In en, this message translates to:
  /// **'Overspent'**
  String get p2FundingOverspent;

  /// No description provided for @p2Envelopes.
  ///
  /// In en, this message translates to:
  /// **'Envelopes'**
  String get p2Envelopes;

  /// No description provided for @p2Recurring.
  ///
  /// In en, this message translates to:
  /// **'Recurring'**
  String get p2Recurring;

  /// No description provided for @p2Payees.
  ///
  /// In en, this message translates to:
  /// **'Payees'**
  String get p2Payees;

  /// No description provided for @p2Journal.
  ///
  /// In en, this message translates to:
  /// **'Journal'**
  String get p2Journal;

  /// No description provided for @p2Reconciliation.
  ///
  /// In en, this message translates to:
  /// **'Reconciliation'**
  String get p2Reconciliation;

  /// No description provided for @p2CatchUp.
  ///
  /// In en, this message translates to:
  /// **'Catch up'**
  String get p2CatchUp;

  /// No description provided for @p2MissedPeriods.
  ///
  /// In en, this message translates to:
  /// **'missed periods'**
  String get p2MissedPeriods;

  /// No description provided for @p2AddRecurring.
  ///
  /// In en, this message translates to:
  /// **'Add recurring'**
  String get p2AddRecurring;

  /// No description provided for @p2AddPayee.
  ///
  /// In en, this message translates to:
  /// **'Add payee'**
  String get p2AddPayee;

  /// No description provided for @p2StartReconciliation.
  ///
  /// In en, this message translates to:
  /// **'Start reconciliation'**
  String get p2StartReconciliation;

  /// No description provided for @p2StatementBalance.
  ///
  /// In en, this message translates to:
  /// **'Statement balance'**
  String get p2StatementBalance;

  /// No description provided for @p2Difference.
  ///
  /// In en, this message translates to:
  /// **'Difference'**
  String get p2Difference;

  /// No description provided for @p2Para.
  ///
  /// In en, this message translates to:
  /// **'PARA bucket'**
  String get p2Para;

  /// No description provided for @p2ParaProjects.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get p2ParaProjects;

  /// No description provided for @p2ParaAreas.
  ///
  /// In en, this message translates to:
  /// **'Areas'**
  String get p2ParaAreas;

  /// No description provided for @p2ParaResources.
  ///
  /// In en, this message translates to:
  /// **'Resources'**
  String get p2ParaResources;

  /// No description provided for @p2ParaArchives.
  ///
  /// In en, this message translates to:
  /// **'Archives'**
  String get p2ParaArchives;

  /// No description provided for @p2ParaInbox.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get p2ParaInbox;

  /// No description provided for @p2Template.
  ///
  /// In en, this message translates to:
  /// **'Template'**
  String get p2Template;

  /// No description provided for @p2TemplateMeeting.
  ///
  /// In en, this message translates to:
  /// **'Meeting'**
  String get p2TemplateMeeting;

  /// No description provided for @p2TemplateBook.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get p2TemplateBook;

  /// No description provided for @p2TemplateDecision.
  ///
  /// In en, this message translates to:
  /// **'Decision'**
  String get p2TemplateDecision;

  /// No description provided for @p2TemplateWeeklyReview.
  ///
  /// In en, this message translates to:
  /// **'Weekly review'**
  String get p2TemplateWeeklyReview;

  /// No description provided for @p2TemplateBlank.
  ///
  /// In en, this message translates to:
  /// **'Blank'**
  String get p2TemplateBlank;

  /// No description provided for @p2MarkdownPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get p2MarkdownPreview;

  /// No description provided for @p2MarkdownEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get p2MarkdownEdit;

  /// No description provided for @p2SearchAllTypes.
  ///
  /// In en, this message translates to:
  /// **'All types'**
  String get p2SearchAllTypes;

  /// No description provided for @p2SearchRanked.
  ///
  /// In en, this message translates to:
  /// **'Best matches'**
  String get p2SearchRanked;

  /// No description provided for @p2TypeFinance.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get p2TypeFinance;

  /// No description provided for @p2TypeEvent.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get p2TypeEvent;

  /// No description provided for @p2TypeAttachment.
  ///
  /// In en, this message translates to:
  /// **'Attachment'**
  String get p2TypeAttachment;

  /// No description provided for @p2TypeInteraction.
  ///
  /// In en, this message translates to:
  /// **'Interaction'**
  String get p2TypeInteraction;

  /// No description provided for @p2Orphans.
  ///
  /// In en, this message translates to:
  /// **'Orphans'**
  String get p2Orphans;

  /// No description provided for @p2OrphanProjectsNoNext.
  ///
  /// In en, this message translates to:
  /// **'Projects without a next action'**
  String get p2OrphanProjectsNoNext;

  /// No description provided for @p2OrphanGoalsNoProject.
  ///
  /// In en, this message translates to:
  /// **'Goals without project/habit'**
  String get p2OrphanGoalsNoProject;

  /// No description provided for @p2OrphanHabitsNoGoal.
  ///
  /// In en, this message translates to:
  /// **'Habits without a goal'**
  String get p2OrphanHabitsNoGoal;

  /// No description provided for @p2OrphanPeopleStale.
  ///
  /// In en, this message translates to:
  /// **'People with no recent contact'**
  String get p2OrphanPeopleStale;

  /// No description provided for @p2OrphanNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing orphaned. Clean.'**
  String get p2OrphanNone;

  /// No description provided for @p2MoneySpent.
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get p2MoneySpent;

  /// No description provided for @p2MoneyBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get p2MoneyBudget;

  /// No description provided for @p2MoneyRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get p2MoneyRemaining;

  /// No description provided for @p2MoveFailed.
  ///
  /// In en, this message translates to:
  /// **'Move failed — card restored'**
  String get p2MoveFailed;

  /// No description provided for @p2Moved.
  ///
  /// In en, this message translates to:
  /// **'Moved'**
  String get p2Moved;

  /// No description provided for @p2Stage.
  ///
  /// In en, this message translates to:
  /// **'Stage'**
  String get p2Stage;

  /// No description provided for @p3Gantt.
  ///
  /// In en, this message translates to:
  /// **'Gantt'**
  String get p3Gantt;

  /// No description provided for @p3GanttSub.
  ///
  /// In en, this message translates to:
  /// **'Projects, goals and tasks on a Jalali timeline. Drag a bar to shift it.'**
  String get p3GanttSub;

  /// No description provided for @p3Hourly.
  ///
  /// In en, this message translates to:
  /// **'Hourly calendar'**
  String get p3Hourly;

  /// No description provided for @p3HourlySub.
  ///
  /// In en, this message translates to:
  /// **'Drag blocks to time-block your day. Capacity guard included.'**
  String get p3HourlySub;

  /// No description provided for @p3Day.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get p3Day;

  /// No description provided for @p3Week.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get p3Week;

  /// No description provided for @p3Today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get p3Today;

  /// No description provided for @p3Prev.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get p3Prev;

  /// No description provided for @p3Next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get p3Next;

  /// No description provided for @p3CriticalPath.
  ///
  /// In en, this message translates to:
  /// **'Critical path'**
  String get p3CriticalPath;

  /// No description provided for @p3Dependency.
  ///
  /// In en, this message translates to:
  /// **'Dependency'**
  String get p3Dependency;

  /// No description provided for @p3ShiftDependentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Shift dependents too?'**
  String get p3ShiftDependentsTitle;

  /// No description provided for @p3ShiftDependentsBody.
  ///
  /// In en, this message translates to:
  /// **'{count} dependent item(s) would move by {days} day(s) to keep dependencies valid.'**
  String p3ShiftDependentsBody(String count, String days);

  /// No description provided for @p3ShiftAll.
  ///
  /// In en, this message translates to:
  /// **'Shift all'**
  String get p3ShiftAll;

  /// No description provided for @p3ShiftOnly.
  ///
  /// In en, this message translates to:
  /// **'Shift only this'**
  String get p3ShiftOnly;

  /// No description provided for @p3Moved.
  ///
  /// In en, this message translates to:
  /// **'Moved'**
  String get p3Moved;

  /// No description provided for @p3MoveFailed.
  ///
  /// In en, this message translates to:
  /// **'Move failed — restored'**
  String get p3MoveFailed;

  /// No description provided for @p3Capacity.
  ///
  /// In en, this message translates to:
  /// **'Capacity'**
  String get p3Capacity;

  /// No description provided for @p3CapacityOf.
  ///
  /// In en, this message translates to:
  /// **'{used} of {total}'**
  String p3CapacityOf(String used, String total);

  /// No description provided for @p3OverCapacity.
  ///
  /// In en, this message translates to:
  /// **'Over capacity'**
  String get p3OverCapacity;

  /// No description provided for @p3GoalTree.
  ///
  /// In en, this message translates to:
  /// **'Goal tree'**
  String get p3GoalTree;

  /// No description provided for @p3GoalTreeSub.
  ///
  /// In en, this message translates to:
  /// **'Life → year → Jalali season → key results → projects and habits.'**
  String get p3GoalTreeSub;

  /// No description provided for @p3Confidence.
  ///
  /// In en, this message translates to:
  /// **'Confidence'**
  String get p3Confidence;

  /// No description provided for @p3ConfidenceTrend.
  ///
  /// In en, this message translates to:
  /// **'Confidence trend'**
  String get p3ConfidenceTrend;

  /// No description provided for @p3OnTrack.
  ///
  /// In en, this message translates to:
  /// **'On track'**
  String get p3OnTrack;

  /// No description provided for @p3AtRisk.
  ///
  /// In en, this message translates to:
  /// **'At risk'**
  String get p3AtRisk;

  /// No description provided for @p3OffTrack.
  ///
  /// In en, this message translates to:
  /// **'Off track'**
  String get p3OffTrack;

  /// No description provided for @p3LocalGraph.
  ///
  /// In en, this message translates to:
  /// **'Local graph'**
  String get p3LocalGraph;

  /// No description provided for @p3GraphDepth.
  ///
  /// In en, this message translates to:
  /// **'Depth 2 · module colours'**
  String get p3GraphDepth;

  /// No description provided for @p3GraphEmpty.
  ///
  /// In en, this message translates to:
  /// **'No linked entities yet'**
  String get p3GraphEmpty;

  /// No description provided for @p3DailyPage.
  ///
  /// In en, this message translates to:
  /// **'Daily page'**
  String get p3DailyPage;

  /// No description provided for @p3DailySub.
  ///
  /// In en, this message translates to:
  /// **'Today assembled automatically — blocks, habits, journal, spending, people.'**
  String get p3DailySub;

  /// No description provided for @p3Blocks.
  ///
  /// In en, this message translates to:
  /// **'Time blocks'**
  String get p3Blocks;

  /// No description provided for @p3Habits.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get p3Habits;

  /// No description provided for @p3Journal.
  ///
  /// In en, this message translates to:
  /// **'Journal'**
  String get p3Journal;

  /// No description provided for @p3Spending.
  ///
  /// In en, this message translates to:
  /// **'Spending'**
  String get p3Spending;

  /// No description provided for @p3PeopleTouched.
  ///
  /// In en, this message translates to:
  /// **'People touched'**
  String get p3PeopleTouched;

  /// No description provided for @p3JournalHint.
  ///
  /// In en, this message translates to:
  /// **'Write freely about today…'**
  String get p3JournalHint;

  /// No description provided for @p3Save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get p3Save;

  /// No description provided for @p3Saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get p3Saved;

  /// No description provided for @p3SaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Save failed'**
  String get p3SaveFailed;

  /// No description provided for @p3AreaBalance.
  ///
  /// In en, this message translates to:
  /// **'Area balance'**
  String get p3AreaBalance;

  /// No description provided for @p3AreaBalanceSub.
  ///
  /// In en, this message translates to:
  /// **'Which life area was neglected this Jalali month?'**
  String get p3AreaBalanceSub;

  /// No description provided for @p3Neglected.
  ///
  /// In en, this message translates to:
  /// **'Neglected'**
  String get p3Neglected;

  /// No description provided for @p3Rolled.
  ///
  /// In en, this message translates to:
  /// **'Rolled ×{count}'**
  String p3Rolled(String count);

  /// No description provided for @p3WeeklyCycle.
  ///
  /// In en, this message translates to:
  /// **'Weekly cycle'**
  String get p3WeeklyCycle;

  /// No description provided for @p3Ritual.
  ///
  /// In en, this message translates to:
  /// **'Daily ritual'**
  String get p3Ritual;

  /// No description provided for @p3Morning.
  ///
  /// In en, this message translates to:
  /// **'Morning ritual'**
  String get p3Morning;

  /// No description provided for @p3Evening.
  ///
  /// In en, this message translates to:
  /// **'Evening shutdown'**
  String get p3Evening;

  /// No description provided for @p3MorningSub.
  ///
  /// In en, this message translates to:
  /// **'Select, estimate, block, check capacity.'**
  String get p3MorningSub;

  /// No description provided for @p3EveningSub.
  ///
  /// In en, this message translates to:
  /// **'Review, roll over, close the day.'**
  String get p3EveningSub;

  /// No description provided for @p3StepSelect.
  ///
  /// In en, this message translates to:
  /// **'1 · Select'**
  String get p3StepSelect;

  /// No description provided for @p3StepEstimate.
  ///
  /// In en, this message translates to:
  /// **'2 · Estimate'**
  String get p3StepEstimate;

  /// No description provided for @p3StepBlock.
  ///
  /// In en, this message translates to:
  /// **'3 · Block'**
  String get p3StepBlock;

  /// No description provided for @p3StepCapacity.
  ///
  /// In en, this message translates to:
  /// **'4 · Capacity'**
  String get p3StepCapacity;

  /// No description provided for @p3EstimateMin.
  ///
  /// In en, this message translates to:
  /// **'Estimate (min)'**
  String get p3EstimateMin;

  /// No description provided for @p3BlockAt.
  ///
  /// In en, this message translates to:
  /// **'Block at'**
  String get p3BlockAt;

  /// No description provided for @p3FinishRitual.
  ///
  /// In en, this message translates to:
  /// **'Finish ritual'**
  String get p3FinishRitual;

  /// No description provided for @p3RitualDone.
  ///
  /// In en, this message translates to:
  /// **'Ritual saved'**
  String get p3RitualDone;

  /// No description provided for @p3DoneToday.
  ///
  /// In en, this message translates to:
  /// **'Done today'**
  String get p3DoneToday;

  /// No description provided for @p3RollOver.
  ///
  /// In en, this message translates to:
  /// **'Roll to tomorrow'**
  String get p3RollOver;

  /// No description provided for @p3Energy.
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get p3Energy;

  /// No description provided for @p3ShutdownNote.
  ///
  /// In en, this message translates to:
  /// **'Shutdown note'**
  String get p3ShutdownNote;

  /// No description provided for @p3ScheduleProposal.
  ///
  /// In en, this message translates to:
  /// **'Auto-schedule proposal'**
  String get p3ScheduleProposal;

  /// No description provided for @p3ScheduleSub.
  ///
  /// In en, this message translates to:
  /// **'Proposed blocks in allowed windows — accept or reject each one.'**
  String get p3ScheduleSub;

  /// No description provided for @p3Accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get p3Accept;

  /// No description provided for @p3Reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get p3Reject;

  /// No description provided for @p3Accepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get p3Accepted;

  /// No description provided for @p3Rejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get p3Rejected;

  /// No description provided for @p3OvercommitTitle.
  ///
  /// In en, this message translates to:
  /// **'Overcommitted'**
  String get p3OvercommitTitle;

  /// No description provided for @p3OvercommitBody.
  ///
  /// In en, this message translates to:
  /// **'This plan needs {needed} but only {available} is free. Move or drop something?'**
  String p3OvercommitBody(String needed, String available);

  /// No description provided for @p3DeadlineAtRisk.
  ///
  /// In en, this message translates to:
  /// **'Deadline at risk'**
  String get p3DeadlineAtRisk;

  /// No description provided for @p3KeepAnyway.
  ///
  /// In en, this message translates to:
  /// **'Keep anyway'**
  String get p3KeepAnyway;

  /// No description provided for @p3TrimPlan.
  ///
  /// In en, this message translates to:
  /// **'Trim plan'**
  String get p3TrimPlan;

  /// No description provided for @p3Workload.
  ///
  /// In en, this message translates to:
  /// **'Workload'**
  String get p3Workload;

  /// No description provided for @p3WorkloadSub.
  ///
  /// In en, this message translates to:
  /// **'Estimated hours against daily and weekly capacity. Red means over.'**
  String get p3WorkloadSub;

  /// No description provided for @p3RecurringTasks.
  ///
  /// In en, this message translates to:
  /// **'Recurring tasks'**
  String get p3RecurringTasks;

  /// No description provided for @p3Recurrence.
  ///
  /// In en, this message translates to:
  /// **'Recurrence'**
  String get p3Recurrence;

  /// No description provided for @p3Occurrence.
  ///
  /// In en, this message translates to:
  /// **'Occurrence'**
  String get p3Occurrence;

  /// No description provided for @p3OccPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get p3OccPending;

  /// No description provided for @p3OccDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get p3OccDone;

  /// No description provided for @p3OccSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get p3OccSkipped;

  /// No description provided for @p3OccMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get p3OccMissed;

  /// No description provided for @p3Skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get p3Skip;

  /// No description provided for @p3ProjectHealth.
  ///
  /// In en, this message translates to:
  /// **'Project health'**
  String get p3ProjectHealth;

  /// No description provided for @p3HealthGood.
  ///
  /// In en, this message translates to:
  /// **'Healthy'**
  String get p3HealthGood;

  /// No description provided for @p3HealthWatch.
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get p3HealthWatch;

  /// No description provided for @p3HealthBad.
  ///
  /// In en, this message translates to:
  /// **'At risk'**
  String get p3HealthBad;

  /// No description provided for @p3HealthNote.
  ///
  /// In en, this message translates to:
  /// **'Health note'**
  String get p3HealthNote;

  /// No description provided for @p3Roadmap.
  ///
  /// In en, this message translates to:
  /// **'Roadmap'**
  String get p3Roadmap;

  /// No description provided for @p3StandingKpi.
  ///
  /// In en, this message translates to:
  /// **'Standing KPIs'**
  String get p3StandingKpi;

  /// No description provided for @p3StandingKpiSub.
  ///
  /// In en, this message translates to:
  /// **'Area metrics that never finish — separate from change goals.'**
  String get p3StandingKpiSub;

  /// No description provided for @p3AddKpi.
  ///
  /// In en, this message translates to:
  /// **'Add KPI'**
  String get p3AddKpi;

  /// No description provided for @p3KpiName.
  ///
  /// In en, this message translates to:
  /// **'KPI name'**
  String get p3KpiName;

  /// No description provided for @p3KpiValue.
  ///
  /// In en, this message translates to:
  /// **'Current value'**
  String get p3KpiValue;

  /// No description provided for @p3KpiTarget.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get p3KpiTarget;

  /// No description provided for @p3KrCheckin.
  ///
  /// In en, this message translates to:
  /// **'KR check-in'**
  String get p3KrCheckin;

  /// No description provided for @p3CheckIn.
  ///
  /// In en, this message translates to:
  /// **'Check in'**
  String get p3CheckIn;

  /// No description provided for @p3NewValue.
  ///
  /// In en, this message translates to:
  /// **'New value'**
  String get p3NewValue;

  /// No description provided for @p3PersonEvents.
  ///
  /// In en, this message translates to:
  /// **'Person events'**
  String get p3PersonEvents;

  /// No description provided for @p3Birthday.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get p3Birthday;

  /// No description provided for @p3AddEvent.
  ///
  /// In en, this message translates to:
  /// **'Add event'**
  String get p3AddEvent;

  /// No description provided for @p3EventTitle.
  ///
  /// In en, this message translates to:
  /// **'Event title'**
  String get p3EventTitle;

  /// No description provided for @p3ContactGroups.
  ///
  /// In en, this message translates to:
  /// **'Contact groups'**
  String get p3ContactGroups;

  /// No description provided for @p3PeopleNetwork.
  ///
  /// In en, this message translates to:
  /// **'People network'**
  String get p3PeopleNetwork;

  /// No description provided for @p3AddGroup.
  ///
  /// In en, this message translates to:
  /// **'Add group'**
  String get p3AddGroup;

  /// No description provided for @p3GroupName.
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get p3GroupName;

  /// No description provided for @p3Members.
  ///
  /// In en, this message translates to:
  /// **'{count} members'**
  String p3Members(String count);

  /// No description provided for @p3Unassigned.
  ///
  /// In en, this message translates to:
  /// **'Unassigned Rial'**
  String get p3Unassigned;

  /// No description provided for @p3UnassignedSub.
  ///
  /// In en, this message translates to:
  /// **'Zero-based: give every rial a job.'**
  String get p3UnassignedSub;

  /// No description provided for @p3Allocate.
  ///
  /// In en, this message translates to:
  /// **'Allocate'**
  String get p3Allocate;

  /// No description provided for @p3AmountRial.
  ///
  /// In en, this message translates to:
  /// **'Amount (IRR)'**
  String get p3AmountRial;

  /// No description provided for @p3Envelopes.
  ///
  /// In en, this message translates to:
  /// **'Envelope goals'**
  String get p3Envelopes;

  /// No description provided for @p3EnvelopesSub.
  ///
  /// In en, this message translates to:
  /// **'Refill, save-by-date and debt payoff — monthly share computed for you.'**
  String get p3EnvelopesSub;

  /// No description provided for @p3MonthlyShare.
  ///
  /// In en, this message translates to:
  /// **'Monthly share'**
  String get p3MonthlyShare;

  /// No description provided for @p3TargetDate.
  ///
  /// In en, this message translates to:
  /// **'Target date'**
  String get p3TargetDate;

  /// No description provided for @p3FundedOf.
  ///
  /// In en, this message translates to:
  /// **'{funded} of {target}'**
  String p3FundedOf(String funded, String target);

  /// No description provided for @p3SinkingFunds.
  ///
  /// In en, this message translates to:
  /// **'Sinking funds'**
  String get p3SinkingFunds;

  /// No description provided for @p3SinkingSub.
  ///
  /// In en, this message translates to:
  /// **'Irregular costs — insurance, travel, Nowruz — saved monthly.'**
  String get p3SinkingSub;

  /// No description provided for @p3AddEnvelope.
  ///
  /// In en, this message translates to:
  /// **'Add envelope'**
  String get p3AddEnvelope;

  /// No description provided for @p3EnvelopeName.
  ///
  /// In en, this message translates to:
  /// **'Envelope name'**
  String get p3EnvelopeName;

  /// No description provided for @p3KindRefill.
  ///
  /// In en, this message translates to:
  /// **'Refill'**
  String get p3KindRefill;

  /// No description provided for @p3KindSaveBy.
  ///
  /// In en, this message translates to:
  /// **'Save by date'**
  String get p3KindSaveBy;

  /// No description provided for @p3KindDebt.
  ///
  /// In en, this message translates to:
  /// **'Debt payoff'**
  String get p3KindDebt;

  /// No description provided for @p3KindSinking.
  ///
  /// In en, this message translates to:
  /// **'Sinking fund'**
  String get p3KindSinking;

  /// No description provided for @p3OverspendCover.
  ///
  /// In en, this message translates to:
  /// **'Cover overspend'**
  String get p3OverspendCover;

  /// No description provided for @p3CoverFrom.
  ///
  /// In en, this message translates to:
  /// **'Cover from'**
  String get p3CoverFrom;

  /// No description provided for @p3CoverBody.
  ///
  /// In en, this message translates to:
  /// **'Move {amount} from {source} to cover {target}? No shame — just a trade-off.'**
  String p3CoverBody(String amount, String source, String target);

  /// No description provided for @p3Cover.
  ///
  /// In en, this message translates to:
  /// **'Cover'**
  String get p3Cover;

  /// No description provided for @p3Overspent.
  ///
  /// In en, this message translates to:
  /// **'Overspent'**
  String get p3Overspent;

  /// No description provided for @p3ConvertNote.
  ///
  /// In en, this message translates to:
  /// **'Convert note'**
  String get p3ConvertNote;

  /// No description provided for @p3ConvertTask.
  ///
  /// In en, this message translates to:
  /// **'To task'**
  String get p3ConvertTask;

  /// No description provided for @p3ConvertProject.
  ///
  /// In en, this message translates to:
  /// **'To project'**
  String get p3ConvertProject;

  /// No description provided for @p3ConvertPerson.
  ///
  /// In en, this message translates to:
  /// **'To person'**
  String get p3ConvertPerson;

  /// No description provided for @p3ConvertExpense.
  ///
  /// In en, this message translates to:
  /// **'To expense'**
  String get p3ConvertExpense;

  /// No description provided for @p3Converted.
  ///
  /// In en, this message translates to:
  /// **'Converted'**
  String get p3Converted;

  /// No description provided for @p3CaptureBarHint.
  ///
  /// In en, this message translates to:
  /// **'Capture anything… task, note, expense, person'**
  String get p3CaptureBarHint;

  /// No description provided for @p3Capture.
  ///
  /// In en, this message translates to:
  /// **'Capture'**
  String get p3Capture;

  /// No description provided for @p3Captured.
  ///
  /// In en, this message translates to:
  /// **'Captured to inbox'**
  String get p3Captured;

  /// No description provided for @p3InboxTriage.
  ///
  /// In en, this message translates to:
  /// **'Inbox triage'**
  String get p3InboxTriage;

  /// No description provided for @p3TriageSub.
  ///
  /// In en, this message translates to:
  /// **'Classify captures — suggestions included.'**
  String get p3TriageSub;

  /// No description provided for @p3Suggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested: {kind}'**
  String p3Suggested(String kind);

  /// No description provided for @p3KindTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get p3KindTask;

  /// No description provided for @p3KindNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get p3KindNote;

  /// No description provided for @p3KindExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get p3KindExpense;

  /// No description provided for @p3KindPerson.
  ///
  /// In en, this message translates to:
  /// **'Person'**
  String get p3KindPerson;

  /// No description provided for @p3KindProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get p3KindProject;

  /// No description provided for @p3KindEvent.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get p3KindEvent;

  /// No description provided for @p3Dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get p3Dismiss;

  /// No description provided for @p3InboxEmpty.
  ///
  /// In en, this message translates to:
  /// **'Inbox zero. Everything classified.'**
  String get p3InboxEmpty;

  /// No description provided for @p3Empty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get p3Empty;

  /// No description provided for @p3Retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get p3Retry;

  /// No description provided for @p3Loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get p3Loading;

  /// No description provided for @p3NavDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily page'**
  String get p3NavDaily;

  /// No description provided for @p3NavRitual.
  ///
  /// In en, this message translates to:
  /// **'Ritual'**
  String get p3NavRitual;

  /// No description provided for @p3NavSchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get p3NavSchedule;

  /// No description provided for @p3NavWorkload.
  ///
  /// In en, this message translates to:
  /// **'Workload'**
  String get p3NavWorkload;

  /// No description provided for @p3NavCapture.
  ///
  /// In en, this message translates to:
  /// **'Capture inbox'**
  String get p3NavCapture;

  /// No description provided for @p3Free.
  ///
  /// In en, this message translates to:
  /// **'free'**
  String get p3Free;

  /// No description provided for @p3Planned.
  ///
  /// In en, this message translates to:
  /// **'planned'**
  String get p3Planned;

  /// No description provided for @p3HoursShort.
  ///
  /// In en, this message translates to:
  /// **'{hours}h'**
  String p3HoursShort(String hours);

  /// No description provided for @p4NavCanvas.
  ///
  /// In en, this message translates to:
  /// **'Canvas boards'**
  String get p4NavCanvas;

  /// No description provided for @p4NavAutomation.
  ///
  /// In en, this message translates to:
  /// **'Automation'**
  String get p4NavAutomation;

  /// No description provided for @p4NavEstimateBias.
  ///
  /// In en, this message translates to:
  /// **'Estimate bias'**
  String get p4NavEstimateBias;

  /// No description provided for @p4NavNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notification center'**
  String get p4NavNotifications;

  /// No description provided for @p4NavFinanceFlow.
  ///
  /// In en, this message translates to:
  /// **'Money flow'**
  String get p4NavFinanceFlow;

  /// No description provided for @p4Canvas.
  ///
  /// In en, this message translates to:
  /// **'Canvas boards'**
  String get p4Canvas;

  /// No description provided for @p4CanvasSub.
  ///
  /// In en, this message translates to:
  /// **'Live entity cards on a spatial board. Drag cards, draw labeled edges, convert edges to real links.'**
  String get p4CanvasSub;

  /// No description provided for @p4NewBoard.
  ///
  /// In en, this message translates to:
  /// **'New board'**
  String get p4NewBoard;

  /// No description provided for @p4BoardTitle.
  ///
  /// In en, this message translates to:
  /// **'Board title'**
  String get p4BoardTitle;

  /// No description provided for @p4BoardKind.
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get p4BoardKind;

  /// No description provided for @p4KindStrategy.
  ///
  /// In en, this message translates to:
  /// **'Strategy map'**
  String get p4KindStrategy;

  /// No description provided for @p4KindArchitecture.
  ///
  /// In en, this message translates to:
  /// **'Architecture'**
  String get p4KindArchitecture;

  /// No description provided for @p4KindLifeAreas.
  ///
  /// In en, this message translates to:
  /// **'Life areas'**
  String get p4KindLifeAreas;

  /// No description provided for @p4KindFree.
  ///
  /// In en, this message translates to:
  /// **'Freeform'**
  String get p4KindFree;

  /// No description provided for @p4MigrationTemplate.
  ///
  /// In en, this message translates to:
  /// **'Germany migration strategy map'**
  String get p4MigrationTemplate;

  /// No description provided for @p4MigrationTemplateSub.
  ///
  /// In en, this message translates to:
  /// **'anabin → resume → apply → interview, as live cards you can rearrange.'**
  String get p4MigrationTemplateSub;

  /// No description provided for @p4UseTemplate.
  ///
  /// In en, this message translates to:
  /// **'Create from template'**
  String get p4UseTemplate;

  /// No description provided for @p4BoardsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No boards yet. Create one or start from the migration strategy map.'**
  String get p4BoardsEmpty;

  /// No description provided for @p4Cards.
  ///
  /// In en, this message translates to:
  /// **'cards'**
  String get p4Cards;

  /// No description provided for @p4Edges.
  ///
  /// In en, this message translates to:
  /// **'edges'**
  String get p4Edges;

  /// No description provided for @p4AddCard.
  ///
  /// In en, this message translates to:
  /// **'Add card'**
  String get p4AddCard;

  /// No description provided for @p4AddEdge.
  ///
  /// In en, this message translates to:
  /// **'Add edge'**
  String get p4AddEdge;

  /// No description provided for @p4EdgeFrom.
  ///
  /// In en, this message translates to:
  /// **'From card'**
  String get p4EdgeFrom;

  /// No description provided for @p4EdgeTo.
  ///
  /// In en, this message translates to:
  /// **'To card'**
  String get p4EdgeTo;

  /// No description provided for @p4EdgeLabel.
  ///
  /// In en, this message translates to:
  /// **'Label (e.g. blocks)'**
  String get p4EdgeLabel;

  /// No description provided for @p4ConvertEdgeTitle.
  ///
  /// In en, this message translates to:
  /// **'Convert edge to a real link?'**
  String get p4ConvertEdgeTitle;

  /// No description provided for @p4ConvertEdgeBody.
  ///
  /// In en, this message translates to:
  /// **'This edge connects {from} → {to}. Save it also as a typed relation so both detail pages show it?'**
  String p4ConvertEdgeBody(String from, String to);

  /// No description provided for @p4ConvertEdge.
  ///
  /// In en, this message translates to:
  /// **'Convert to real link'**
  String get p4ConvertEdge;

  /// No description provided for @p4KeepEdgeOnly.
  ///
  /// In en, this message translates to:
  /// **'Keep as board edge only'**
  String get p4KeepEdgeOnly;

  /// No description provided for @p4EdgeConverted.
  ///
  /// In en, this message translates to:
  /// **'Edge converted to a real link'**
  String get p4EdgeConverted;

  /// No description provided for @p4EdgeSaved.
  ///
  /// In en, this message translates to:
  /// **'Edge saved on the board'**
  String get p4EdgeSaved;

  /// No description provided for @p4CardMoved.
  ///
  /// In en, this message translates to:
  /// **'Card position saved'**
  String get p4CardMoved;

  /// No description provided for @p4SaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Try again.'**
  String get p4SaveFailed;

  /// No description provided for @p4DeleteBoard.
  ///
  /// In en, this message translates to:
  /// **'Delete board'**
  String get p4DeleteBoard;

  /// No description provided for @p4RemoveCard.
  ///
  /// In en, this message translates to:
  /// **'Remove card'**
  String get p4RemoveCard;

  /// No description provided for @p4OpenEntity.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get p4OpenEntity;

  /// No description provided for @p4ZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get p4ZoomIn;

  /// No description provided for @p4ZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get p4ZoomOut;

  /// No description provided for @p4ZoomReset.
  ///
  /// In en, this message translates to:
  /// **'Reset view'**
  String get p4ZoomReset;

  /// No description provided for @p4PanHint.
  ///
  /// In en, this message translates to:
  /// **'Drag empty space to pan · scroll or pinch to zoom · drag a card to move it'**
  String get p4PanHint;

  /// No description provided for @p4PickEntity.
  ///
  /// In en, this message translates to:
  /// **'Pick an entity for the new card'**
  String get p4PickEntity;

  /// No description provided for @p4LiveCard.
  ///
  /// In en, this message translates to:
  /// **'live'**
  String get p4LiveCard;

  /// No description provided for @p4BoardNotFound.
  ///
  /// In en, this message translates to:
  /// **'Board not found'**
  String get p4BoardNotFound;

  /// No description provided for @p4EstimateBias.
  ///
  /// In en, this message translates to:
  /// **'Estimate bias'**
  String get p4EstimateBias;

  /// No description provided for @p4EstimateBiasSub.
  ///
  /// In en, this message translates to:
  /// **'How far your estimates drift from reality, per project and tag. The pad is applied in the ritual and schedule proposal.'**
  String get p4EstimateBiasSub;

  /// No description provided for @p4BiasOverall.
  ///
  /// In en, this message translates to:
  /// **'Overall bias'**
  String get p4BiasOverall;

  /// No description provided for @p4BiasSamples.
  ///
  /// In en, this message translates to:
  /// **'{count} finished tasks'**
  String p4BiasSamples(String count);

  /// No description provided for @p4BiasPad.
  ///
  /// In en, this message translates to:
  /// **'Suggested pad'**
  String get p4BiasPad;

  /// No description provided for @p4BiasPadOf.
  ///
  /// In en, this message translates to:
  /// **'pad {percent} on estimates'**
  String p4BiasPadOf(String percent);

  /// No description provided for @p4BiasByProject.
  ///
  /// In en, this message translates to:
  /// **'By project'**
  String get p4BiasByProject;

  /// No description provided for @p4BiasByTag.
  ///
  /// In en, this message translates to:
  /// **'By tag'**
  String get p4BiasByTag;

  /// No description provided for @p4BiasEmpty.
  ///
  /// In en, this message translates to:
  /// **'No finished tasks with both estimate and actual time yet.'**
  String get p4BiasEmpty;

  /// No description provided for @p4BiasUnder.
  ///
  /// In en, this message translates to:
  /// **'you underestimate'**
  String get p4BiasUnder;

  /// No description provided for @p4BiasOver.
  ///
  /// In en, this message translates to:
  /// **'you overestimate'**
  String get p4BiasOver;

  /// No description provided for @p4BiasAccurate.
  ///
  /// In en, this message translates to:
  /// **'estimates are accurate'**
  String get p4BiasAccurate;

  /// No description provided for @p4EstimatePadBanner.
  ///
  /// In en, this message translates to:
  /// **'Estimate pad: your finished work takes {percent} {direction} than estimated, so plan {padded} for a {estimate} estimate.'**
  String p4EstimatePadBanner(
      String percent, String direction, String padded, String estimate);

  /// No description provided for @p4DirectionMore.
  ///
  /// In en, this message translates to:
  /// **'more'**
  String get p4DirectionMore;

  /// No description provided for @p4DirectionLess.
  ///
  /// In en, this message translates to:
  /// **'less'**
  String get p4DirectionLess;

  /// No description provided for @p4PaddedEstimate.
  ///
  /// In en, this message translates to:
  /// **'with pad: {value}'**
  String p4PaddedEstimate(String value);

  /// No description provided for @p4HabitShrinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Shrink suggestion'**
  String get p4HabitShrinkTitle;

  /// No description provided for @p4HabitShrinkBody.
  ///
  /// In en, this message translates to:
  /// **'{habit} was missed {misses} times in a row. Shrink the target from {current} to {suggested} to rebuild the streak?'**
  String p4HabitShrinkBody(
      String habit, String misses, String current, String suggested);

  /// No description provided for @p4HabitShrinkAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept smaller target'**
  String get p4HabitShrinkAccept;

  /// No description provided for @p4HabitShrinkDismiss.
  ///
  /// In en, this message translates to:
  /// **'Keep current target'**
  String get p4HabitShrinkDismiss;

  /// No description provided for @p4HabitShrinkDone.
  ///
  /// In en, this message translates to:
  /// **'Target updated. Small and daily beats big and skipped.'**
  String get p4HabitShrinkDone;

  /// No description provided for @p4AgeOfMoney.
  ///
  /// In en, this message translates to:
  /// **'Age of Money'**
  String get p4AgeOfMoney;

  /// No description provided for @p4AgeOfMoneySub.
  ///
  /// In en, this message translates to:
  /// **'How old the rials you spend are. Older money = more buffer.'**
  String get p4AgeOfMoneySub;

  /// No description provided for @p4AgeDays.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String p4AgeDays(String days);

  /// No description provided for @p4AgeTrend.
  ///
  /// In en, this message translates to:
  /// **'Trend'**
  String get p4AgeTrend;

  /// No description provided for @p4Sankey.
  ///
  /// In en, this message translates to:
  /// **'Income → envelope → spend'**
  String get p4Sankey;

  /// No description provided for @p4SankeySub.
  ///
  /// In en, this message translates to:
  /// **'Where this period\'s rials flowed, by envelope and category.'**
  String get p4SankeySub;

  /// No description provided for @p4Treemap.
  ///
  /// In en, this message translates to:
  /// **'Spend treemap'**
  String get p4Treemap;

  /// No description provided for @p4TreemapSub.
  ///
  /// In en, this message translates to:
  /// **'Spending share per project and life area.'**
  String get p4TreemapSub;

  /// No description provided for @p4ByProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get p4ByProject;

  /// No description provided for @p4ByArea.
  ///
  /// In en, this message translates to:
  /// **'Area'**
  String get p4ByArea;

  /// No description provided for @p4FinanceFlow.
  ///
  /// In en, this message translates to:
  /// **'Money flow'**
  String get p4FinanceFlow;

  /// No description provided for @p4FinanceFlowSub.
  ///
  /// In en, this message translates to:
  /// **'Age of Money, Sankey flow and spend treemap in rials.'**
  String get p4FinanceFlowSub;

  /// No description provided for @p4FlowEmpty.
  ///
  /// In en, this message translates to:
  /// **'No income or spending in this period yet.'**
  String get p4FlowEmpty;

  /// No description provided for @p4UnassignedFlow.
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get p4UnassignedFlow;

  /// No description provided for @p4OtherSpend.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get p4OtherSpend;

  /// No description provided for @p4Rules.
  ///
  /// In en, this message translates to:
  /// **'Automation rules'**
  String get p4Rules;

  /// No description provided for @p4RulesSub.
  ///
  /// In en, this message translates to:
  /// **'Small default rules that close the loops between modules. Toggle, inspect the run log.'**
  String get p4RulesSub;

  /// No description provided for @p4RuleEnabled.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get p4RuleEnabled;

  /// No description provided for @p4RuleDisabled.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get p4RuleDisabled;

  /// No description provided for @p4RuleLastRun.
  ///
  /// In en, this message translates to:
  /// **'Last run {when}'**
  String p4RuleLastRun(String when);

  /// No description provided for @p4RuleNeverRun.
  ///
  /// In en, this message translates to:
  /// **'Never run yet'**
  String get p4RuleNeverRun;

  /// No description provided for @p4RuleRunLog.
  ///
  /// In en, this message translates to:
  /// **'Run log'**
  String get p4RuleRunLog;

  /// No description provided for @p4RuleRunNow.
  ///
  /// In en, this message translates to:
  /// **'Run now'**
  String get p4RuleRunNow;

  /// No description provided for @p4RuleRunsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No runs recorded yet.'**
  String get p4RuleRunsEmpty;

  /// No description provided for @p4RulesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No automation rules yet.'**
  String get p4RulesEmpty;

  /// No description provided for @p4RuleTrigger.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get p4RuleTrigger;

  /// No description provided for @p4RuleAction.
  ///
  /// In en, this message translates to:
  /// **'Then'**
  String get p4RuleAction;

  /// No description provided for @p4NotifCenter.
  ///
  /// In en, this message translates to:
  /// **'Notification center'**
  String get p4NotifCenter;

  /// No description provided for @p4NotifCenterSub.
  ///
  /// In en, this message translates to:
  /// **'Morning digest, grouped by kind, with quiet hours and direct actions.'**
  String get p4NotifCenterSub;

  /// No description provided for @p4DigestTitle.
  ///
  /// In en, this message translates to:
  /// **'Digest'**
  String get p4DigestTitle;

  /// No description provided for @p4DigestEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to digest. You are all caught up.'**
  String get p4DigestEmpty;

  /// No description provided for @p4DigestGroupCount.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String p4DigestGroupCount(String count);

  /// No description provided for @p4QuietWindow.
  ///
  /// In en, this message translates to:
  /// **'Quiet window'**
  String get p4QuietWindow;

  /// No description provided for @p4QuietWindowSub.
  ///
  /// In en, this message translates to:
  /// **'Notifications wait silently between these hours and arrive in the morning digest.'**
  String get p4QuietWindowSub;

  /// No description provided for @p4QuietFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get p4QuietFrom;

  /// No description provided for @p4QuietTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get p4QuietTo;

  /// No description provided for @p4QuietEnabled.
  ///
  /// In en, this message translates to:
  /// **'Quiet window on'**
  String get p4QuietEnabled;

  /// No description provided for @p4DigestTime.
  ///
  /// In en, this message translates to:
  /// **'Digest at'**
  String get p4DigestTime;

  /// No description provided for @p4NotifSettingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Notification settings saved'**
  String get p4NotifSettingsSaved;

  /// No description provided for @p4MarkRead.
  ///
  /// In en, this message translates to:
  /// **'Mark read'**
  String get p4MarkRead;

  /// No description provided for @p4OpenAction.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get p4OpenAction;

  /// No description provided for @p4Correlation.
  ///
  /// In en, this message translates to:
  /// **'Correlation'**
  String get p4Correlation;

  /// No description provided for @p4CorrelationSub.
  ///
  /// In en, this message translates to:
  /// **'What moves together in your daily summaries.'**
  String get p4CorrelationSub;

  /// No description provided for @p4CorrelationStrong.
  ///
  /// In en, this message translates to:
  /// **'strong'**
  String get p4CorrelationStrong;

  /// No description provided for @p4CorrelationModerate.
  ///
  /// In en, this message translates to:
  /// **'moderate'**
  String get p4CorrelationModerate;

  /// No description provided for @p4CorrelationWeak.
  ///
  /// In en, this message translates to:
  /// **'weak'**
  String get p4CorrelationWeak;

  /// No description provided for @p4CorrelationEmpty.
  ///
  /// In en, this message translates to:
  /// **'Not enough daily summaries yet to correlate.'**
  String get p4CorrelationEmpty;

  /// No description provided for @p4YearHeatmap.
  ///
  /// In en, this message translates to:
  /// **'Year heatmap'**
  String get p4YearHeatmap;

  /// No description provided for @p4YearHeatmapSub.
  ///
  /// In en, this message translates to:
  /// **'One cell per Jalali day: tasks, focus, habits and spend rolled into intensity.'**
  String get p4YearHeatmapSub;

  /// No description provided for @p4Adherence.
  ///
  /// In en, this message translates to:
  /// **'Weekly adherence'**
  String get p4Adherence;

  /// No description provided for @p4AdherenceSub.
  ///
  /// In en, this message translates to:
  /// **'Share of planned blocks you actually kept, per Jalali week. Not a raw task count.'**
  String get p4AdherenceSub;

  /// No description provided for @p4AdherenceScore.
  ///
  /// In en, this message translates to:
  /// **'{percent} kept'**
  String p4AdherenceScore(String percent);

  /// No description provided for @p4AdherenceShow.
  ///
  /// In en, this message translates to:
  /// **'Show adherence score'**
  String get p4AdherenceShow;

  /// No description provided for @p4AdherenceHidden.
  ///
  /// In en, this message translates to:
  /// **'Adherence score hidden. Turn it back on any time.'**
  String get p4AdherenceHidden;

  /// No description provided for @p4InsightsPhase4.
  ///
  /// In en, this message translates to:
  /// **'Canvas, automation & insight'**
  String get p4InsightsPhase4;

  /// No description provided for @p4Empty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get p4Empty;

  /// No description provided for @p4Retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get p4Retry;

  /// No description provided for @p4Loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get p4Loading;

  /// No description provided for @p4Saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get p4Saved;

  /// No description provided for @p4Create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get p4Create;

  /// No description provided for @p4Cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get p4Cancel;

  /// No description provided for @p5NavDayPlan.
  ///
  /// In en, this message translates to:
  /// **'Day plan'**
  String get p5NavDayPlan;

  /// No description provided for @p5NavWeeklyNarrative.
  ///
  /// In en, this message translates to:
  /// **'Weekly narrative'**
  String get p5NavWeeklyNarrative;

  /// No description provided for @p5NavApprovals.
  ///
  /// In en, this message translates to:
  /// **'Approvals'**
  String get p5NavApprovals;

  /// No description provided for @p5DayPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'AI day plan'**
  String get p5DayPlanTitle;

  /// No description provided for @p5DayPlanSub.
  ///
  /// In en, this message translates to:
  /// **'A rule-based proposal inside your awake window (08:00-01:00) and work hours. Nothing is scheduled until you accept blocks.'**
  String get p5DayPlanSub;

  /// No description provided for @p5Generate.
  ///
  /// In en, this message translates to:
  /// **'Generate proposal'**
  String get p5Generate;

  /// No description provided for @p5Regenerate.
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get p5Regenerate;

  /// No description provided for @p5AcceptSelected.
  ///
  /// In en, this message translates to:
  /// **'Accept selected blocks'**
  String get p5AcceptSelected;

  /// No description provided for @p5BlockAccept.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get p5BlockAccept;

  /// No description provided for @p5BlockReject.
  ///
  /// In en, this message translates to:
  /// **'Drop'**
  String get p5BlockReject;

  /// No description provided for @p5BlockTweak.
  ///
  /// In en, this message translates to:
  /// **'Tweak'**
  String get p5BlockTweak;

  /// No description provided for @p5BlockStart.
  ///
  /// In en, this message translates to:
  /// **'Start (HH:MM)'**
  String get p5BlockStart;

  /// No description provided for @p5BlockMinutes.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get p5BlockMinutes;

  /// No description provided for @p5DayPlanEmpty.
  ///
  /// In en, this message translates to:
  /// **'No proposal yet. Generate one for today; you can tweak, keep or drop every block before anything is created.'**
  String get p5DayPlanEmpty;

  /// No description provided for @p5DayPlanNoBlocks.
  ///
  /// In en, this message translates to:
  /// **'No blocks proposed for this day. Open tasks with estimates will appear here.'**
  String get p5DayPlanNoBlocks;

  /// No description provided for @p5Capacity.
  ///
  /// In en, this message translates to:
  /// **'{planned} of {capacity} planned'**
  String p5Capacity(String planned, String capacity);

  /// No description provided for @p5OverCapacity.
  ///
  /// In en, this message translates to:
  /// **'Over capacity - drop or shorten a block.'**
  String get p5OverCapacity;

  /// No description provided for @p5AcceptedDone.
  ///
  /// In en, this message translates to:
  /// **'{count} blocks created in your calendar.'**
  String p5AcceptedDone(String count);

  /// No description provided for @p5ModeLocal.
  ///
  /// In en, this message translates to:
  /// **'Local rule-based - no AI provider key configured'**
  String get p5ModeLocal;

  /// No description provided for @p5ModePending.
  ///
  /// In en, this message translates to:
  /// **'Provider pending: {reason}'**
  String p5ModePending(String reason);

  /// No description provided for @p5Reason.
  ///
  /// In en, this message translates to:
  /// **'Why'**
  String get p5Reason;

  /// No description provided for @p5Sources.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get p5Sources;

  /// No description provided for @p5WeeklyTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly review narrative'**
  String get p5WeeklyTitle;

  /// No description provided for @p5WeeklySub.
  ///
  /// In en, this message translates to:
  /// **'A narrative of your Jalali week from real tasks, habits, people and rials. Every claim links to its entity.'**
  String get p5WeeklySub;

  /// No description provided for @p5WeeklyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No narrative yet for this week.'**
  String get p5WeeklyEmpty;

  /// No description provided for @p5WeeklyRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh narrative'**
  String get p5WeeklyRefresh;

  /// No description provided for @p5SpentRial.
  ///
  /// In en, this message translates to:
  /// **'Spent this week: {amount}'**
  String p5SpentRial(String amount);

  /// No description provided for @p5TasksDone.
  ///
  /// In en, this message translates to:
  /// **'{count} tasks done'**
  String p5TasksDone(String count);

  /// No description provided for @p5ApprovalsTitle.
  ///
  /// In en, this message translates to:
  /// **'AI approvals'**
  String get p5ApprovalsTitle;

  /// No description provided for @p5ApprovalsSub.
  ///
  /// In en, this message translates to:
  /// **'Actions the assistant wants to run. Approving executes the action and shows its result here.'**
  String get p5ApprovalsSub;

  /// No description provided for @p5ApprovalsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No approvals waiting. Proposed actions will appear here before anything runs.'**
  String get p5ApprovalsEmpty;

  /// No description provided for @p5ApprovalResult.
  ///
  /// In en, this message translates to:
  /// **'Result: {result}'**
  String p5ApprovalResult(String result);

  /// No description provided for @p5ApprovalExecuted.
  ///
  /// In en, this message translates to:
  /// **'Executed'**
  String get p5ApprovalExecuted;

  /// No description provided for @p5ApprovalRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get p5ApprovalRejected;

  /// No description provided for @p5ApprovalPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get p5ApprovalPending;

  /// No description provided for @p5ChatCitations.
  ///
  /// In en, this message translates to:
  /// **'Cited entities'**
  String get p5ChatCitations;

  /// No description provided for @p5OpenEntity.
  ///
  /// In en, this message translates to:
  /// **'Open {title}'**
  String p5OpenEntity(String title);

  /// No description provided for @p5VoiceLinked.
  ///
  /// In en, this message translates to:
  /// **'Linked {type}: {title}'**
  String p5VoiceLinked(String type, String title);

  /// No description provided for @p5VoiceConfirmDone.
  ///
  /// In en, this message translates to:
  /// **'Created and linked: {title}'**
  String p5VoiceConfirmDone(String title);

  /// No description provided for @p5VoicePendingStt.
  ///
  /// In en, this message translates to:
  /// **'Transcription is pending - no speech-to-text provider is configured yet. Typed commands still work.'**
  String get p5VoicePendingStt;

  /// No description provided for @p6NavExport.
  ///
  /// In en, this message translates to:
  /// **'Export & sharing'**
  String get p6NavExport;

  /// No description provided for @p6ExportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export your data'**
  String get p6ExportTitle;

  /// No description provided for @p6ExportSub.
  ///
  /// In en, this message translates to:
  /// **'Download everything as JSON or CSV. The file is fetched with your signed-in session, never a public link.'**
  String get p6ExportSub;

  /// No description provided for @p6ExportJson.
  ///
  /// In en, this message translates to:
  /// **'Download JSON'**
  String get p6ExportJson;

  /// No description provided for @p6ExportCsv.
  ///
  /// In en, this message translates to:
  /// **'Download CSV'**
  String get p6ExportCsv;

  /// No description provided for @p6ExportDone.
  ///
  /// In en, this message translates to:
  /// **'Export saved ({size} bytes).'**
  String p6ExportDone(String size);

  /// No description provided for @p6ExportClientAssembled.
  ///
  /// In en, this message translates to:
  /// **'Assembled in the app from your modules (server export unavailable).'**
  String get p6ExportClientAssembled;

  /// No description provided for @p6ShareTitle.
  ///
  /// In en, this message translates to:
  /// **'Share this board (read-only)'**
  String get p6ShareTitle;

  /// No description provided for @p6ShareSub.
  ///
  /// In en, this message translates to:
  /// **'Anyone with the link can view this board. They cannot edit, and you can revoke the link any time.'**
  String get p6ShareSub;

  /// No description provided for @p6ShareCreate.
  ///
  /// In en, this message translates to:
  /// **'Create share link'**
  String get p6ShareCreate;

  /// No description provided for @p6ShareCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get p6ShareCopy;

  /// No description provided for @p6ShareCopied.
  ///
  /// In en, this message translates to:
  /// **'Share link copied'**
  String get p6ShareCopied;

  /// No description provided for @p6ShareRevoke.
  ///
  /// In en, this message translates to:
  /// **'Revoke'**
  String get p6ShareRevoke;

  /// No description provided for @p6ShareRevoked.
  ///
  /// In en, this message translates to:
  /// **'Share link revoked'**
  String get p6ShareRevoked;

  /// No description provided for @p6ShareEmpty.
  ///
  /// In en, this message translates to:
  /// **'No active share link for this board.'**
  String get p6ShareEmpty;

  /// No description provided for @p6ShareActive.
  ///
  /// In en, this message translates to:
  /// **'Active link'**
  String get p6ShareActive;

  /// No description provided for @p6SharedBoardTitle.
  ///
  /// In en, this message translates to:
  /// **'Shared board'**
  String get p6SharedBoardTitle;

  /// No description provided for @p6ReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Read-only'**
  String get p6ReadOnly;

  /// No description provided for @p6SharedEmpty.
  ///
  /// In en, this message translates to:
  /// **'This shared board has no cards yet.'**
  String get p6SharedEmpty;

  /// No description provided for @p6SharedEdges.
  ///
  /// In en, this message translates to:
  /// **'Connections'**
  String get p6SharedEdges;

  /// No description provided for @p6BackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup & hardening'**
  String get p6BackupTitle;

  /// No description provided for @p6BackupSub.
  ///
  /// In en, this message translates to:
  /// **'Backup status, session and security posture reported by the server.'**
  String get p6BackupSub;

  /// No description provided for @p6BackupLast.
  ///
  /// In en, this message translates to:
  /// **'Last backup: {when}'**
  String p6BackupLast(String when);

  /// No description provided for @p6BackupNever.
  ///
  /// In en, this message translates to:
  /// **'No backup recorded yet'**
  String get p6BackupNever;

  /// No description provided for @p6BackupStatus.
  ///
  /// In en, this message translates to:
  /// **'Status: {status}'**
  String p6BackupStatus(String status);

  /// No description provided for @p6BackupPending.
  ///
  /// In en, this message translates to:
  /// **'Backup status is not reported by the server yet - treat backups as not configured.'**
  String get p6BackupPending;

  /// No description provided for @p6SecuritySessions.
  ///
  /// In en, this message translates to:
  /// **'Active sessions: {count}'**
  String p6SecuritySessions(String count);

  /// No description provided for @p6SecurityRefreshCookie.
  ///
  /// In en, this message translates to:
  /// **'Refresh cookie: {value}'**
  String p6SecurityRefreshCookie(String value);

  /// No description provided for @p6SecurityTwoFactor.
  ///
  /// In en, this message translates to:
  /// **'Two-factor: {value}'**
  String p6SecurityTwoFactor(String value);

  /// No description provided for @p6SecurityUnknown.
  ///
  /// In en, this message translates to:
  /// **'not reported'**
  String get p6SecurityUnknown;

  /// No description provided for @p6ExportModules.
  ///
  /// In en, this message translates to:
  /// **'Includes tasks, projects, goals, habits, notes, people and finance (rials).'**
  String get p6ExportModules;

  /// No description provided for @areasNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Work, Health, Family…'**
  String get areasNameHint;

  /// No description provided for @areasIconLabel.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get areasIconLabel;

  /// No description provided for @areasOrderLabel.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get areasOrderLabel;

  /// No description provided for @areasOrderHint.
  ///
  /// In en, this message translates to:
  /// **'Lower numbers come first'**
  String get areasOrderHint;

  /// No description provided for @areasMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get areasMoveUp;

  /// No description provided for @areasMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get areasMoveDown;

  /// No description provided for @areasDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get areasDescriptionLabel;

  /// No description provided for @areasAddProject.
  ///
  /// In en, this message translates to:
  /// **'Add project'**
  String get areasAddProject;

  /// No description provided for @areasAddGoal.
  ///
  /// In en, this message translates to:
  /// **'Add goal'**
  String get areasAddGoal;

  /// No description provided for @areasAddTask.
  ///
  /// In en, this message translates to:
  /// **'Add task'**
  String get areasAddTask;

  /// No description provided for @areasAddHabit.
  ///
  /// In en, this message translates to:
  /// **'Add habit'**
  String get areasAddHabit;

  /// No description provided for @areasAddNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get areasAddNote;

  /// No description provided for @areasAddPerson.
  ///
  /// In en, this message translates to:
  /// **'Add person'**
  String get areasAddPerson;

  /// No description provided for @areasAddTransaction.
  ///
  /// In en, this message translates to:
  /// **'Add transaction'**
  String get areasAddTransaction;

  /// No description provided for @areasFinanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Money in this area'**
  String get areasFinanceTitle;

  /// No description provided for @areasIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get areasIncome;

  /// No description provided for @areasExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get areasExpense;

  /// No description provided for @areasBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get areasBalance;

  /// No description provided for @areasBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get areasBudget;

  /// No description provided for @areasAccounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get areasAccounts;

  /// No description provided for @areasTransactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get areasTransactions;

  /// No description provided for @areasBudgets.
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get areasBudgets;

  /// No description provided for @areasEnvelopes.
  ///
  /// In en, this message translates to:
  /// **'Envelopes'**
  String get areasEnvelopes;

  /// No description provided for @areasEvents.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get areasEvents;

  /// No description provided for @areaFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All areas'**
  String get areaFilterAll;

  /// No description provided for @areaFilterLabel.
  ///
  /// In en, this message translates to:
  /// **'Filter by area'**
  String get areaFilterLabel;

  /// No description provided for @areaCreateFirst.
  ///
  /// In en, this message translates to:
  /// **'Create your first area'**
  String get areaCreateFirst;

  /// No description provided for @hubTabOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get hubTabOverview;

  /// No description provided for @hubTabTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get hubTabTasks;

  /// No description provided for @hubTabMilestones.
  ///
  /// In en, this message translates to:
  /// **'Milestones & nodes'**
  String get hubTabMilestones;

  /// No description provided for @hubTabFinance.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get hubTabFinance;

  /// No description provided for @hubTabGoals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get hubTabGoals;

  /// No description provided for @hubTabPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get hubTabPeople;

  /// No description provided for @hubTabNotesFiles.
  ///
  /// In en, this message translates to:
  /// **'Notes & files'**
  String get hubTabNotesFiles;

  /// No description provided for @hubTabTimeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get hubTabTimeline;

  /// No description provided for @hubTabRelated.
  ///
  /// In en, this message translates to:
  /// **'Related'**
  String get hubTabRelated;

  /// No description provided for @hubHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get hubHealth;

  /// No description provided for @hubProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get hubProgress;

  /// No description provided for @hubBudgetVsActual.
  ///
  /// In en, this message translates to:
  /// **'Budget vs actual'**
  String get hubBudgetVsActual;

  /// No description provided for @hubSpent.
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get hubSpent;

  /// No description provided for @hubIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get hubIncome;

  /// No description provided for @hubNet.
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get hubNet;

  /// No description provided for @hubRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get hubRemaining;

  /// No description provided for @hubStartDate.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get hubStartDate;

  /// No description provided for @hubTargetDate.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get hubTargetDate;

  /// No description provided for @hubAddTask.
  ///
  /// In en, this message translates to:
  /// **'Add task'**
  String get hubAddTask;

  /// No description provided for @hubAddIncome.
  ///
  /// In en, this message translates to:
  /// **'Add income'**
  String get hubAddIncome;

  /// No description provided for @hubAddExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get hubAddExpense;

  /// No description provided for @hubAddBudget.
  ///
  /// In en, this message translates to:
  /// **'Add budget'**
  String get hubAddBudget;

  /// No description provided for @hubCreateGoal.
  ///
  /// In en, this message translates to:
  /// **'Create goal'**
  String get hubCreateGoal;

  /// No description provided for @hubLinkGoal.
  ///
  /// In en, this message translates to:
  /// **'Link goal'**
  String get hubLinkGoal;

  /// No description provided for @hubAddPerson.
  ///
  /// In en, this message translates to:
  /// **'Add person'**
  String get hubAddPerson;

  /// No description provided for @hubLinkPerson.
  ///
  /// In en, this message translates to:
  /// **'Link person'**
  String get hubLinkPerson;

  /// No description provided for @hubCreateNote.
  ///
  /// In en, this message translates to:
  /// **'Create note'**
  String get hubCreateNote;

  /// No description provided for @hubUploadFile.
  ///
  /// In en, this message translates to:
  /// **'Upload file'**
  String get hubUploadFile;

  /// No description provided for @hubRecentTransactions.
  ///
  /// In en, this message translates to:
  /// **'Recent transactions'**
  String get hubRecentTransactions;

  /// No description provided for @hubNoTransactions.
  ///
  /// In en, this message translates to:
  /// **'No transactions for this project yet.'**
  String get hubNoTransactions;

  /// No description provided for @hubTaskBoard.
  ///
  /// In en, this message translates to:
  /// **'Board'**
  String get hubTaskBoard;

  /// No description provided for @hubTaskList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get hubTaskList;

  /// No description provided for @hubNoteCreated.
  ///
  /// In en, this message translates to:
  /// **'Note created in this project'**
  String get hubNoteCreated;

  /// No description provided for @hubNoteTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Note title'**
  String get hubNoteTitleHint;

  /// No description provided for @hubLinkCreated.
  ///
  /// In en, this message translates to:
  /// **'Linked'**
  String get hubLinkCreated;

  /// No description provided for @hubQuickAdd.
  ///
  /// In en, this message translates to:
  /// **'Quick add'**
  String get hubQuickAdd;

  /// No description provided for @directAddTask.
  ///
  /// In en, this message translates to:
  /// **'Add task'**
  String get directAddTask;

  /// No description provided for @directAddNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get directAddNote;

  /// No description provided for @directAddTransaction.
  ///
  /// In en, this message translates to:
  /// **'Add transaction'**
  String get directAddTransaction;

  /// No description provided for @directAddProject.
  ///
  /// In en, this message translates to:
  /// **'Add project'**
  String get directAddProject;

  /// No description provided for @navMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get navMore;

  /// No description provided for @navGroupToday.
  ///
  /// In en, this message translates to:
  /// **'Today & plan'**
  String get navGroupToday;

  /// No description provided for @navGroupWork.
  ///
  /// In en, this message translates to:
  /// **'Projects & goals'**
  String get navGroupWork;

  /// No description provided for @navGroupLife.
  ///
  /// In en, this message translates to:
  /// **'Life'**
  String get navGroupLife;

  /// No description provided for @navGroupMoney.
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get navGroupMoney;

  /// No description provided for @navGroupTools.
  ///
  /// In en, this message translates to:
  /// **'Tools & insights'**
  String get navGroupTools;

  /// No description provided for @overviewOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overviewOverdue;

  /// No description provided for @overviewOnboardingTitle.
  ///
  /// In en, this message translates to:
  /// **'Start with your first area'**
  String get overviewOnboardingTitle;

  /// No description provided for @overviewOnboardingBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing is prefilled. Create an area for a part of life you manage, then add a project and a task inside it — everything else connects from there.'**
  String get overviewOnboardingBody;

  /// No description provided for @overviewOnboardingArea.
  ///
  /// In en, this message translates to:
  /// **'Create your first area'**
  String get overviewOnboardingArea;

  /// No description provided for @overviewOnboardingProject.
  ///
  /// In en, this message translates to:
  /// **'Create a project'**
  String get overviewOnboardingProject;

  /// No description provided for @overviewOnboardingTask.
  ///
  /// In en, this message translates to:
  /// **'Add a task'**
  String get overviewOnboardingTask;

  /// No description provided for @overviewNextActions.
  ///
  /// In en, this message translates to:
  /// **'Next actions'**
  String get overviewNextActions;

  /// No description provided for @searchShortcutHint.
  ///
  /// In en, this message translates to:
  /// **'Search (Ctrl/⌘ K)'**
  String get searchShortcutHint;

  /// No description provided for @quickCaptureShortcutHint.
  ///
  /// In en, this message translates to:
  /// **'Quick capture (Ctrl/⌘ J)'**
  String get quickCaptureShortcutHint;

  /// No description provided for @areasEnvelopeTarget.
  ///
  /// In en, this message translates to:
  /// **'Envelope target'**
  String get areasEnvelopeTarget;

  /// No description provided for @areasEnvelopeBalance.
  ///
  /// In en, this message translates to:
  /// **'Envelope balance'**
  String get areasEnvelopeBalance;

  /// No description provided for @hubTasksByStatus.
  ///
  /// In en, this message translates to:
  /// **'Tasks by status'**
  String get hubTasksByStatus;

  /// No description provided for @errorCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Error code: {code}'**
  String errorCodeLabel(String code);

  /// No description provided for @pageNotFound.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get pageNotFound;

  /// No description provided for @taskMarkDone.
  ///
  /// In en, this message translates to:
  /// **'Mark as done'**
  String get taskMarkDone;

  /// No description provided for @taskMarkNotDone.
  ///
  /// In en, this message translates to:
  /// **'Mark as not done'**
  String get taskMarkNotDone;

  /// No description provided for @tasksNew.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get tasksNew;

  /// No description provided for @tasksEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get tasksEdit;

  /// No description provided for @tasksCreate.
  ///
  /// In en, this message translates to:
  /// **'Create task'**
  String get tasksCreate;

  /// No description provided for @tasksDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete task?'**
  String get tasksDeleteTitle;

  /// No description provided for @tasksDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'“{title}” will be permanently deleted. This cannot be undone.'**
  String tasksDeleteBody(String title);

  /// No description provided for @tasksDeleted.
  ///
  /// In en, this message translates to:
  /// **'Task deleted'**
  String get tasksDeleted;

  /// No description provided for @tasksTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Title is required'**
  String get tasksTitleRequired;

  /// No description provided for @tasksEstimateLabel.
  ///
  /// In en, this message translates to:
  /// **'Estimate (minutes)'**
  String get tasksEstimateLabel;

  /// No description provided for @tasksEstimateHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 45'**
  String get tasksEstimateHint;

  /// No description provided for @tasksEstimateInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number of minutes, or leave it empty.'**
  String get tasksEstimateInvalid;

  /// No description provided for @tasksDueDate.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get tasksDueDate;

  /// No description provided for @tasksNoDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get tasksNoDate;

  /// No description provided for @tasksClearDate.
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get tasksClearDate;

  /// No description provided for @tasksLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get tasksLoadMore;

  /// No description provided for @tasksTotal.
  ///
  /// In en, this message translates to:
  /// **'{count} total'**
  String tasksTotal(int count);

  /// No description provided for @tasksDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Optional notes'**
  String get tasksDescriptionHint;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @daftarShab.
  ///
  /// In en, this message translates to:
  /// **'Daftar-e Shab'**
  String get daftarShab;

  /// No description provided for @todayIntentionHint.
  ///
  /// In en, this message translates to:
  /// **'What is today\'s intention?'**
  String get todayIntentionHint;

  /// No description provided for @todayPlanDay.
  ///
  /// In en, this message translates to:
  /// **'Plan the day'**
  String get todayPlanDay;

  /// No description provided for @todayDoneOf.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done'**
  String todayDoneOf(String done, String total);

  /// No description provided for @todayNextUp.
  ///
  /// In en, this message translates to:
  /// **'Next up'**
  String get todayNextUp;

  /// No description provided for @todayThreadTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s thread'**
  String get todayThreadTitle;

  /// No description provided for @palettePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Command, search, or ask…'**
  String get palettePlaceholder;

  /// No description provided for @paletteActions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get paletteActions;

  /// No description provided for @paletteGoTo.
  ///
  /// In en, this message translates to:
  /// **'Go to'**
  String get paletteGoTo;

  /// No description provided for @paletteCreateTask.
  ///
  /// In en, this message translates to:
  /// **'Create task'**
  String get paletteCreateTask;

  /// No description provided for @paletteCreateNote.
  ///
  /// In en, this message translates to:
  /// **'Create note'**
  String get paletteCreateNote;

  /// No description provided for @paletteAskAi.
  ///
  /// In en, this message translates to:
  /// **'Ask AI'**
  String get paletteAskAi;

  /// No description provided for @paletteFooter.
  ///
  /// In en, this message translates to:
  /// **'↑↓ select · Enter run · Esc close'**
  String get paletteFooter;

  /// No description provided for @shortcutsTitle.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get shortcutsTitle;

  /// No description provided for @areasConstellation.
  ///
  /// In en, this message translates to:
  /// **'Life constellation'**
  String get areasConstellation;

  /// No description provided for @projectNextAction.
  ///
  /// In en, this message translates to:
  /// **'Next action'**
  String get projectNextAction;

  /// No description provided for @financeMonthNet.
  ///
  /// In en, this message translates to:
  /// **'This month, net'**
  String get financeMonthNet;

  /// No description provided for @areaRoomPulse.
  ///
  /// In en, this message translates to:
  /// **'Area pulse'**
  String get areaRoomPulse;

  /// No description provided for @areaRoomShare.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of your life system'**
  String areaRoomShare(String percent);

  /// No description provided for @areaRoomCreated.
  ///
  /// In en, this message translates to:
  /// **'Created {date}'**
  String areaRoomCreated(String date);

  /// No description provided for @areaRoomNext.
  ///
  /// In en, this message translates to:
  /// **'Next action'**
  String get areaRoomNext;

  /// No description provided for @areaRoomAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get areaRoomAttention;

  /// No description provided for @areaRoomAllClear.
  ///
  /// In en, this message translates to:
  /// **'All clear — nothing needs attention here.'**
  String get areaRoomAllClear;

  /// No description provided for @areaRoomKpis.
  ///
  /// In en, this message translates to:
  /// **'This room at a glance'**
  String get areaRoomKpis;

  /// No description provided for @areaKpiProjects.
  ///
  /// In en, this message translates to:
  /// **'Active projects'**
  String get areaKpiProjects;

  /// No description provided for @areaKpiOpenTasks.
  ///
  /// In en, this message translates to:
  /// **'Open tasks'**
  String get areaKpiOpenTasks;

  /// No description provided for @areaKpiOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get areaKpiOverdue;

  /// No description provided for @areaKpiDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get areaKpiDueToday;

  /// No description provided for @areaKpiGoals.
  ///
  /// In en, this message translates to:
  /// **'Goal progress'**
  String get areaKpiGoals;

  /// No description provided for @areaKpiHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits today'**
  String get areaKpiHabits;

  /// No description provided for @areaKpiStreak.
  ///
  /// In en, this message translates to:
  /// **'Best streak'**
  String get areaKpiStreak;

  /// No description provided for @areaKpiMonthNet.
  ///
  /// In en, this message translates to:
  /// **'Net this Jalali month'**
  String get areaKpiMonthNet;

  /// No description provided for @areaKpiPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get areaKpiPeople;

  /// No description provided for @areaKpiNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get areaKpiNotes;

  /// No description provided for @areaKpiEvents.
  ///
  /// In en, this message translates to:
  /// **'Upcoming events'**
  String get areaKpiEvents;

  /// No description provided for @areaLensOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get areaLensOverview;

  /// No description provided for @areaLensWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get areaLensWork;

  /// No description provided for @areaLensMoney.
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get areaLensMoney;

  /// No description provided for @areaLensLife.
  ///
  /// In en, this message translates to:
  /// **'Life'**
  String get areaLensLife;

  /// No description provided for @areaLensTimeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get areaLensTimeline;

  /// No description provided for @areaChartActivity.
  ///
  /// In en, this message translates to:
  /// **'Activity — last 12 weeks'**
  String get areaChartActivity;

  /// No description provided for @areaChartFinance.
  ///
  /// In en, this message translates to:
  /// **'Money — last 6 Jalali months'**
  String get areaChartFinance;

  /// No description provided for @areaChartTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks completed per week'**
  String get areaChartTasks;

  /// No description provided for @areaChartDistribution.
  ///
  /// In en, this message translates to:
  /// **'What lives here'**
  String get areaChartDistribution;

  /// No description provided for @areaChartHeatmap.
  ///
  /// In en, this message translates to:
  /// **'Habit check-ins — 12 weeks'**
  String get areaChartHeatmap;

  /// No description provided for @areaPulseThriving.
  ///
  /// In en, this message translates to:
  /// **'Thriving'**
  String get areaPulseThriving;

  /// No description provided for @areaPulseSteady.
  ///
  /// In en, this message translates to:
  /// **'Steady'**
  String get areaPulseSteady;

  /// No description provided for @areaPulseStrained.
  ///
  /// In en, this message translates to:
  /// **'Strained'**
  String get areaPulseStrained;

  /// No description provided for @areaPulseCritical.
  ///
  /// In en, this message translates to:
  /// **'Critical'**
  String get areaPulseCritical;

  /// No description provided for @areaPulseNone.
  ///
  /// In en, this message translates to:
  /// **'No signal yet — add something to start the pulse.'**
  String get areaPulseNone;

  /// No description provided for @areaPulseTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get areaPulseTasks;

  /// No description provided for @areaPulseProjects.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get areaPulseProjects;

  /// No description provided for @areaPulseGoals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get areaPulseGoals;

  /// No description provided for @areaPulseHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get areaPulseHabits;

  /// No description provided for @areaPulseBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get areaPulseBudget;

  /// No description provided for @areaAttOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue task'**
  String get areaAttOverdue;

  /// No description provided for @areaAttDeadline.
  ///
  /// In en, this message translates to:
  /// **'Deadline soon'**
  String get areaAttDeadline;

  /// No description provided for @areaAttStalled.
  ///
  /// In en, this message translates to:
  /// **'Stalled project'**
  String get areaAttStalled;

  /// No description provided for @areaAttBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget pressure'**
  String get areaAttBudget;

  /// No description provided for @areaAttStaleContact.
  ///
  /// In en, this message translates to:
  /// **'Not contacted in a while'**
  String get areaAttStaleContact;

  /// No description provided for @areaAttKr.
  ///
  /// In en, this message translates to:
  /// **'Key result needs a check-in'**
  String get areaAttKr;

  /// No description provided for @areaAttDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get areaAttDueToday;

  /// No description provided for @areaDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String areaDaysAgo(String days);

  /// No description provided for @areaDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'in {days} days'**
  String areaDaysLeft(String days);

  /// No description provided for @areaEmptyProjects.
  ///
  /// In en, this message translates to:
  /// **'No projects here yet — create the first one in this room.'**
  String get areaEmptyProjects;

  /// No description provided for @areaEmptyGoals.
  ///
  /// In en, this message translates to:
  /// **'No goals here yet — set the first outcome for this room.'**
  String get areaEmptyGoals;

  /// No description provided for @areaEmptyTasks.
  ///
  /// In en, this message translates to:
  /// **'No open tasks — capture the next step.'**
  String get areaEmptyTasks;

  /// No description provided for @areaEmptyHabits.
  ///
  /// In en, this message translates to:
  /// **'No habits here yet — start one small daily check-in.'**
  String get areaEmptyHabits;

  /// No description provided for @areaEmptyPeople.
  ///
  /// In en, this message translates to:
  /// **'No people here yet — add who belongs to this room.'**
  String get areaEmptyPeople;

  /// No description provided for @areaEmptyNotes.
  ///
  /// In en, this message translates to:
  /// **'No notes here yet — write the first thought down.'**
  String get areaEmptyNotes;

  /// No description provided for @areaEmptyEvents.
  ///
  /// In en, this message translates to:
  /// **'Nothing scheduled in the next two weeks.'**
  String get areaEmptyEvents;

  /// No description provided for @areaEmptyFinance.
  ///
  /// In en, this message translates to:
  /// **'No money movement yet — record the first expense or income.'**
  String get areaEmptyFinance;

  /// No description provided for @areaEmptyTimeline.
  ///
  /// In en, this message translates to:
  /// **'No activity yet — everything you do here will appear.'**
  String get areaEmptyTimeline;

  /// No description provided for @areaMoneyRiver.
  ///
  /// In en, this message translates to:
  /// **'Money river'**
  String get areaMoneyRiver;

  /// No description provided for @areaBudgetPressure.
  ///
  /// In en, this message translates to:
  /// **'Budget used this month'**
  String get areaBudgetPressure;

  /// No description provided for @areaEnvelopeProgress.
  ///
  /// In en, this message translates to:
  /// **'Envelopes'**
  String get areaEnvelopeProgress;

  /// No description provided for @areaHabitDoneToday.
  ///
  /// In en, this message translates to:
  /// **'Done today'**
  String get areaHabitDoneToday;

  /// No description provided for @areaLastContact.
  ///
  /// In en, this message translates to:
  /// **'Last contact {date}'**
  String areaLastContact(String date);

  /// No description provided for @areaNeverContacted.
  ///
  /// In en, this message translates to:
  /// **'Never contacted'**
  String get areaNeverContacted;

  /// No description provided for @areaOpenPromises.
  ///
  /// In en, this message translates to:
  /// **'{count} open promises'**
  String areaOpenPromises(String count);

  /// No description provided for @areaStalledBadge.
  ///
  /// In en, this message translates to:
  /// **'Stalled {days}d'**
  String areaStalledBadge(String days);

  /// No description provided for @areaHealthOnTrack.
  ///
  /// In en, this message translates to:
  /// **'On track'**
  String get areaHealthOnTrack;

  /// No description provided for @areaHealthAtRisk.
  ///
  /// In en, this message translates to:
  /// **'At risk'**
  String get areaHealthAtRisk;

  /// No description provided for @areaHealthDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get areaHealthDone;

  /// No description provided for @areaTasksBoard.
  ///
  /// In en, this message translates to:
  /// **'Open tasks'**
  String get areaTasksBoard;

  /// No description provided for @areaCompleteTask.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get areaCompleteTask;

  /// No description provided for @areaArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive area'**
  String get areaArchive;

  /// No description provided for @areaUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Unarchive area'**
  String get areaUnarchive;

  /// No description provided for @areaIncomeMonth.
  ///
  /// In en, this message translates to:
  /// **'Income this month'**
  String get areaIncomeMonth;

  /// No description provided for @areaExpenseMonth.
  ///
  /// In en, this message translates to:
  /// **'Expense this month'**
  String get areaExpenseMonth;

  /// No description provided for @settingsTokensTitle.
  ///
  /// In en, this message translates to:
  /// **'Access tokens (MCP / API)'**
  String get settingsTokensTitle;

  /// No description provided for @settingsTokensHint.
  ///
  /// In en, this message translates to:
  /// **'Tokens let Muse and other MCP clients read or update your Personal OS. The secret is shown only once.'**
  String get settingsTokensHint;

  /// No description provided for @settingsTokensEmpty.
  ///
  /// In en, this message translates to:
  /// **'No access tokens yet.'**
  String get settingsTokensEmpty;

  /// No description provided for @settingsTokenCreate.
  ///
  /// In en, this message translates to:
  /// **'Create token'**
  String get settingsTokenCreate;

  /// No description provided for @settingsTokenName.
  ///
  /// In en, this message translates to:
  /// **'Token name'**
  String get settingsTokenName;

  /// No description provided for @settingsTokenNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Muse MCP'**
  String get settingsTokenNameHint;

  /// No description provided for @settingsTokenWrite.
  ///
  /// In en, this message translates to:
  /// **'Allow writing (create/update)'**
  String get settingsTokenWrite;

  /// No description provided for @settingsTokenExpiry.
  ///
  /// In en, this message translates to:
  /// **'Expiry'**
  String get settingsTokenExpiry;

  /// No description provided for @settingsTokenExpiry30.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get settingsTokenExpiry30;

  /// No description provided for @settingsTokenExpiry90.
  ///
  /// In en, this message translates to:
  /// **'90 days'**
  String get settingsTokenExpiry90;

  /// No description provided for @settingsTokenExpiry365.
  ///
  /// In en, this message translates to:
  /// **'1 year'**
  String get settingsTokenExpiry365;

  /// No description provided for @settingsTokenExpiryNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get settingsTokenExpiryNever;

  /// No description provided for @settingsTokenCreatedTitle.
  ///
  /// In en, this message translates to:
  /// **'Copy your token now'**
  String get settingsTokenCreatedTitle;

  /// No description provided for @settingsTokenCreatedBody.
  ///
  /// In en, this message translates to:
  /// **'This secret is shown only once and cannot be recovered. Paste it into the secure connection page, never into chat.'**
  String get settingsTokenCreatedBody;

  /// No description provided for @settingsTokenCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get settingsTokenCopy;

  /// No description provided for @settingsTokenCopied.
  ///
  /// In en, this message translates to:
  /// **'Token copied.'**
  String get settingsTokenCopied;

  /// No description provided for @settingsTokenRevoke.
  ///
  /// In en, this message translates to:
  /// **'Revoke'**
  String get settingsTokenRevoke;

  /// No description provided for @settingsTokenRevokeTitle.
  ///
  /// In en, this message translates to:
  /// **'Revoke this token?'**
  String get settingsTokenRevokeTitle;

  /// No description provided for @settingsTokenRevokeBody.
  ///
  /// In en, this message translates to:
  /// **'Clients using it will immediately lose access.'**
  String get settingsTokenRevokeBody;

  /// No description provided for @settingsTokenRevoked.
  ///
  /// In en, this message translates to:
  /// **'Token revoked.'**
  String get settingsTokenRevoked;

  /// No description provided for @settingsTokenReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Read only'**
  String get settingsTokenReadOnly;

  /// No description provided for @settingsTokenReadWrite.
  ///
  /// In en, this message translates to:
  /// **'Read + write'**
  String get settingsTokenReadWrite;

  /// No description provided for @settingsTokenLastUsed.
  ///
  /// In en, this message translates to:
  /// **'Last used'**
  String get settingsTokenLastUsed;

  /// No description provided for @settingsTokenNeverUsed.
  ///
  /// In en, this message translates to:
  /// **'Never used'**
  String get settingsTokenNeverUsed;

  /// No description provided for @settingsTokenExpires.
  ///
  /// In en, this message translates to:
  /// **'Expires'**
  String get settingsTokenExpires;

  /// No description provided for @settingsTokenInactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get settingsTokenInactive;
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
      'that was used.');
}
