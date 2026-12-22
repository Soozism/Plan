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
  /// **'Some overview widgets are waiting on backend endpoints that aren\'t implemented yet.'**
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
  /// **'Conversations, streaming answers and tool approvals.'**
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
  /// **'Record audio, transcribe it and run interpreted commands.'**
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
  /// **'Live summaries from Planner, Finance, Habits and Goals.'**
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
