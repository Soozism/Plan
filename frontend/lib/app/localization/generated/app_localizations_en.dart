// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Personal OS';

  @override
  String get navOverview => 'Overview';

  @override
  String get navPlanner => 'Planner';

  @override
  String get navMyDay => 'My Day';

  @override
  String get navCalendar => 'Calendar';

  @override
  String get navTasks => 'Tasks';

  @override
  String get navInbox => 'Inbox';

  @override
  String get navProjects => 'Projects';

  @override
  String get navPeople => 'People';

  @override
  String get navFinance => 'Finance';

  @override
  String get navAi => 'AI Assistant';

  @override
  String get navInsights => 'Insights & Reports';

  @override
  String get navSettings => 'Settings';

  @override
  String get searchPlaceholder => 'Search everything…';

  @override
  String get quickCapture => 'Quick capture';

  @override
  String get notifications => 'Notifications';

  @override
  String get accountMenu => 'Account';

  @override
  String get signOut => 'Sign out';

  @override
  String get expandSidebar => 'Expand sidebar';

  @override
  String get collapseSidebar => 'Collapse sidebar';

  @override
  String get openNavigation => 'Open navigation';

  @override
  String get loginTitle => 'Welcome back';

  @override
  String get loginSubtitle => 'Sign in to your Personal OS.';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get signIn => 'Sign in';

  @override
  String get signingIn => 'Signing in…';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get noAccount => 'New here?';

  @override
  String get createAccount => 'Create an account';

  @override
  String get registerTitle => 'Create your account';

  @override
  String get registerSubtitle => 'One owner, one workspace.';

  @override
  String get firstNameLabel => 'First name';

  @override
  String get lastNameLabel => 'Last name';

  @override
  String get confirmPasswordLabel => 'Confirm password';

  @override
  String get registerCta => 'Create account';

  @override
  String get haveAccount => 'Already have an account?';

  @override
  String get signInInstead => 'Sign in';

  @override
  String get registerCheckEmailTitle => 'Check your email';

  @override
  String registerCheckEmailBody(String email) {
    return 'We sent a verification link to $email. Open it, then sign in.';
  }

  @override
  String get verifyEmailTitle => 'Verifying your email';

  @override
  String get verifyEmailSuccess =>
      'Your email is verified. You can sign in now.';

  @override
  String get verifyEmailFailed =>
      'This verification link is invalid or has expired.';

  @override
  String get resetPasswordTitle => 'Reset your password';

  @override
  String get resetPasswordSubtitle =>
      'Enter your email and we will send a reset link.';

  @override
  String get sendResetLink => 'Send reset link';

  @override
  String get resetSent => 'If that email exists, a reset link is on its way.';

  @override
  String get newPasswordLabel => 'New password';

  @override
  String get resetPasswordCta => 'Set new password';

  @override
  String get passwordResetDone =>
      'Password updated. Sign in with your new password.';

  @override
  String get backToSignIn => 'Back to sign in';

  @override
  String get retry => 'Retry';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get close => 'Close';

  @override
  String get loading => 'Loading…';

  @override
  String get comingSoon => 'This module is not wired up yet in this build.';

  @override
  String get backToOverview => 'Back to overview';

  @override
  String get errorNetworkUnavailable =>
      'You appear to be offline. Check your connection and try again.';

  @override
  String get errorTimeout => 'The server took too long to respond.';

  @override
  String get errorSessionExpired =>
      'Your session expired. Please sign in again.';

  @override
  String get errorUnauthorized => 'Please sign in to continue.';

  @override
  String get errorForbidden => 'You don\'t have access to this.';

  @override
  String get errorNotFound => 'We couldn\'t find that.';

  @override
  String get errorValidationFailed => 'Please fix the highlighted fields.';

  @override
  String get errorConflict =>
      'That conflicts with the current state. Refresh and try again.';

  @override
  String get errorRateLimited =>
      'Too many attempts. Wait a moment and try again.';

  @override
  String get errorServer => 'Something went wrong on our side. Try again.';

  @override
  String get errorBusinessRule => 'That action isn\'t allowed.';

  @override
  String get errorBackendUnavailable =>
      'This feature isn\'t available on the server yet.';

  @override
  String get errorUnexpected => 'Something unexpected happened.';

  @override
  String get validationEmailRequired => 'Enter your email address.';

  @override
  String get validationEmailInvalid => 'Enter a valid email address.';

  @override
  String get validationPasswordRequired => 'Enter your password.';

  @override
  String get validationPasswordShort => 'Use at least 8 characters.';

  @override
  String get validationPasswordMismatch => 'Passwords don\'t match.';

  @override
  String get overviewTitle => 'Overview';

  @override
  String get overviewSubtitle => 'Your day at a glance.';

  @override
  String get overviewGreetingMorning => 'Good morning';

  @override
  String get overviewGreetingAfternoon => 'Good afternoon';

  @override
  String get overviewGreetingEvening => 'Good evening';

  @override
  String get overviewTodayTasks => 'Today\'s tasks';

  @override
  String get overviewUpcoming => 'Upcoming';

  @override
  String get overviewBackendNotice =>
      'Dashboard widgets load from the analytics aggregate.';

  @override
  String get overviewEmptyTitle => 'Nothing scheduled today';

  @override
  String get overviewEmptyBody =>
      'When you add tasks or events they will show up here.';

  @override
  String get delete => 'Delete';

  @override
  String get calendarNewEvent => 'New event';

  @override
  String get calendarNewBlock => 'New time block';

  @override
  String get calendarEditEvent => 'Edit event';

  @override
  String get calendarEditBlock => 'Edit time block';

  @override
  String get calendarDay => 'Day';

  @override
  String get calendarWeek => 'Week';

  @override
  String get calendarMonth => 'Month';

  @override
  String get calendarToday => 'Today';

  @override
  String get calendarPrev => 'Previous';

  @override
  String get calendarNext => 'Next';

  @override
  String get calendarNoItems => 'No items';

  @override
  String get calendarEvents => 'events';

  @override
  String get calendarBlocks => 'blocks';

  @override
  String get calendarTimeBlock => 'Time block';

  @override
  String get calendarAllDay => 'All day';

  @override
  String get calendarEventTitle => 'Title';

  @override
  String get calendarDescription => 'Description';

  @override
  String get calendarLocation => 'Location';

  @override
  String get calendarEventType => 'Event type';

  @override
  String get calendarStart => 'Start';

  @override
  String get calendarEnd => 'End';

  @override
  String get calendarPickTime => 'Pick date/time';

  @override
  String get calendarCreate => 'Create';

  @override
  String get calendarCompleted => 'Completed';

  @override
  String get calendarTaskId => 'Task ID (optional)';

  @override
  String get calendarTaskIdHint => 'Paste a task ID to link this block';

  @override
  String get calendarDeleteEventTitle => 'Delete event?';

  @override
  String calendarDeleteEventBody(String title) {
    return '\"$title\" will be permanently deleted.';
  }

  @override
  String get calendarDeleteBlockTitle => 'Delete time block?';

  @override
  String calendarDeleteBlockBody(String title) {
    return '\"$title\" will be permanently deleted.';
  }

  @override
  String get calendarEventDeleted => 'Event deleted';

  @override
  String get calendarBlockDeleted => 'Time block deleted';

  @override
  String get calendarEndAfterStart => 'End must be after start.';

  @override
  String get eventTypePersonal => 'Personal';

  @override
  String get eventTypeWork => 'Work';

  @override
  String get eventTypeMeeting => 'Meeting';

  @override
  String get eventTypeDeadline => 'Deadline';

  @override
  String get eventTypeReminder => 'Reminder';

  @override
  String get eventTypeBlocked => 'Blocked';

  @override
  String get eventTypeOther => 'Other';

  @override
  String get inboxSubtitle => 'Capture now, process later.';

  @override
  String get inboxNewTask => 'New inbox task';

  @override
  String get inboxEmptyTitle => 'Inbox is clear';

  @override
  String get inboxEmptyBody =>
      'Tasks captured as inbox will appear here for triage.';

  @override
  String get inboxMoveToTodo => 'To do';

  @override
  String get inboxMoveToInProgress => 'Start';

  @override
  String get inboxMoveToDone => 'Done';

  @override
  String get projectsSubtitle =>
      'Plan and track projects, nodes and milestones.';

  @override
  String get projectsNew => 'New project';

  @override
  String get projectsCreate => 'Create project';

  @override
  String get projectsSearchHint => 'Search projects…';

  @override
  String get projectsAllStatuses => 'All statuses';

  @override
  String get projectsEmptyTitle => 'No projects yet';

  @override
  String get projectsEmptyBody =>
      'Create your first project to break work into nodes and milestones.';

  @override
  String get projectsEmptyFilteredTitle => 'No projects match these filters';

  @override
  String get projectsEmptyFilteredBody => 'Try a different search or status.';

  @override
  String get projectsClearFilters => 'Clear filters';

  @override
  String get projectsDeleted => 'Project deleted';

  @override
  String get projectsDeleteTitle => 'Delete project?';

  @override
  String projectsDeleteBody(String title) {
    return '\"$title\" will be permanently deleted, along with its nodes and milestones.';
  }

  @override
  String get projectCreated => 'Project created';

  @override
  String get projectSaved => 'Project saved';

  @override
  String get projectEdit => 'Edit project';

  @override
  String get projectTitleLabel => 'Title';

  @override
  String get projectDescriptionLabel => 'Description';

  @override
  String get projectStatusLabel => 'Status';

  @override
  String get projectPriorityLabel => 'Priority';

  @override
  String get projectStartDate => 'Start date';

  @override
  String get projectTargetDate => 'Target date';

  @override
  String get projectNoDate => 'No date';

  @override
  String get projectClearDate => 'Clear date';

  @override
  String get projectCompleteAction => 'Mark complete';

  @override
  String get projectCancelAction => 'Cancel project';

  @override
  String get projectCompleteTitle => 'Complete project?';

  @override
  String projectCompleteBody(String title) {
    return '\"$title\" will be marked as completed.';
  }

  @override
  String get projectCancelTitle => 'Cancel project?';

  @override
  String projectCancelBody(String title) {
    return '\"$title\" will be marked as cancelled.';
  }

  @override
  String get projectCompleted => 'Project completed';

  @override
  String get projectCancelled => 'Project cancelled';

  @override
  String get projectBack => 'Back to projects';

  @override
  String get projectActions => 'Project actions';

  @override
  String get projectProgressTitle => 'Progress';

  @override
  String get projectOverallProgress => 'Overall progress';

  @override
  String projectProgressNodes(int done, int total) {
    return '$done of $total nodes done';
  }

  @override
  String projectProgressMilestones(int done, int total) {
    return '$done of $total milestones done';
  }

  @override
  String get projectNodesTitle => 'Nodes';

  @override
  String get projectMilestonesTitle => 'Milestones';

  @override
  String get projectAddNode => 'Add node';

  @override
  String get projectAddChildNode => 'Add child node';

  @override
  String get projectEditNode => 'Edit node';

  @override
  String get projectNodeNameLabel => 'Name';

  @override
  String get projectNodeDescriptionLabel => 'Description';

  @override
  String get projectNodeStageLabel => 'Stage';

  @override
  String get projectNodeDeleteTitle => 'Delete node?';

  @override
  String projectNodeDeleteBody(String name) {
    return '\"$name\" and its child nodes will be permanently deleted.';
  }

  @override
  String get projectNodeDeleted => 'Node deleted';

  @override
  String get projectNodeSaved => 'Node saved';

  @override
  String get projectNodeDeactivate => 'Deactivate';

  @override
  String get projectNodeActivate => 'Activate';

  @override
  String get projectNodeActions => 'Node actions';

  @override
  String projectNodeCount(int count) {
    return '$count nodes';
  }

  @override
  String projectMilestoneCount(int count) {
    return '$count milestones';
  }

  @override
  String get projectInactive => 'Inactive';

  @override
  String get projectExpand => 'Expand';

  @override
  String get projectCollapse => 'Collapse';

  @override
  String get projectNodesEmpty => 'No nodes yet';

  @override
  String get projectNodesEmptyBody =>
      'Add nodes to break the project into parts.';

  @override
  String get projectStatusIdea => 'Idea';

  @override
  String get projectStatusResearch => 'Research';

  @override
  String get projectStatusPlanning => 'Planning';

  @override
  String get projectStatusInProgress => 'In progress';

  @override
  String get projectStatusTesting => 'Testing';

  @override
  String get projectStatusCompleted => 'Completed';

  @override
  String get projectStatusOnHold => 'On hold';

  @override
  String get projectStatusCancelled => 'Cancelled';

  @override
  String get projectPriorityLow => 'Low';

  @override
  String get projectPriorityMedium => 'Medium';

  @override
  String get projectPriorityHigh => 'High';

  @override
  String get projectPriorityUrgent => 'Urgent';

  @override
  String get milestoneStatusNotStarted => 'Not started';

  @override
  String get milestoneStatusInProgress => 'In progress';

  @override
  String get milestoneStatusCompleted => 'Completed';

  @override
  String get milestoneStatusOverdue => 'Overdue';

  @override
  String get milestoneStatusCancelled => 'Cancelled';

  @override
  String get workflowStageBacklog => 'Backlog';

  @override
  String get workflowStageTodo => 'To do';

  @override
  String get workflowStageInProgress => 'In progress';

  @override
  String get workflowStageReview => 'Review';

  @override
  String get workflowStageDone => 'Done';

  @override
  String get projectAddMilestone => 'Add milestone';

  @override
  String get projectEditMilestone => 'Edit milestone';

  @override
  String get projectMilestoneTitleLabel => 'Title';

  @override
  String get projectMilestoneDueLabel => 'Due date';

  @override
  String get projectMilestoneStatusLabel => 'Status';

  @override
  String get projectMilestoneDeleteTitle => 'Delete milestone?';

  @override
  String projectMilestoneDeleteBody(String title) {
    return '\"$title\" will be permanently deleted.';
  }

  @override
  String get projectMilestoneDeleted => 'Milestone deleted';

  @override
  String get projectMilestoneSaved => 'Milestone saved';

  @override
  String get projectMilestoneCompleted => 'Milestone completed';

  @override
  String get projectMilestoneCancelled => 'Milestone cancelled';

  @override
  String get projectMilestoneCompleteAction => 'Mark complete';

  @override
  String get projectMilestoneCancelAction => 'Cancel milestone';

  @override
  String get projectMilestoneActions => 'Milestone actions';

  @override
  String get projectMilestonesEmpty => 'No milestones yet';

  @override
  String get projectMilestonesEmptyBody =>
      'Add checkpoints with due dates to track the project.';

  @override
  String get peopleSubtitle =>
      'Contacts, groups, availability and interaction history.';

  @override
  String get peopleNew => 'New contact';

  @override
  String get peopleCreate => 'Create contact';

  @override
  String get peopleEdit => 'Edit contact';

  @override
  String get peopleSearchHint => 'Search contacts';

  @override
  String get peopleFilterTooltip => 'Filter contacts';

  @override
  String get peopleFilterAll => 'All contacts';

  @override
  String get peopleFilterFavorites => 'Favorites';

  @override
  String get peopleFilterArchived => 'Archived';

  @override
  String get peopleClearFilters => 'Clear filters';

  @override
  String get peopleUnnamed => 'Unnamed contact';

  @override
  String get peopleActions => 'Contact actions';

  @override
  String get peopleArchiveAction => 'Archive';

  @override
  String get peopleUnarchiveAction => 'Unarchive';

  @override
  String get peopleArchivedBadge => 'Archived';

  @override
  String get peopleArchivedToast => 'Contact archived';

  @override
  String get peopleUnarchivedToast => 'Contact unarchived';

  @override
  String get peopleDeleted => 'Contact deleted';

  @override
  String get peopleCreated => 'Contact created';

  @override
  String get peopleSaved => 'Contact saved';

  @override
  String get peopleDeleteTitle => 'Delete contact?';

  @override
  String peopleDeleteBody(String name) {
    return 'Delete $name and all of their history? This cannot be undone.';
  }

  @override
  String get peopleFirstNameLabel => 'First name';

  @override
  String get peopleLastNameLabel => 'Last name';

  @override
  String get peopleEmailLabel => 'Email';

  @override
  String get peoplePhoneLabel => 'Phone';

  @override
  String get peopleAddressLabel => 'Address';

  @override
  String get peopleBirthdayLabel => 'Birthday';

  @override
  String get peopleTimezoneLabel => 'Timezone';

  @override
  String get peopleRelationshipLabel => 'Relationship';

  @override
  String get peopleDescriptionLabel => 'Description';

  @override
  String get peopleNotesLabel => 'Notes';

  @override
  String get peopleFavoriteLabel => 'Favorite';

  @override
  String get peopleFirstNameRequired => 'First name is required';

  @override
  String get peopleLastNameRequired => 'Last name is required';

  @override
  String get peopleFavoriteTooltip => 'Add to favorites';

  @override
  String get peopleUnfavoriteTooltip => 'Remove from favorites';

  @override
  String get peopleBack => 'Back to people';

  @override
  String get peopleOverviewTitle => 'Overview';

  @override
  String get peopleOverviewEmptyTitle => 'No details yet';

  @override
  String get peopleOverviewEmptyBody =>
      'Edit this contact to add contact details and notes.';

  @override
  String get peopleEmptyTitle => 'No contacts yet';

  @override
  String get peopleEmptyBody =>
      'Add people you interact with to track context, events and follow-ups.';

  @override
  String get peopleEmptyFilteredTitle => 'No matching contacts';

  @override
  String get peopleEmptyFilteredBody => 'Try a different search or filter.';

  @override
  String get peopleInteractionsTitle => 'Interactions';

  @override
  String get peopleInteractionsEmpty => 'No interactions yet';

  @override
  String get peopleInteractionsEmptyBody =>
      'Log calls, meetings and notes to build a history.';

  @override
  String get peopleAddInteraction => 'Add interaction';

  @override
  String get peopleEditInteraction => 'Edit interaction';

  @override
  String get peopleInteractionTitleLabel => 'Title';

  @override
  String get peopleInteractionTitleRequired => 'Title is required';

  @override
  String get peopleInteractionTypeLabel => 'Interaction type';

  @override
  String get peopleInteractionFollowUpLabel => 'Follow-up date';

  @override
  String get peopleInteractionFollowUpNotesLabel => 'Follow-up notes';

  @override
  String get peopleInteractionOccurredLabel => 'Occurred';

  @override
  String get peopleInteractionFollowUpDue => 'Follow-up due';

  @override
  String peopleInteractionFollowUpOn(String date) {
    return 'Follow-up $date';
  }

  @override
  String get peopleInteractionAdded => 'Interaction added';

  @override
  String get peopleInteractionSaved => 'Interaction saved';

  @override
  String get peopleInteractionDeleted => 'Interaction deleted';

  @override
  String get peopleInteractionDeleteTitle => 'Delete interaction?';

  @override
  String peopleInteractionDeleteBody(String title) {
    return 'Delete \"$title\"? This cannot be undone.';
  }

  @override
  String get peopleInteractionTypeCall => 'Call';

  @override
  String get peopleInteractionTypeMeeting => 'Meeting';

  @override
  String get peopleInteractionTypeMessage => 'Message';

  @override
  String get peopleInteractionTypeNote => 'Note';

  @override
  String get peopleInteractionTypeFollowUp => 'Follow-up';

  @override
  String get peopleInteractionTypeOther => 'Other';

  @override
  String get peopleEventsTitle => 'Events';

  @override
  String get peopleEventsEmpty => 'No events yet';

  @override
  String get peopleEventsEmptyBody =>
      'Add important dates and meetings for this contact.';

  @override
  String get peopleAddEvent => 'Add event';

  @override
  String get peopleEventTitleLabel => 'Title';

  @override
  String get peopleEventTitleRequired => 'Title is required';

  @override
  String get peopleEventTypeLabel => 'Event type';

  @override
  String get peopleEventStartLabel => 'Starts';

  @override
  String get peopleEventEndLabel => 'Ends';

  @override
  String get peopleEventEndAfterStart => 'End must be after start';

  @override
  String get peopleEventLocationLabel => 'Location';

  @override
  String get peopleEventAllDay => 'All day';

  @override
  String get peopleEventAdded => 'Event added';

  @override
  String get peopleEventDeleted => 'Event deleted';

  @override
  String get peopleEventDeleteTitle => 'Delete event?';

  @override
  String peopleEventDeleteBody(String title) {
    return 'Delete \"$title\"? This cannot be undone.';
  }

  @override
  String get peopleEventTypeMeeting => 'Meeting';

  @override
  String get peopleEventTypeAppointment => 'Appointment';

  @override
  String get peopleEventTypeWorkSchedule => 'Work schedule';

  @override
  String get peopleEventTypePersonalEvent => 'Personal event';

  @override
  String get peopleEventTypeHoliday => 'Holiday';

  @override
  String get peopleEventTypeOther => 'Other';

  @override
  String get peopleAvailabilityTitle => 'Availability';

  @override
  String get peopleAvailabilityEmpty => 'No availability rules';

  @override
  String get peopleAvailabilityEmptyBody =>
      'Add weekly free or busy slots for this contact.';

  @override
  String get peopleAddAvailabilityRule => 'Add availability rule';

  @override
  String get peopleAvailabilityWeekdayLabel => 'Weekday';

  @override
  String get peopleAvailabilityStartLabel => 'Start time';

  @override
  String get peopleAvailabilityEndLabel => 'End time';

  @override
  String get peopleAvailabilityStartBeforeEnd =>
      'Start time must be before end time';

  @override
  String get peopleAvailabilityTypeLabel => 'Availability';

  @override
  String get peopleAvailabilitySourceLabel => 'Source';

  @override
  String peopleAvailabilityValidFrom(String date) {
    return 'Valid from $date';
  }

  @override
  String peopleAvailabilityValidUntil(String date) {
    return 'Valid until $date';
  }

  @override
  String get peopleAvailabilityRuleAdded => 'Availability rule added';

  @override
  String get peopleAvailabilityRuleDeleted => 'Availability rule deleted';

  @override
  String get peopleAvailabilityDeleteTitle => 'Delete availability rule?';

  @override
  String get peopleAvailabilityDeleteBody =>
      'Delete this weekly availability rule?';

  @override
  String get peopleAvailabilityFree => 'Free';

  @override
  String get peopleAvailabilityBusy => 'Busy';

  @override
  String get peopleAvailabilityUnknown => 'Unknown';

  @override
  String get peopleSourceConfirmed => 'Confirmed';

  @override
  String get peopleSourceEstimated => 'Estimated';

  @override
  String get peopleSourceAssumed => 'Assumed';

  @override
  String get peopleWeekdayMonday => 'Monday';

  @override
  String get peopleWeekdayTuesday => 'Tuesday';

  @override
  String get peopleWeekdayWednesday => 'Wednesday';

  @override
  String get peopleWeekdayThursday => 'Thursday';

  @override
  String get peopleWeekdayFriday => 'Friday';

  @override
  String get peopleWeekdaySaturday => 'Saturday';

  @override
  String get peopleWeekdaySunday => 'Sunday';

  @override
  String get peopleNoDate => 'No date';

  @override
  String get peopleClearDate => 'Clear date';

  @override
  String get peopleRelationshipFamily => 'Family';

  @override
  String get peopleRelationshipFriend => 'Friend';

  @override
  String get peopleRelationshipColleague => 'Colleague';

  @override
  String get peopleRelationshipClient => 'Client';

  @override
  String get peopleRelationshipVendor => 'Vendor';

  @override
  String get peopleRelationshipOther => 'Other';

  @override
  String get financeSubtitle => 'Accounts, transactions, budgets and reports';

  @override
  String get financeTabOverview => 'Overview';

  @override
  String get financeTabAccounts => 'Accounts';

  @override
  String get financeTabTransactions => 'Transactions';

  @override
  String get financeTabBudgets => 'Budgets';

  @override
  String get financeTabReports => 'Reports';

  @override
  String get financeAddTransaction => 'Add transaction';

  @override
  String get financeNewAccount => 'New account';

  @override
  String get financeNewBudget => 'New budget';

  @override
  String get financeNetWorthTitle => 'Net worth';

  @override
  String get financeTotalAssets => 'Total assets';

  @override
  String get financeTotalLiabilities => 'Total liabilities';

  @override
  String get financeNetWorth => 'Net worth';

  @override
  String financeAsOf(String date) {
    return 'As of $date';
  }

  @override
  String get financeCashFlowSummary => 'Cash flow this period';

  @override
  String get financeTotalIncome => 'Total income';

  @override
  String get financeTotalExpenses => 'Total expenses';

  @override
  String get financeNetCashFlow => 'Net cash flow';

  @override
  String get financeSpendingByCategory => 'Spending by category';

  @override
  String get financeSpendingByCategoryTitle => 'Spending by category';

  @override
  String get financeRecentTransactions => 'Recent transactions';

  @override
  String get financeViewAll => 'View all';

  @override
  String get financeNoTransactions => 'No transactions yet';

  @override
  String get financeNoTransactionsBody =>
      'Add your first transaction to see it here.';

  @override
  String get financeNoSpending => 'No spending data';

  @override
  String get financeNoSpendingBody =>
      'No spending was recorded for this range.';

  @override
  String get financeNoAccounts => 'No accounts yet';

  @override
  String get financeNoAccountsBody =>
      'Create your first account to track balances.';

  @override
  String get financeNoBudgets => 'No budgets yet';

  @override
  String get financeNoBudgetsBody =>
      'Create your first budget to track spending limits.';

  @override
  String financeDateRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String financePercentValue(String value) {
    return '$value%';
  }

  @override
  String get financeUnknown => '—';

  @override
  String get financeAccountName => 'Account name';

  @override
  String get financeAccountType => 'Account type';

  @override
  String get financeCurrencyCode => 'Currency code';

  @override
  String get financeInitialBalance => 'Initial balance';

  @override
  String get financeInstitution => 'Institution';

  @override
  String get financeDescription => 'Description';

  @override
  String get financeFunctionalBalance => 'Functional balance';

  @override
  String get financeAccountCreated => 'Account created';

  @override
  String get financeAccountSaved => 'Account saved';

  @override
  String get financeAccountDeleted => 'Account deleted';

  @override
  String get financeDeleteAccountTitle => 'Delete account?';

  @override
  String financeDeleteAccountBody(String name) {
    return 'Delete \"$name\"? This cannot be undone.';
  }

  @override
  String get financeAccountTypeChecking => 'Checking';

  @override
  String get financeAccountTypeSavings => 'Savings';

  @override
  String get financeAccountTypeCreditCard => 'Credit card';

  @override
  String get financeAccountTypeInvestment => 'Investment';

  @override
  String get financeAccountTypeLoan => 'Loan';

  @override
  String get financeAccountTypeCash => 'Cash';

  @override
  String get financeAccountTypeCrypto => 'Crypto';

  @override
  String get financeAccountTypeOther => 'Other';

  @override
  String get financeInactive => 'Inactive';

  @override
  String get financeEditAccount => 'Edit account';

  @override
  String get financeTransactionType => 'Transaction type';

  @override
  String get financeAllTypes => 'All types';

  @override
  String get financeTypeIncome => 'Income';

  @override
  String get financeTypeExpense => 'Expense';

  @override
  String get financeTypeTransfer => 'Transfer';

  @override
  String get financeTypeOther => 'Other';

  @override
  String get financeAllAccounts => 'All accounts';

  @override
  String get financeAccount => 'Account';

  @override
  String get financeFromAccount => 'From account';

  @override
  String get financeToAccount => 'To account';

  @override
  String get financeAmount => 'Amount';

  @override
  String get financeDate => 'Date';

  @override
  String get financeCategory => 'Category';

  @override
  String get financePayee => 'Payee';

  @override
  String get financeNone => 'None';

  @override
  String get financeFee => 'Fee';

  @override
  String get financeTransactionCreated => 'Transaction created';

  @override
  String get financeTransactionDeleted => 'Transaction deleted';

  @override
  String get financeDeleteTransactionTitle => 'Delete transaction?';

  @override
  String get financeDeleteTransactionBody =>
      'Delete this transaction? This cannot be undone.';

  @override
  String get financeReconciled => 'Reconciled';

  @override
  String get financeUnreconciled => 'Unreconciled';

  @override
  String get financeReconcileAction => 'Mark reconciled';

  @override
  String get financeUnreconcileAction => 'Mark unreconciled';

  @override
  String get financeTransactionReconciled => 'Transaction reconciled';

  @override
  String get financeTransactionUnreconciled => 'Transaction unreconciled';

  @override
  String get financeNameRequired => 'Name is required';

  @override
  String get financeAmountRequired => 'Amount is required';

  @override
  String get financeAccountRequired => 'Select an account';

  @override
  String get financeToAccountRequired => 'Select a destination account';

  @override
  String get financeBudgetName => 'Budget name';

  @override
  String get financePeriod => 'Period';

  @override
  String get financePeriodStart => 'Period start';

  @override
  String get financePeriodEnd => 'Period end';

  @override
  String get financeAlertThreshold => 'Alert threshold';

  @override
  String get financeAlertThresholdHint => 'Between 0 and 1, for example 0.80';

  @override
  String get financeRollover => 'Roll over unused amount';

  @override
  String get financeBudgetCreated => 'Budget created';

  @override
  String get financeBudgetSaved => 'Budget saved';

  @override
  String get financeBudgetDeleted => 'Budget deleted';

  @override
  String get financeDeleteBudgetTitle => 'Delete budget?';

  @override
  String financeDeleteBudgetBody(String name) {
    return 'Delete \"$name\"? This cannot be undone.';
  }

  @override
  String get financeSpent => 'Spent';

  @override
  String get financeRemaining => 'Remaining';

  @override
  String get financePercentUsed => 'Used';

  @override
  String get financeOverBudget => 'Over budget';

  @override
  String get financeNearLimit => 'Near limit';

  @override
  String get financePerformanceUnavailable => 'Performance unavailable';

  @override
  String get financeBudgetPeriodWeekly => 'Weekly';

  @override
  String get financeBudgetPeriodMonthly => 'Monthly';

  @override
  String get financeBudgetPeriodQuarterly => 'Quarterly';

  @override
  String get financeBudgetPeriodYearly => 'Yearly';

  @override
  String get financeBudgetPeriodCustom => 'Custom';

  @override
  String get financeEditBudget => 'Edit budget';

  @override
  String get financeReportRange => 'Report range';

  @override
  String get financeFromDate => 'From';

  @override
  String get financeToDate => 'To';

  @override
  String get financeCashFlowTitle => 'Cash flow';

  @override
  String get financeIncome => 'Income';

  @override
  String get financeExpenses => 'Expenses';

  @override
  String get financeNet => 'Net';

  @override
  String get financeNoCashFlow => 'No cash flow for this range';

  @override
  String financeTransactionCount(int count) {
    return '$count transactions';
  }

  @override
  String get financeTotal => 'Total';

  @override
  String get financeActions => 'Actions';

  @override
  String get navGoals => 'Goals';

  @override
  String get navHabits => 'Habits';

  @override
  String get goalStatusNotStarted => 'Not started';

  @override
  String get goalStatusInProgress => 'In progress';

  @override
  String get goalStatusCompleted => 'Completed';

  @override
  String get goalStatusOnHold => 'On hold';

  @override
  String get goalStatusCancelled => 'Cancelled';

  @override
  String get goalTypeLongTerm => 'Long-term';

  @override
  String get goalTypeShortTerm => 'Short-term';

  @override
  String get goalTypeObjective => 'Objective';

  @override
  String get goalKeyResultTypeNumber => 'Number';

  @override
  String get goalKeyResultTypePercentage => 'Percentage';

  @override
  String get goalKeyResultTypeBoolean => 'Yes / No';

  @override
  String get goalKeyResultTypeCurrency => 'Currency';

  @override
  String get goalKeyResultTypeDuration => 'Duration';

  @override
  String get goalMilestoneStatusPending => 'Pending';

  @override
  String get goalMilestoneStatusInProgress => 'In progress';

  @override
  String get goalMilestoneStatusCompleted => 'Completed';

  @override
  String get goalMilestoneStatusOverdue => 'Overdue';

  @override
  String get goalsSubtitle =>
      'Track long-term goals, key results and milestones.';

  @override
  String get goalsNew => 'New goal';

  @override
  String get goalsEdit => 'Edit goal';

  @override
  String get goalsEmptyTitle => 'No goals yet';

  @override
  String get goalsEmptyBody =>
      'Create your first goal to track outcomes and key results.';

  @override
  String get goalsEmptyFilteredTitle => 'No goals match these filters';

  @override
  String get goalsEmptyFilteredBody => 'Try a different status.';

  @override
  String get goalsAllStatuses => 'All statuses';

  @override
  String get goalsBack => 'Back to goals';

  @override
  String get goalsCreated => 'Goal created';

  @override
  String get goalsSaved => 'Goal saved';

  @override
  String get goalsDeleted => 'Goal deleted';

  @override
  String get goalsDeleteTitle => 'Delete goal?';

  @override
  String goalsDeleteBody(String title) {
    return '\"$title\" will be permanently deleted, along with its key results and milestones.';
  }

  @override
  String get goalsTitleLabel => 'Title';

  @override
  String get goalsTypeLabel => 'Goal type';

  @override
  String get goalsDescriptionLabel => 'Description';

  @override
  String get goalsStartDateLabel => 'Start date';

  @override
  String get goalsTargetDateLabel => 'Target date';

  @override
  String get goalsParentLabel => 'Parent goal ID (optional)';

  @override
  String get goalsParentHint => 'Paste a goal ID to nest this goal';

  @override
  String get goalsTitleRequired => 'Title is required';

  @override
  String get goalsNoDate => 'No date';

  @override
  String get goalsClearDate => 'Clear date';

  @override
  String get goalsProgressTitle => 'Progress';

  @override
  String goalsProgressSummary(int completed, int total) {
    return '$completed of $total done';
  }

  @override
  String get goalsKeyResultsTitle => 'Key results';

  @override
  String get goalsKeyResultsEmpty => 'No key results yet';

  @override
  String get goalsKeyResultsEmptyBody =>
      'Key results added for this goal will appear here.';

  @override
  String get goalsKeyResultAdd => 'Add key result';

  @override
  String get goalsKeyResultEdit => 'Edit key result';

  @override
  String get goalsKeyResultTitleLabel => 'Title';

  @override
  String get goalsKeyResultDescriptionLabel => 'Description';

  @override
  String get goalsKeyResultTypeLabel => 'Type';

  @override
  String get goalsKeyResultTargetLabel => 'Target value';

  @override
  String get goalsKeyResultUnitLabel => 'Unit';

  @override
  String get goalsKeyResultWeightLabel => 'Weight';

  @override
  String get goalsKeyResultCreated => 'Key result created';

  @override
  String get goalsKeyResultSaved => 'Key result saved';

  @override
  String get goalsKeyResultDeleted => 'Key result deleted';

  @override
  String get goalsKeyResultDeleteTitle => 'Delete key result?';

  @override
  String goalsKeyResultDeleteBody(String title) {
    return 'Delete \"$title\"? This cannot be undone.';
  }

  @override
  String get goalsKeyResultProgressTitle => 'Update current value';

  @override
  String get goalsKeyResultProgressLabel => 'Current value';

  @override
  String get goalsKeyResultProgressUpdated => 'Progress updated';

  @override
  String get goalsKeyResultCurrent => 'Current';

  @override
  String get goalsKeyResultTarget => 'Target';

  @override
  String get goalsMilestonesTitle => 'Milestones';

  @override
  String get goalsMilestonesEmpty => 'No milestones yet';

  @override
  String get goalsMilestonesEmptyBody =>
      'Milestones added for this goal will appear here.';

  @override
  String get goalsMilestoneAdd => 'Add milestone';

  @override
  String get goalsMilestoneEdit => 'Edit milestone';

  @override
  String get goalsMilestoneTitleLabel => 'Title';

  @override
  String get goalsMilestoneDescriptionLabel => 'Description';

  @override
  String get goalsMilestoneDueLabel => 'Due date';

  @override
  String get goalsMilestoneCreated => 'Milestone created';

  @override
  String get goalsMilestoneSaved => 'Milestone saved';

  @override
  String get goalsMilestoneDeleted => 'Milestone deleted';

  @override
  String get goalsMilestoneCompleted => 'Milestone completed';

  @override
  String get goalsMilestoneCompleteAction => 'Mark complete';

  @override
  String get goalsMilestoneDeleteTitle => 'Delete milestone?';

  @override
  String goalsMilestoneDeleteBody(String title) {
    return 'Delete \"$title\"? This cannot be undone.';
  }

  @override
  String get goalsStartAction => 'Start';

  @override
  String get goalsCompleteAction => 'Complete';

  @override
  String get goalsPauseAction => 'Pause';

  @override
  String get goalsCancelAction => 'Cancel goal';

  @override
  String get goalsStarted => 'Goal started';

  @override
  String get goalsCompleted => 'Goal completed';

  @override
  String get goalsPaused => 'Goal paused';

  @override
  String get goalsCancelled => 'Goal cancelled';

  @override
  String get goalsCompleteTitle => 'Complete goal?';

  @override
  String goalsCompleteBody(String title) {
    return '\"$title\" will be marked as completed.';
  }

  @override
  String get goalsCancelTitle => 'Cancel goal?';

  @override
  String goalsCancelBody(String title) {
    return '\"$title\" will be marked as cancelled.';
  }

  @override
  String get goalsNumberRequired => 'Enter a number';

  @override
  String get goalsActions => 'Goal actions';

  @override
  String get habitsStatusActive => 'Active';

  @override
  String get habitsStatusPaused => 'Paused';

  @override
  String get habitsStatusCompleted => 'Completed';

  @override
  String get habitsStatusArchived => 'Archived';

  @override
  String get habitsScheduleDaily => 'Daily';

  @override
  String get habitsScheduleWeekly => 'Weekly';

  @override
  String get habitsScheduleMonthly => 'Monthly';

  @override
  String get habitsScheduleCustom => 'Custom';

  @override
  String get habitsFrequencyDaily => 'Daily';

  @override
  String get habitsFrequencyWeekly => 'Weekly';

  @override
  String get habitsFrequencyMonthly => 'Monthly';

  @override
  String get habitsFrequencyCustom => 'Custom';

  @override
  String get habitsGoalTypeStreak => 'Streak';

  @override
  String get habitsGoalTypeTargetCount => 'Target count';

  @override
  String get habitsGoalTypeConsistency => 'Consistency';

  @override
  String get habitsCompletionPending => 'Pending';

  @override
  String get habitsCompletionCompleted => 'Completed';

  @override
  String get habitsCompletionSkipped => 'Skipped';

  @override
  String get habitsCompletionFailed => 'Missed';

  @override
  String get habitsWeekdayMon => 'Mon';

  @override
  String get habitsWeekdayTue => 'Tue';

  @override
  String get habitsWeekdayWed => 'Wed';

  @override
  String get habitsWeekdayThu => 'Thu';

  @override
  String get habitsWeekdayFri => 'Fri';

  @override
  String get habitsWeekdaySat => 'Sat';

  @override
  String get habitsWeekdaySun => 'Sun';

  @override
  String habitsEveryDays(int count) {
    return 'Every $count days';
  }

  @override
  String get habitsSubtitle => 'Build routines and keep streaks going.';

  @override
  String get habitsTodayTitle => 'Today';

  @override
  String get habitsAllTitle => 'All habits';

  @override
  String get habitsNew => 'New habit';

  @override
  String get habitsEdit => 'Edit habit';

  @override
  String get habitsEmptyTitle => 'No habits yet';

  @override
  String get habitsEmptyBody =>
      'Create a habit to start tracking daily and weekly routines.';

  @override
  String get habitsTodayEmptyTitle => 'Nothing due today';

  @override
  String get habitsTodayEmptyBody =>
      'Habits scheduled for today will appear here.';

  @override
  String habitsTodaySummary(int done, int total) {
    return '$done of $total done today';
  }

  @override
  String get habitsCompleteAction => 'Complete';

  @override
  String get habitsSkipAction => 'Skip';

  @override
  String get habitsCompletedToday => 'Completed';

  @override
  String get habitsSkippedToday => 'Skipped';

  @override
  String habitsStreakBadge(int count) {
    return '$count-day streak';
  }

  @override
  String get habitsCurrentStreak => 'Current streak';

  @override
  String get habitsLongestStreakLabel => 'Longest streak';

  @override
  String get habitsTotalCompletions => 'Total completions';

  @override
  String get habitsTotalScheduled => 'Scheduled';

  @override
  String get habitsCompletionRate => 'Completion rate';

  @override
  String habitsRateValue(String value) {
    return '$value%';
  }

  @override
  String get habitsHistoryAction => 'History and statistics';

  @override
  String get habitsCompletionsEmpty => 'No completions yet';

  @override
  String get habitsCompletionsEmptyBody =>
      'Completed and skipped days will appear here.';

  @override
  String get habitsTitleLabel => 'Title';

  @override
  String get habitsDescriptionLabel => 'Description';

  @override
  String get habitsScheduleTypeLabel => 'Schedule type';

  @override
  String get habitsFrequencyLabel => 'Frequency';

  @override
  String get habitsIntervalLabel => 'Every N days';

  @override
  String get habitsWeekdaysLabel => 'Weekdays';

  @override
  String get habitsGoalTypeLabel => 'Goal type';

  @override
  String get habitsGoalTargetLabel => 'Goal target';

  @override
  String get habitsGoalTargetHint => 'Optional number such as 30';

  @override
  String get habitsStartDateLabel => 'Start date';

  @override
  String get habitsTitleRequired => 'Title is required';

  @override
  String get habitsNone => 'No goal';

  @override
  String get habitsCreated => 'Habit created';

  @override
  String get habitsSaved => 'Habit saved';

  @override
  String get habitsDeleted => 'Habit deleted';

  @override
  String get habitsDeleteTitle => 'Delete habit?';

  @override
  String habitsDeleteBody(String title) {
    return 'Delete \"$title\" and its completion history? This cannot be undone.';
  }

  @override
  String get habitsActivateAction => 'Activate';

  @override
  String get habitsPauseAction => 'Pause';

  @override
  String get habitsArchiveAction => 'Archive';

  @override
  String get habitsUnarchiveAction => 'Unarchive';

  @override
  String get habitsActivated => 'Habit activated';

  @override
  String get habitsPaused => 'Habit paused';

  @override
  String get habitsArchived => 'Habit archived';

  @override
  String get habitsUnarchived => 'Habit unarchived';

  @override
  String get habitsCompletedToast => 'Habit completed';

  @override
  String get habitsSkippedToast => 'Habit skipped';

  @override
  String get habitsActions => 'Habit actions';

  @override
  String get habitsNumberInvalid => 'Enter a whole number';

  @override
  String get habitsNoDate => 'No date';

  @override
  String get habitsClearDate => 'Clear date';

  @override
  String get navNotes => 'Notes';

  @override
  String get navVoice => 'Voice';

  @override
  String get backendModuleBlocked => 'Waiting on backend';

  @override
  String backendModuleNoticeDetail(String module, String request) {
    return 'This screen is ready, but the $module backend module is not available yet. Change request $request must be implemented before real data can load.';
  }

  @override
  String get backendModuleCapabilitiesTitle => 'What this module will do';

  @override
  String get backendModuleChangeRequestTitle =>
      'Pending backend change request';

  @override
  String backendModuleChangeRequestBody(String request) {
    return 'Tracked as $request. Until the backend implements this contract, this screen makes no requests and shows no placeholder data.';
  }

  @override
  String get notesSubtitle =>
      'Capture and organize notes, folders and versions.';

  @override
  String get notesCapabilityEditorTitle => 'Note editor';

  @override
  String get notesCapabilityEditorDetail =>
      'Write notes with autosave states and restore earlier versions.';

  @override
  String get notesCapabilityOrganizeTitle => 'Folders, tags and search';

  @override
  String get notesCapabilityOrganizeDetail =>
      'Group notes by folder and tag, pin important notes, archive old ones and search.';

  @override
  String get notesCapabilityVersionsTitle => 'Version history';

  @override
  String get notesCapabilityVersionsDetail =>
      'Review and restore previous revisions of each note.';

  @override
  String get aiAssistantSubtitle =>
      'Conversations with the assistant and tool approvals.';

  @override
  String get aiAssistantCapabilityConversationsTitle => 'Conversations';

  @override
  String get aiAssistantCapabilityConversationsDetail =>
      'Start and revisit assistant conversations with your workspace context.';

  @override
  String get aiAssistantCapabilityStreamingTitle => 'Streaming responses';

  @override
  String get aiAssistantCapabilityStreamingDetail =>
      'Read replies as they stream, including retries and structured responses.';

  @override
  String get aiAssistantCapabilityToolsTitle => 'Tool timeline and approvals';

  @override
  String get aiAssistantCapabilityToolsDetail =>
      'Follow tool runs in a timeline and approve or reject actions before they execute.';

  @override
  String get voiceSubtitle =>
      'Upload audio, transcribe it and run interpreted commands.';

  @override
  String get voiceCapabilityCaptureTitle => 'Voice capture';

  @override
  String get voiceCapabilityCaptureDetail =>
      'Request microphone permission and record a voice note or command.';

  @override
  String get voiceCapabilityTranscribeTitle => 'Transcription';

  @override
  String get voiceCapabilityTranscribeDetail =>
      'Upload audio and follow transcription status until the text is ready.';

  @override
  String get voiceCapabilityCommandsTitle => 'Command preview';

  @override
  String get voiceCapabilityCommandsDetail =>
      'Review the interpreted command and confirm it before anything executes.';

  @override
  String get insightsSubtitle =>
      'Live summaries from analytics, Planner, Finance, Habits and Goals.';

  @override
  String get insightsPlannerTitle => 'Planner tasks';

  @override
  String get insightsTotalTasks => 'Total tasks';

  @override
  String get insightsDoneTasks => 'Done tasks';

  @override
  String get insightsOverdueTasks => 'Overdue tasks';

  @override
  String get insightsNoTasksTitle => 'No tasks yet';

  @override
  String get insightsNoTasksBody =>
      'Task totals from the backend will appear here once tasks exist.';

  @override
  String get insightsHabitsStreaksTitle => 'Habit streaks';

  @override
  String get insightsNoStreaksTitle => 'No habit streaks yet';

  @override
  String get insightsNoStreaksBody =>
      'Complete habits to build streaks. Backend streak data will appear here.';

  @override
  String get insightsGoalsProgressTitle => 'Goal progress';

  @override
  String get insightsGoalNoProgress => 'No progress reported by the backend';

  @override
  String get insightsNoGoalsTitle => 'No goals yet';

  @override
  String get insightsNoGoalsBody =>
      'Create a goal to see backend-computed progress here.';

  @override
  String get insightsNoFinanceTitle => 'No finance data';

  @override
  String get insightsNoFinanceBody =>
      'The finance reports returned no amounts for this range.';

  @override
  String get settingsSubtitle => 'Profile, preferences, security and sessions.';

  @override
  String get settingsAppearanceTitle => 'Appearance & language';

  @override
  String get settingsThemeLabel => 'Theme';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsLanguageLabel => 'Language';

  @override
  String get settingsLanguageEnglish => 'English (LTR)';

  @override
  String get settingsLanguagePersian => 'فارسی (RTL)';

  @override
  String get settingsAppearanceHint =>
      'The entire interface mirrors to right-to-left with the Vazirmatn typeface in Persian.';

  @override
  String get settingsAccountTitle => 'Account';

  @override
  String get settingsVerified => 'Verified';

  @override
  String get settingsUnverified => 'Unverified';

  @override
  String get settingsTimezoneLabel => 'Timezone';

  @override
  String get settingsLocaleLabel => 'Locale';

  @override
  String get settingsProfileTitle => 'Profile';

  @override
  String get settingsProfileHint =>
      'Your name appears across the workspace. Use an IANA timezone name.';

  @override
  String get settingsSaveProfile => 'Save profile';

  @override
  String get settingsProfileSaved => 'Profile saved.';

  @override
  String get settingsPreferencesTitle => 'Preferences';

  @override
  String get settingsRegionalTitle => 'Regional';

  @override
  String get settingsWeekStartLabel => 'Week starts on';

  @override
  String get settingsDateFormatLabel => 'Date format';

  @override
  String get settingsTimeFormatLabel => 'Time format';

  @override
  String get settingsDatetimeFormatLabel => 'Date & time format';

  @override
  String get settingsDefaultCurrencyLabel => 'Default currency';

  @override
  String get settingsLocaleEnglishUS => 'English (US)';

  @override
  String get settingsLocalePersianIran => 'فارسی (ایران)';

  @override
  String get settingsNotificationsTitle => 'Notifications';

  @override
  String get settingsEmailNotifications => 'Email notifications';

  @override
  String get settingsPushNotifications => 'Push notifications';

  @override
  String get settingsTaskReminders => 'Task reminders';

  @override
  String get settingsDeadlineReminders => 'Deadline reminders';

  @override
  String get settingsCalendarReminders => 'Calendar reminders';

  @override
  String get settingsBudgetAlerts => 'Budget alerts';

  @override
  String get settingsGoalReminders => 'Goal reminders';

  @override
  String get settingsHabitReminders => 'Habit reminders';

  @override
  String get settingsTasksTitle => 'Task defaults';

  @override
  String get settingsShowCompleted => 'Show completed tasks';

  @override
  String get settingsAutoArchive => 'Auto-archive completed tasks';

  @override
  String get settingsAutoArchiveDays => 'Archive after (days)';

  @override
  String get settingsDefaultDuration => 'Default duration (minutes)';

  @override
  String get settingsAiTitle => 'AI preferences';

  @override
  String get settingsAiEnabled => 'Enable AI features';

  @override
  String get settingsAiModel => 'Model';

  @override
  String get settingsAiTemperature => 'Temperature (0–2)';

  @override
  String get settingsAiMaxTokens => 'Max tokens';

  @override
  String get settingsAiApprovalRequests => 'Request approval for AI actions';

  @override
  String get settingsAiAutoRead => 'Auto-execute read-only actions';

  @override
  String get settingsAiAutoControlled => 'Auto-execute controlled actions';

  @override
  String get settingsAiApprovalSensitive =>
      'Require approval for sensitive actions';

  @override
  String get settingsPrivacyTitle => 'Privacy';

  @override
  String get settingsAnalytics => 'Usage analytics';

  @override
  String get settingsCrashReporting => 'Crash reporting';

  @override
  String get settingsDataSharing => 'Share anonymized data';

  @override
  String get settingsSavePreferences => 'Save preferences';

  @override
  String get settingsSaved => 'Preferences saved.';

  @override
  String get settingsInvalidNumber => 'Enter a valid number.';

  @override
  String get settingsNoChanges => 'No changes to save.';

  @override
  String get settingsSecurityTitle => 'Security';

  @override
  String get settingsChangePasswordTitle => 'Change password';

  @override
  String get settingsCurrentPassword => 'Current password';

  @override
  String get settingsChangePasswordCta => 'Change password';

  @override
  String get settingsPasswordChanged => 'Password changed.';

  @override
  String get settingsSessionsTitle => 'Active sessions';

  @override
  String get settingsSessionsEmpty => 'No active sessions were returned.';

  @override
  String get settingsSessionCurrent => 'This device';

  @override
  String settingsSessionIp(String ip) {
    return 'IP $ip';
  }

  @override
  String settingsSessionStarted(String date) {
    return 'Started $date';
  }

  @override
  String settingsSessionExpires(String date) {
    return 'Expires $date';
  }

  @override
  String get settingsRevokeSession => 'Revoke session';

  @override
  String get settingsRevokeSessionTitle => 'Revoke this session?';

  @override
  String get settingsRevokeSessionBody =>
      'The session will be revoked and removed from the list.';

  @override
  String get settingsSessionRevoked => 'Session revoked.';

  @override
  String get settingsRevokeAll => 'Revoke all sessions';

  @override
  String get settingsRevokeAllTitle => 'Revoke all sessions?';

  @override
  String get settingsRevokeAllBody =>
      'All active sessions will be revoked and removed from the list, including this device\'s session.';

  @override
  String get settingsRevokeAllDone => 'Sessions revoked.';

  @override
  String get notesNew => 'New note';

  @override
  String get notesSearchHint => 'Search notes…';

  @override
  String get notesAll => 'All';

  @override
  String get notesPinned => 'Pinned';

  @override
  String get notesArchived => 'Archived';

  @override
  String get notesEmptyTitle => 'No notes yet';

  @override
  String get notesEmptyBody =>
      'Create your first note to capture ideas and references.';

  @override
  String get notesNoMatchTitle => 'No notes match';

  @override
  String get notesNoMatchBody => 'Try a different search or filter.';

  @override
  String get notesUntitled => 'Untitled note';

  @override
  String get notesNewFolder => 'New folder';

  @override
  String get notesFolderName => 'Folder name';

  @override
  String get notesAllFolders => 'All folders';

  @override
  String get notesTitleLabel => 'Title';

  @override
  String get notesBodyLabel => 'Note';

  @override
  String get notesBodyHint =>
      'Write… use [[…]] to mention a project, goal or person.';

  @override
  String get notesSaving => 'Saving…';

  @override
  String get notesSaved => 'Saved';

  @override
  String get notesSaveFailed => 'Save failed';

  @override
  String get notesPin => 'Pin';

  @override
  String get notesUnpin => 'Unpin';

  @override
  String get notesArchive => 'Archive';

  @override
  String get notesUnarchive => 'Unarchive';

  @override
  String get notesVersions => 'Version history';

  @override
  String get notesVersionsEmpty => 'No earlier versions yet.';

  @override
  String get notesDeleteTitle => 'Delete note?';

  @override
  String get notesDeleted => 'Note deleted';

  @override
  String get notesSelectTitle => 'Select a note';

  @override
  String get notesSelectBody =>
      'Choose a note from the list, or create a new one.';

  @override
  String notesVersionLabel(int version) {
    return 'Version $version';
  }

  @override
  String get attachmentsTitle => 'Attachments';

  @override
  String get attachmentsEmpty => 'No attachments yet.';

  @override
  String get attachmentsAdd => 'Add attachment';

  @override
  String get attachmentsDeleted => 'Attachment deleted';

  @override
  String get attachmentsDeleteTitle => 'Delete attachment?';

  @override
  String get notificationsEmptyTitle => 'No notifications';

  @override
  String get notificationsEmptyBody => 'New notifications will appear here.';

  @override
  String get notificationsMarkAllRead => 'Mark all read';

  @override
  String get notificationsUnreadOnly => 'Unread only';

  @override
  String get notificationsAll => 'All';

  @override
  String get searchNoResultsTitle => 'No results';

  @override
  String get searchNoResultsBody => 'Nothing matched your search.';

  @override
  String get searchHintBody =>
      'Search tasks, projects, people, notes and more from one place.';

  @override
  String get aiNewConversation => 'New conversation';

  @override
  String get aiEmptyTitle => 'No conversations yet';

  @override
  String get aiEmptyBody => 'Start a conversation with the assistant.';

  @override
  String get aiMessageHint => 'Message the assistant…';

  @override
  String get aiSend => 'Send';

  @override
  String get aiYou => 'You';

  @override
  String get aiAssistantLabel => 'Assistant';

  @override
  String get aiNoMessages => 'No messages yet. Send the first one below.';

  @override
  String get aiConversationTitleLabel => 'Conversation title';

  @override
  String get aiDeleteConversationTitle => 'Delete conversation?';

  @override
  String get aiConversationDeleted => 'Conversation deleted';

  @override
  String get aiApprove => 'Approve';

  @override
  String get aiReject => 'Reject';

  @override
  String get aiApprovalPending => 'Approval requested';

  @override
  String get aiSelectTitle => 'Select a conversation';

  @override
  String get aiSelectBody => 'Choose a conversation, or start a new one.';

  @override
  String get aiUntitledConversation => 'Untitled conversation';

  @override
  String get voiceUploadAudio => 'Upload audio';

  @override
  String get voicePickAudio => 'Choose an audio file to transcribe.';

  @override
  String get voiceTranscriptionTitle => 'Transcription';

  @override
  String get voiceNoTranscription =>
      'No transcription yet. Upload audio to start one.';

  @override
  String get voiceRefreshStatus => 'Refresh status';

  @override
  String get voiceInterpretTitle => 'Interpret a command';

  @override
  String get voiceCommandHint => 'e.g. Add a task to call Sara tomorrow';

  @override
  String get voiceInterpret => 'Interpret';

  @override
  String get voiceIntent => 'Intent';

  @override
  String get voiceConfidence => 'Confidence';

  @override
  String get voiceTranscriptLabel => 'Transcript';

  @override
  String get voiceCommandLabel => 'Command';

  @override
  String get voiceStatusLabel => 'Status';

  @override
  String get insightsAnalyticsTitle => 'Analytics';

  @override
  String get insightsSeriesEmpty => 'No series data for this range.';

  @override
  String get overviewSchedule => 'Today\'s schedule';

  @override
  String get overviewProjects => 'Active projects';

  @override
  String get overviewGoals => 'Goals';

  @override
  String get overviewHabits => 'Habits';

  @override
  String get overviewFinance => 'Finance snapshot';

  @override
  String get overviewTimeAllocation => 'Time allocation';

  @override
  String get overviewNoData => 'No data yet.';

  @override
  String get overviewEvents => 'Events';

  @override
  String get overviewTasksCount => 'Tasks';

  @override
  String get quickCaptureNoteSaved => 'Note saved';

  @override
  String get quickCaptureReminderSaved => 'Reminder saved';

  @override
  String get voiceConfirmCreate => 'Create';

  @override
  String get navAreas => 'Areas';

  @override
  String get areasTitle => 'Life areas';

  @override
  String get areasSubtitle =>
      'Ongoing responsibilities that connect projects, goals, habits and people.';

  @override
  String get areasNew => 'New area';

  @override
  String get areasEdit => 'Edit area';

  @override
  String get areasNameLabel => 'Area name';

  @override
  String get areasColorLabel => 'Color';

  @override
  String get areasEmptyTitle => 'No areas yet';

  @override
  String get areasEmptyBody =>
      'Areas are yours to define — nothing is prefilled. Create your first area, then attach projects, goals, tasks, habits, notes, people and money to it.';

  @override
  String get areasCreated => 'Area created';

  @override
  String get areasSaved => 'Area saved';

  @override
  String get areasDeleted => 'Area deleted';

  @override
  String get areasDeleteTitle => 'Delete area?';

  @override
  String areasDeleteBody(String name) {
    return 'Delete “$name”? Linked items keep existing; they just lose this area.';
  }

  @override
  String get areasArchived => 'Archived';

  @override
  String get areasArchive => 'Archive';

  @override
  String get areasUnarchive => 'Unarchive';

  @override
  String get areasBack => 'Back to areas';

  @override
  String get areasLinkedTitle => 'Linked items';

  @override
  String get areasLinkedEmpty => 'Nothing is linked to this area yet.';

  @override
  String get areasCountsTitle => 'At a glance';

  @override
  String get areaLabel => 'Area';

  @override
  String get areaNone => 'No area';

  @override
  String get relationsTitle => 'Related';

  @override
  String get relationsAdd => 'Add link';

  @override
  String get relationsOutgoing => 'Outgoing';

  @override
  String get relationsIncoming => 'Incoming';

  @override
  String get relationsEmpty => 'No links yet';

  @override
  String get relationsEmptyBody =>
      'Link this to a project, goal, person or note.';

  @override
  String get relationsAdded => 'Link added';

  @override
  String get relationsDeleted => 'Link removed';

  @override
  String get relationsDeleteTitle => 'Remove link?';

  @override
  String relationsDeleteBody(String title) {
    return 'Remove the link to “$title”?';
  }

  @override
  String get relationTypeLabel => 'Relation';

  @override
  String get relationsPickEntity => 'Choose an item';

  @override
  String get relationsSearchHint => 'Search tasks, projects, goals, people…';

  @override
  String get relationsNoResults => 'No matching items';

  @override
  String get backlinksTitle => 'Backlinks';

  @override
  String get backlinksEmpty =>
      'No mentions yet. Reference this with [[…]] in a note.';

  @override
  String get activityTitle => 'Activity';

  @override
  String get activityGlobalTitle => 'Recent activity';

  @override
  String get activityEmpty => 'No activity yet.';

  @override
  String get entityTypeTask => 'Task';

  @override
  String get entityTypeProject => 'Project';

  @override
  String get entityTypeProjectNode => 'Project node';

  @override
  String get entityTypeGoal => 'Goal';

  @override
  String get entityTypeHabit => 'Habit';

  @override
  String get entityTypeContact => 'Person';

  @override
  String get entityTypeNote => 'Note';

  @override
  String get entityTypeEvent => 'Event';

  @override
  String get entityTypeTransaction => 'Transaction';

  @override
  String get entityTypeArea => 'Area';

  @override
  String get entityTypeTag => 'Tag';

  @override
  String get relationBelongsTo => 'Belongs to';

  @override
  String get relationBlocks => 'Blocks';

  @override
  String get relationRelated => 'Related';

  @override
  String get relationMentions => 'Mentions';

  @override
  String get relationWaitingOn => 'Waiting on';

  @override
  String get relationFunds => 'Funds';

  @override
  String get relationServes => 'Serves';

  @override
  String get relationInvolves => 'Involves';

  @override
  String get pickerSelect => 'Select';

  @override
  String get pickerClear => 'Clear';

  @override
  String get pickerAllTypes => 'All';

  @override
  String pickerSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String get tagsLabel => 'Tags';

  @override
  String get tagsAddHint => 'New tag name';

  @override
  String get tagsCreate => 'Add tag';

  @override
  String get tagsEmpty => 'No tags yet';

  @override
  String rollupTasks(int done, int total) {
    return '$done/$total tasks';
  }

  @override
  String rollupHours(String hours) {
    return '$hours h logged';
  }

  @override
  String rollupSpent(String amount) {
    return 'Spent $amount';
  }

  @override
  String rollupBudget(String amount) {
    return 'Budget $amount';
  }

  @override
  String rollupNextDeadline(String date) {
    return 'Next deadline $date';
  }

  @override
  String rollupLastContact(String date) {
    return 'Last contact $date';
  }

  @override
  String rollupOpenPromises(int count) {
    return '$count open promises';
  }

  @override
  String rollupAdherence(int percent) {
    return '$percent% adherence';
  }

  @override
  String rollupKr(int percent) {
    return '$percent% key results';
  }

  @override
  String rollupLinked(int count) {
    return '$count linked';
  }

  @override
  String get projSecTasks => 'Tasks';

  @override
  String get projSecGoals => 'Goals';

  @override
  String get projSecPeople => 'People';

  @override
  String get projSecMoney => 'Money';

  @override
  String get projSecNotes => 'Notes';

  @override
  String get projSecAttachments => 'Attachments';

  @override
  String get projSecEmpty => 'Nothing linked yet.';

  @override
  String get notesEdit => 'Edit note';

  @override
  String get notesCreated => 'Note created';

  @override
  String notesDeleteBody(String title) {
    return 'Delete “$title”?';
  }

  @override
  String get notesBack => 'Back to notes';

  @override
  String get notesLinkEntity => 'Link to item';

  @override
  String get notesInsertMention => 'Insert mention';

  @override
  String get formProjectLabel => 'Project';

  @override
  String get formProjectNodeLabel => 'Project node';

  @override
  String get formGoalLabel => 'Goal';

  @override
  String get formPersonLabel => 'Person';

  @override
  String get formPeopleLabel => 'People';

  @override
  String get formTaskLabel => 'Task';

  @override
  String get formHabitLabel => 'Habit';

  @override
  String get navWeekBoard => 'This week';

  @override
  String get navWeeklyReview => 'Weekly review';

  @override
  String get p2List => 'List';

  @override
  String get p2Board => 'Board';

  @override
  String get p2SavedViews => 'Saved views';

  @override
  String get p2SaveView => 'Save view';

  @override
  String get p2ViewName => 'View name';

  @override
  String get p2NoSavedViews => 'No saved views yet';

  @override
  String get p2DeleteView => 'Delete view';

  @override
  String get p2All => 'All';

  @override
  String get p2WeekBoardTitle => 'This week';

  @override
  String get p2WeekBoardSub =>
      'Saturday–Friday, Jalali. Drag a card to another day.';

  @override
  String get p2PrevWeek => 'Previous week';

  @override
  String get p2NextWeek => 'Next week';

  @override
  String get p2Today => 'Today';

  @override
  String get p2CardTask => 'Task';

  @override
  String get p2CardHabit => 'Habit';

  @override
  String get p2CardEvent => 'Event';

  @override
  String get p2CardPromise => 'Promise';

  @override
  String get p2CardAlert => 'Budget alert';

  @override
  String get p2EmptyDay => 'Nothing planned';

  @override
  String get p2Dashboard => 'Dashboard';

  @override
  String get p2KpiDelta => 'vs previous';

  @override
  String get p2LinkedToday => 'Today';

  @override
  String get p2GoalsAtRisk => 'Goals at risk';

  @override
  String get p2OverduePeople => 'People overdue';

  @override
  String get p2BudgetAlerts => 'Budget alerts';

  @override
  String get p2ProjectsNoNext => 'Projects with no next action';

  @override
  String get p2Open => 'Open';

  @override
  String get p2Heatmap => 'Year heatmap';

  @override
  String get p2Streak => 'Streak';

  @override
  String get p2Strength => 'Strength';

  @override
  String get p2Days => 'days';

  @override
  String get p2Cashflow => 'Cash flow';

  @override
  String get p2SpendCategory => 'Spend by category';

  @override
  String get p2SpendProject => 'Spend by project';

  @override
  String get p2NetWorthTrend => 'Net worth trend';

  @override
  String get p2DailySeries => 'Daily series';

  @override
  String get p2Income => 'Income';

  @override
  String get p2Expenses => 'Expenses';

  @override
  String get p2Net => 'Net';

  @override
  String get p2NoChartData => 'No chart data yet';

  @override
  String get p2Horizons => 'Horizons';

  @override
  String get p2HorizonInbox => 'Inbox';

  @override
  String get p2HorizonToday => 'Today';

  @override
  String get p2HorizonEvening => 'This evening';

  @override
  String get p2HorizonUpcoming => 'Upcoming';

  @override
  String get p2HorizonAnytime => 'Anytime';

  @override
  String get p2HorizonSomeday => 'Someday';

  @override
  String get p2HorizonLogbook => 'Logbook';

  @override
  String p2Rollover(String count) {
    return 'rolled ×$count';
  }

  @override
  String get p2SmartFilters => 'Smart filters';

  @override
  String get p2FilterNextActions => 'Next actions';

  @override
  String get p2FilterBlocked => 'Blocked';

  @override
  String get p2FilterOverdue => 'Overdue';

  @override
  String get p2FilterDueToday => 'Due today';

  @override
  String get p2FilterHighPriority => 'High priority';

  @override
  String get p2FilterNoProject => 'No project';

  @override
  String get p2FilterWaiting => 'Waiting on people';

  @override
  String get p2Blocked => 'Blocked';

  @override
  String get p2NextAction => 'Next action';

  @override
  String get p2Outcome => 'Outcome';

  @override
  String get p2OutcomeHint => 'One sentence: what done looks like';

  @override
  String get p2TargetDate => 'Target date';

  @override
  String get p2GoalStrictHint =>
      'Strict goal: an outcome sentence, a target date and 2–5 key results. Scoring 0.7 means good.';

  @override
  String get p2KrSource => 'Auto source';

  @override
  String get p2KrSourceNone => 'Manual';

  @override
  String get p2KrSourceHabit => 'Habit adherence';

  @override
  String get p2KrSourceEnvelope => 'Envelope balance';

  @override
  String get p2KrSourceTasks => 'Completed tasks';

  @override
  String get p2KrSourceProject => 'Project completion';

  @override
  String get p2KrSourceNote => 'Note pages';

  @override
  String get p2KrSourcePick => 'Pick source';

  @override
  String get p2HealthOnTrack => 'On track';

  @override
  String get p2HealthAtRisk => 'At risk';

  @override
  String get p2HealthOffTrack => 'Off track';

  @override
  String get p2HealthDone => 'Done';

  @override
  String get p2HabitCap => 'Active habit cap';

  @override
  String get p2HabitWaitlist => 'Waitlist';

  @override
  String get p2HabitWaitlisted => 'Waitlisted';

  @override
  String get p2HabitKind => 'Kind';

  @override
  String get p2HabitBuild => 'Build';

  @override
  String get p2HabitBreak => 'Break';

  @override
  String get p2HabitMaintain => 'Maintain';

  @override
  String get p2HabitCue => 'Cue';

  @override
  String get p2HabitCueHint => 'After I … (when/where)';

  @override
  String get p2HabitStack => 'Routine stack';

  @override
  String get p2HabitStackMorning => 'Morning stack';

  @override
  String get p2HabitStackEvening => 'Evening stack';

  @override
  String get p2HabitStackNone => 'No stack';

  @override
  String get p2HabitCapReached =>
      'Cap reached — new habits go to the waitlist.';

  @override
  String get p2Cadence => 'Contact cadence (days)';

  @override
  String get p2CadenceOverdue => 'Overdue';

  @override
  String get p2CadenceThisWeek => 'This week';

  @override
  String get p2CadenceGood => 'Good';

  @override
  String get p2CadenceDormant => 'Dormant';

  @override
  String get p2LastTouch => 'Last touch';

  @override
  String get p2NextDue => 'Next due';

  @override
  String get p2OpenPromise => 'Open promise';

  @override
  String get p2ReachOutToday => 'Reach out today';

  @override
  String get p2RelationshipTimeline => 'Relationship timeline';

  @override
  String get p2NeverContacted => 'No contact yet';

  @override
  String get p2FundingFunded => 'Funded';

  @override
  String get p2FundingPartial => 'Partially funded';

  @override
  String get p2FundingUnfunded => 'Unfunded';

  @override
  String get p2FundingOverspent => 'Overspent';

  @override
  String get p2Envelopes => 'Envelopes';

  @override
  String get p2Recurring => 'Recurring';

  @override
  String get p2Payees => 'Payees';

  @override
  String get p2Journal => 'Journal';

  @override
  String get p2Reconciliation => 'Reconciliation';

  @override
  String get p2CatchUp => 'Catch up';

  @override
  String get p2MissedPeriods => 'missed periods';

  @override
  String get p2AddRecurring => 'Add recurring';

  @override
  String get p2AddPayee => 'Add payee';

  @override
  String get p2StartReconciliation => 'Start reconciliation';

  @override
  String get p2StatementBalance => 'Statement balance';

  @override
  String get p2Difference => 'Difference';

  @override
  String get p2Para => 'PARA bucket';

  @override
  String get p2ParaProjects => 'Projects';

  @override
  String get p2ParaAreas => 'Areas';

  @override
  String get p2ParaResources => 'Resources';

  @override
  String get p2ParaArchives => 'Archives';

  @override
  String get p2ParaInbox => 'Inbox';

  @override
  String get p2Template => 'Template';

  @override
  String get p2TemplateMeeting => 'Meeting';

  @override
  String get p2TemplateBook => 'Book';

  @override
  String get p2TemplateDecision => 'Decision';

  @override
  String get p2TemplateWeeklyReview => 'Weekly review';

  @override
  String get p2TemplateBlank => 'Blank';

  @override
  String get p2MarkdownPreview => 'Preview';

  @override
  String get p2MarkdownEdit => 'Edit';

  @override
  String get p2SearchAllTypes => 'All types';

  @override
  String get p2SearchRanked => 'Best matches';

  @override
  String get p2TypeFinance => 'Finance';

  @override
  String get p2TypeEvent => 'Event';

  @override
  String get p2TypeAttachment => 'Attachment';

  @override
  String get p2TypeInteraction => 'Interaction';

  @override
  String get p2Orphans => 'Orphans';

  @override
  String get p2OrphanProjectsNoNext => 'Projects without a next action';

  @override
  String get p2OrphanGoalsNoProject => 'Goals without project/habit';

  @override
  String get p2OrphanHabitsNoGoal => 'Habits without a goal';

  @override
  String get p2OrphanPeopleStale => 'People with no recent contact';

  @override
  String get p2OrphanNone => 'Nothing orphaned. Clean.';

  @override
  String get p2MoneySpent => 'Spent';

  @override
  String get p2MoneyBudget => 'Budget';

  @override
  String get p2MoneyRemaining => 'Remaining';

  @override
  String get p2MoveFailed => 'Move failed — card restored';

  @override
  String get p2Moved => 'Moved';

  @override
  String get p2Stage => 'Stage';

  @override
  String get p3Gantt => 'Gantt';

  @override
  String get p3GanttSub =>
      'Projects, goals and tasks on a Jalali timeline. Drag a bar to shift it.';

  @override
  String get p3Hourly => 'Hourly calendar';

  @override
  String get p3HourlySub =>
      'Drag blocks to time-block your day. Capacity guard included.';

  @override
  String get p3Day => 'Day';

  @override
  String get p3Week => 'Week';

  @override
  String get p3Today => 'Today';

  @override
  String get p3Prev => 'Previous';

  @override
  String get p3Next => 'Next';

  @override
  String get p3CriticalPath => 'Critical path';

  @override
  String get p3Dependency => 'Dependency';

  @override
  String get p3ShiftDependentsTitle => 'Shift dependents too?';

  @override
  String p3ShiftDependentsBody(String count, String days) {
    return '$count dependent item(s) would move by $days day(s) to keep dependencies valid.';
  }

  @override
  String get p3ShiftAll => 'Shift all';

  @override
  String get p3ShiftOnly => 'Shift only this';

  @override
  String get p3Moved => 'Moved';

  @override
  String get p3MoveFailed => 'Move failed — restored';

  @override
  String get p3Capacity => 'Capacity';

  @override
  String p3CapacityOf(String used, String total) {
    return '$used of $total';
  }

  @override
  String get p3OverCapacity => 'Over capacity';

  @override
  String get p3GoalTree => 'Goal tree';

  @override
  String get p3GoalTreeSub =>
      'Life → year → Jalali season → key results → projects and habits.';

  @override
  String get p3Confidence => 'Confidence';

  @override
  String get p3ConfidenceTrend => 'Confidence trend';

  @override
  String get p3OnTrack => 'On track';

  @override
  String get p3AtRisk => 'At risk';

  @override
  String get p3OffTrack => 'Off track';

  @override
  String get p3LocalGraph => 'Local graph';

  @override
  String get p3GraphDepth => 'Depth 2 · module colours';

  @override
  String get p3GraphEmpty => 'No linked entities yet';

  @override
  String get p3DailyPage => 'Daily page';

  @override
  String get p3DailySub =>
      'Today assembled automatically — blocks, habits, journal, spending, people.';

  @override
  String get p3Blocks => 'Time blocks';

  @override
  String get p3Habits => 'Habits';

  @override
  String get p3Journal => 'Journal';

  @override
  String get p3Spending => 'Spending';

  @override
  String get p3PeopleTouched => 'People touched';

  @override
  String get p3JournalHint => 'Write freely about today…';

  @override
  String get p3Save => 'Save';

  @override
  String get p3Saved => 'Saved';

  @override
  String get p3SaveFailed => 'Save failed';

  @override
  String get p3AreaBalance => 'Area balance';

  @override
  String get p3AreaBalanceSub =>
      'Which life area was neglected this Jalali month?';

  @override
  String get p3Neglected => 'Neglected';

  @override
  String p3Rolled(String count) {
    return 'Rolled ×$count';
  }

  @override
  String get p3WeeklyCycle => 'Weekly cycle';

  @override
  String get p3Ritual => 'Daily ritual';

  @override
  String get p3Morning => 'Morning ritual';

  @override
  String get p3Evening => 'Evening shutdown';

  @override
  String get p3MorningSub => 'Select, estimate, block, check capacity.';

  @override
  String get p3EveningSub => 'Review, roll over, close the day.';

  @override
  String get p3StepSelect => '1 · Select';

  @override
  String get p3StepEstimate => '2 · Estimate';

  @override
  String get p3StepBlock => '3 · Block';

  @override
  String get p3StepCapacity => '4 · Capacity';

  @override
  String get p3EstimateMin => 'Estimate (min)';

  @override
  String get p3BlockAt => 'Block at';

  @override
  String get p3FinishRitual => 'Finish ritual';

  @override
  String get p3RitualDone => 'Ritual saved';

  @override
  String get p3DoneToday => 'Done today';

  @override
  String get p3RollOver => 'Roll to tomorrow';

  @override
  String get p3Energy => 'Energy';

  @override
  String get p3ShutdownNote => 'Shutdown note';

  @override
  String get p3ScheduleProposal => 'Auto-schedule proposal';

  @override
  String get p3ScheduleSub =>
      'Proposed blocks in allowed windows — accept or reject each one.';

  @override
  String get p3Accept => 'Accept';

  @override
  String get p3Reject => 'Reject';

  @override
  String get p3Accepted => 'Accepted';

  @override
  String get p3Rejected => 'Rejected';

  @override
  String get p3OvercommitTitle => 'Overcommitted';

  @override
  String p3OvercommitBody(String needed, String available) {
    return 'This plan needs $needed but only $available is free. Move or drop something?';
  }

  @override
  String get p3DeadlineAtRisk => 'Deadline at risk';

  @override
  String get p3KeepAnyway => 'Keep anyway';

  @override
  String get p3TrimPlan => 'Trim plan';

  @override
  String get p3Workload => 'Workload';

  @override
  String get p3WorkloadSub =>
      'Estimated hours against daily and weekly capacity. Red means over.';

  @override
  String get p3RecurringTasks => 'Recurring tasks';

  @override
  String get p3Recurrence => 'Recurrence';

  @override
  String get p3Occurrence => 'Occurrence';

  @override
  String get p3OccPending => 'Pending';

  @override
  String get p3OccDone => 'Done';

  @override
  String get p3OccSkipped => 'Skipped';

  @override
  String get p3OccMissed => 'Missed';

  @override
  String get p3Skip => 'Skip';

  @override
  String get p3ProjectHealth => 'Project health';

  @override
  String get p3HealthGood => 'Healthy';

  @override
  String get p3HealthWatch => 'Watch';

  @override
  String get p3HealthBad => 'At risk';

  @override
  String get p3HealthNote => 'Health note';

  @override
  String get p3Roadmap => 'Roadmap';

  @override
  String get p3StandingKpi => 'Standing KPIs';

  @override
  String get p3StandingKpiSub =>
      'Area metrics that never finish — separate from change goals.';

  @override
  String get p3AddKpi => 'Add KPI';

  @override
  String get p3KpiName => 'KPI name';

  @override
  String get p3KpiValue => 'Current value';

  @override
  String get p3KpiTarget => 'Target';

  @override
  String get p3KrCheckin => 'KR check-in';

  @override
  String get p3CheckIn => 'Check in';

  @override
  String get p3NewValue => 'New value';

  @override
  String get p3PersonEvents => 'Person events';

  @override
  String get p3Birthday => 'Birthday';

  @override
  String get p3AddEvent => 'Add event';

  @override
  String get p3EventTitle => 'Event title';

  @override
  String get p3ContactGroups => 'Contact groups';

  @override
  String get p3PeopleNetwork => 'People network';

  @override
  String get p3AddGroup => 'Add group';

  @override
  String get p3GroupName => 'Group name';

  @override
  String p3Members(String count) {
    return '$count members';
  }

  @override
  String get p3Unassigned => 'Unassigned Rial';

  @override
  String get p3UnassignedSub => 'Zero-based: give every rial a job.';

  @override
  String get p3Allocate => 'Allocate';

  @override
  String get p3AmountRial => 'Amount (IRR)';

  @override
  String get p3Envelopes => 'Envelope goals';

  @override
  String get p3EnvelopesSub =>
      'Refill, save-by-date and debt payoff — monthly share computed for you.';

  @override
  String get p3MonthlyShare => 'Monthly share';

  @override
  String get p3TargetDate => 'Target date';

  @override
  String p3FundedOf(String funded, String target) {
    return '$funded of $target';
  }

  @override
  String get p3SinkingFunds => 'Sinking funds';

  @override
  String get p3SinkingSub =>
      'Irregular costs — insurance, travel, Nowruz — saved monthly.';

  @override
  String get p3AddEnvelope => 'Add envelope';

  @override
  String get p3EnvelopeName => 'Envelope name';

  @override
  String get p3KindRefill => 'Refill';

  @override
  String get p3KindSaveBy => 'Save by date';

  @override
  String get p3KindDebt => 'Debt payoff';

  @override
  String get p3KindSinking => 'Sinking fund';

  @override
  String get p3OverspendCover => 'Cover overspend';

  @override
  String get p3CoverFrom => 'Cover from';

  @override
  String p3CoverBody(String amount, String source, String target) {
    return 'Move $amount from $source to cover $target? No shame — just a trade-off.';
  }

  @override
  String get p3Cover => 'Cover';

  @override
  String get p3Overspent => 'Overspent';

  @override
  String get p3ConvertNote => 'Convert note';

  @override
  String get p3ConvertTask => 'To task';

  @override
  String get p3ConvertProject => 'To project';

  @override
  String get p3ConvertPerson => 'To person';

  @override
  String get p3ConvertExpense => 'To expense';

  @override
  String get p3Converted => 'Converted';

  @override
  String get p3CaptureBarHint =>
      'Capture anything… task, note, expense, person';

  @override
  String get p3Capture => 'Capture';

  @override
  String get p3Captured => 'Captured to inbox';

  @override
  String get p3InboxTriage => 'Inbox triage';

  @override
  String get p3TriageSub => 'Classify captures — suggestions included.';

  @override
  String p3Suggested(String kind) {
    return 'Suggested: $kind';
  }

  @override
  String get p3KindTask => 'Task';

  @override
  String get p3KindNote => 'Note';

  @override
  String get p3KindExpense => 'Expense';

  @override
  String get p3KindPerson => 'Person';

  @override
  String get p3KindProject => 'Project';

  @override
  String get p3KindEvent => 'Event';

  @override
  String get p3Dismiss => 'Dismiss';

  @override
  String get p3InboxEmpty => 'Inbox zero. Everything classified.';

  @override
  String get p3Empty => 'Nothing here yet';

  @override
  String get p3Retry => 'Retry';

  @override
  String get p3Loading => 'Loading…';

  @override
  String get p3NavDaily => 'Daily page';

  @override
  String get p3NavRitual => 'Ritual';

  @override
  String get p3NavSchedule => 'Schedule';

  @override
  String get p3NavWorkload => 'Workload';

  @override
  String get p3NavCapture => 'Capture inbox';

  @override
  String get p3Free => 'free';

  @override
  String get p3Planned => 'planned';

  @override
  String p3HoursShort(String hours) {
    return '${hours}h';
  }

  @override
  String get p4NavCanvas => 'Canvas boards';

  @override
  String get p4NavAutomation => 'Automation';

  @override
  String get p4NavEstimateBias => 'Estimate bias';

  @override
  String get p4NavNotifications => 'Notification center';

  @override
  String get p4NavFinanceFlow => 'Money flow';

  @override
  String get p4Canvas => 'Canvas boards';

  @override
  String get p4CanvasSub =>
      'Live entity cards on a spatial board. Drag cards, draw labeled edges, convert edges to real links.';

  @override
  String get p4NewBoard => 'New board';

  @override
  String get p4BoardTitle => 'Board title';

  @override
  String get p4BoardKind => 'Kind';

  @override
  String get p4KindStrategy => 'Strategy map';

  @override
  String get p4KindArchitecture => 'Architecture';

  @override
  String get p4KindLifeAreas => 'Life areas';

  @override
  String get p4KindFree => 'Freeform';

  @override
  String get p4MigrationTemplate => 'Germany migration strategy map';

  @override
  String get p4MigrationTemplateSub =>
      'anabin → resume → apply → interview, as live cards you can rearrange.';

  @override
  String get p4UseTemplate => 'Create from template';

  @override
  String get p4BoardsEmpty =>
      'No boards yet. Create one or start from the migration strategy map.';

  @override
  String get p4Cards => 'cards';

  @override
  String get p4Edges => 'edges';

  @override
  String get p4AddCard => 'Add card';

  @override
  String get p4AddEdge => 'Add edge';

  @override
  String get p4EdgeFrom => 'From card';

  @override
  String get p4EdgeTo => 'To card';

  @override
  String get p4EdgeLabel => 'Label (e.g. blocks)';

  @override
  String get p4ConvertEdgeTitle => 'Convert edge to a real link?';

  @override
  String p4ConvertEdgeBody(String from, String to) {
    return 'This edge connects $from → $to. Save it also as a typed relation so both detail pages show it?';
  }

  @override
  String get p4ConvertEdge => 'Convert to real link';

  @override
  String get p4KeepEdgeOnly => 'Keep as board edge only';

  @override
  String get p4EdgeConverted => 'Edge converted to a real link';

  @override
  String get p4EdgeSaved => 'Edge saved on the board';

  @override
  String get p4CardMoved => 'Card position saved';

  @override
  String get p4SaveFailed => 'Could not save. Try again.';

  @override
  String get p4DeleteBoard => 'Delete board';

  @override
  String get p4RemoveCard => 'Remove card';

  @override
  String get p4OpenEntity => 'Open';

  @override
  String get p4ZoomIn => 'Zoom in';

  @override
  String get p4ZoomOut => 'Zoom out';

  @override
  String get p4ZoomReset => 'Reset view';

  @override
  String get p4PanHint =>
      'Drag empty space to pan · scroll or pinch to zoom · drag a card to move it';

  @override
  String get p4PickEntity => 'Pick an entity for the new card';

  @override
  String get p4LiveCard => 'live';

  @override
  String get p4BoardNotFound => 'Board not found';

  @override
  String get p4EstimateBias => 'Estimate bias';

  @override
  String get p4EstimateBiasSub =>
      'How far your estimates drift from reality, per project and tag. The pad is applied in the ritual and schedule proposal.';

  @override
  String get p4BiasOverall => 'Overall bias';

  @override
  String p4BiasSamples(String count) {
    return '$count finished tasks';
  }

  @override
  String get p4BiasPad => 'Suggested pad';

  @override
  String p4BiasPadOf(String percent) {
    return 'pad $percent on estimates';
  }

  @override
  String get p4BiasByProject => 'By project';

  @override
  String get p4BiasByTag => 'By tag';

  @override
  String get p4BiasEmpty =>
      'No finished tasks with both estimate and actual time yet.';

  @override
  String get p4BiasUnder => 'you underestimate';

  @override
  String get p4BiasOver => 'you overestimate';

  @override
  String get p4BiasAccurate => 'estimates are accurate';

  @override
  String p4EstimatePadBanner(
      String percent, String direction, String padded, String estimate) {
    return 'Estimate pad: your finished work takes $percent $direction than estimated, so plan $padded for a $estimate estimate.';
  }

  @override
  String get p4DirectionMore => 'more';

  @override
  String get p4DirectionLess => 'less';

  @override
  String p4PaddedEstimate(String value) {
    return 'with pad: $value';
  }

  @override
  String get p4HabitShrinkTitle => 'Shrink suggestion';

  @override
  String p4HabitShrinkBody(
      String habit, String misses, String current, String suggested) {
    return '$habit was missed $misses times in a row. Shrink the target from $current to $suggested to rebuild the streak?';
  }

  @override
  String get p4HabitShrinkAccept => 'Accept smaller target';

  @override
  String get p4HabitShrinkDismiss => 'Keep current target';

  @override
  String get p4HabitShrinkDone =>
      'Target updated. Small and daily beats big and skipped.';

  @override
  String get p4AgeOfMoney => 'Age of Money';

  @override
  String get p4AgeOfMoneySub =>
      'How old the rials you spend are. Older money = more buffer.';

  @override
  String p4AgeDays(String days) {
    return '$days days';
  }

  @override
  String get p4AgeTrend => 'Trend';

  @override
  String get p4Sankey => 'Income → envelope → spend';

  @override
  String get p4SankeySub =>
      'Where this period\'s rials flowed, by envelope and category.';

  @override
  String get p4Treemap => 'Spend treemap';

  @override
  String get p4TreemapSub => 'Spending share per project and life area.';

  @override
  String get p4ByProject => 'Project';

  @override
  String get p4ByArea => 'Area';

  @override
  String get p4FinanceFlow => 'Money flow';

  @override
  String get p4FinanceFlowSub =>
      'Age of Money, Sankey flow and spend treemap in rials.';

  @override
  String get p4FlowEmpty => 'No income or spending in this period yet.';

  @override
  String get p4UnassignedFlow => 'Unassigned';

  @override
  String get p4OtherSpend => 'Other';

  @override
  String get p4Rules => 'Automation rules';

  @override
  String get p4RulesSub =>
      'Small default rules that close the loops between modules. Toggle, inspect the run log.';

  @override
  String get p4RuleEnabled => 'On';

  @override
  String get p4RuleDisabled => 'Off';

  @override
  String p4RuleLastRun(String when) {
    return 'Last run $when';
  }

  @override
  String get p4RuleNeverRun => 'Never run yet';

  @override
  String get p4RuleRunLog => 'Run log';

  @override
  String get p4RuleRunNow => 'Run now';

  @override
  String get p4RuleRunsEmpty => 'No runs recorded yet.';

  @override
  String get p4RulesEmpty => 'No automation rules yet.';

  @override
  String get p4RuleTrigger => 'When';

  @override
  String get p4RuleAction => 'Then';

  @override
  String get p4NotifCenter => 'Notification center';

  @override
  String get p4NotifCenterSub =>
      'Morning digest, grouped by kind, with quiet hours and direct actions.';

  @override
  String get p4DigestTitle => 'Digest';

  @override
  String get p4DigestEmpty => 'Nothing to digest. You are all caught up.';

  @override
  String p4DigestGroupCount(String count) {
    return '$count items';
  }

  @override
  String get p4QuietWindow => 'Quiet window';

  @override
  String get p4QuietWindowSub =>
      'Notifications wait silently between these hours and arrive in the morning digest.';

  @override
  String get p4QuietFrom => 'From';

  @override
  String get p4QuietTo => 'To';

  @override
  String get p4QuietEnabled => 'Quiet window on';

  @override
  String get p4DigestTime => 'Digest at';

  @override
  String get p4NotifSettingsSaved => 'Notification settings saved';

  @override
  String get p4MarkRead => 'Mark read';

  @override
  String get p4OpenAction => 'Open';

  @override
  String get p4Correlation => 'Correlation';

  @override
  String get p4CorrelationSub => 'What moves together in your daily summaries.';

  @override
  String get p4CorrelationStrong => 'strong';

  @override
  String get p4CorrelationModerate => 'moderate';

  @override
  String get p4CorrelationWeak => 'weak';

  @override
  String get p4CorrelationEmpty =>
      'Not enough daily summaries yet to correlate.';

  @override
  String get p4YearHeatmap => 'Year heatmap';

  @override
  String get p4YearHeatmapSub =>
      'One cell per Jalali day: tasks, focus, habits and spend rolled into intensity.';

  @override
  String get p4Adherence => 'Weekly adherence';

  @override
  String get p4AdherenceSub =>
      'Share of planned blocks you actually kept, per Jalali week. Not a raw task count.';

  @override
  String p4AdherenceScore(String percent) {
    return '$percent kept';
  }

  @override
  String get p4AdherenceShow => 'Show adherence score';

  @override
  String get p4AdherenceHidden =>
      'Adherence score hidden. Turn it back on any time.';

  @override
  String get p4InsightsPhase4 => 'Canvas, automation & insight';

  @override
  String get p4Empty => 'Nothing here yet';

  @override
  String get p4Retry => 'Retry';

  @override
  String get p4Loading => 'Loading…';

  @override
  String get p4Saved => 'Saved';

  @override
  String get p4Create => 'Create';

  @override
  String get p4Cancel => 'Cancel';

  @override
  String get p5NavDayPlan => 'Day plan';

  @override
  String get p5NavWeeklyNarrative => 'Weekly narrative';

  @override
  String get p5NavApprovals => 'Approvals';

  @override
  String get p5DayPlanTitle => 'AI day plan';

  @override
  String get p5DayPlanSub =>
      'A rule-based proposal inside your awake window (08:00-01:00) and work hours. Nothing is scheduled until you accept blocks.';

  @override
  String get p5Generate => 'Generate proposal';

  @override
  String get p5Regenerate => 'Regenerate';

  @override
  String get p5AcceptSelected => 'Accept selected blocks';

  @override
  String get p5BlockAccept => 'Keep';

  @override
  String get p5BlockReject => 'Drop';

  @override
  String get p5BlockTweak => 'Tweak';

  @override
  String get p5BlockStart => 'Start (HH:MM)';

  @override
  String get p5BlockMinutes => 'Minutes';

  @override
  String get p5DayPlanEmpty =>
      'No proposal yet. Generate one for today; you can tweak, keep or drop every block before anything is created.';

  @override
  String get p5DayPlanNoBlocks =>
      'No blocks proposed for this day. Open tasks with estimates will appear here.';

  @override
  String p5Capacity(String planned, String capacity) {
    return '$planned of $capacity planned';
  }

  @override
  String get p5OverCapacity => 'Over capacity - drop or shorten a block.';

  @override
  String p5AcceptedDone(String count) {
    return '$count blocks created in your calendar.';
  }

  @override
  String get p5ModeLocal => 'Local rule-based - no AI provider key configured';

  @override
  String p5ModePending(String reason) {
    return 'Provider pending: $reason';
  }

  @override
  String get p5Reason => 'Why';

  @override
  String get p5Sources => 'Sources';

  @override
  String get p5WeeklyTitle => 'Weekly review narrative';

  @override
  String get p5WeeklySub =>
      'A narrative of your Jalali week from real tasks, habits, people and rials. Every claim links to its entity.';

  @override
  String get p5WeeklyEmpty => 'No narrative yet for this week.';

  @override
  String get p5WeeklyRefresh => 'Refresh narrative';

  @override
  String p5SpentRial(String amount) {
    return 'Spent this week: $amount';
  }

  @override
  String p5TasksDone(String count) {
    return '$count tasks done';
  }

  @override
  String get p5ApprovalsTitle => 'AI approvals';

  @override
  String get p5ApprovalsSub =>
      'Actions the assistant wants to run. Approving executes the action and shows its result here.';

  @override
  String get p5ApprovalsEmpty =>
      'No approvals waiting. Proposed actions will appear here before anything runs.';

  @override
  String p5ApprovalResult(String result) {
    return 'Result: $result';
  }

  @override
  String get p5ApprovalExecuted => 'Executed';

  @override
  String get p5ApprovalRejected => 'Rejected';

  @override
  String get p5ApprovalPending => 'Pending';

  @override
  String get p5ChatCitations => 'Cited entities';

  @override
  String p5OpenEntity(String title) {
    return 'Open $title';
  }

  @override
  String p5VoiceLinked(String type, String title) {
    return 'Linked $type: $title';
  }

  @override
  String p5VoiceConfirmDone(String title) {
    return 'Created and linked: $title';
  }

  @override
  String get p5VoicePendingStt =>
      'Transcription is pending - no speech-to-text provider is configured yet. Typed commands still work.';

  @override
  String get p6NavExport => 'Export & sharing';

  @override
  String get p6ExportTitle => 'Export your data';

  @override
  String get p6ExportSub =>
      'Download everything as JSON or CSV. The file is fetched with your signed-in session, never a public link.';

  @override
  String get p6ExportJson => 'Download JSON';

  @override
  String get p6ExportCsv => 'Download CSV';

  @override
  String p6ExportDone(String size) {
    return 'Export saved ($size bytes).';
  }

  @override
  String get p6ExportClientAssembled =>
      'Assembled in the app from your modules (server export unavailable).';

  @override
  String get p6ShareTitle => 'Share this board (read-only)';

  @override
  String get p6ShareSub =>
      'Anyone with the link can view this board. They cannot edit, and you can revoke the link any time.';

  @override
  String get p6ShareCreate => 'Create share link';

  @override
  String get p6ShareCopy => 'Copy link';

  @override
  String get p6ShareCopied => 'Share link copied';

  @override
  String get p6ShareRevoke => 'Revoke';

  @override
  String get p6ShareRevoked => 'Share link revoked';

  @override
  String get p6ShareEmpty => 'No active share link for this board.';

  @override
  String get p6ShareActive => 'Active link';

  @override
  String get p6SharedBoardTitle => 'Shared board';

  @override
  String get p6ReadOnly => 'Read-only';

  @override
  String get p6SharedEmpty => 'This shared board has no cards yet.';

  @override
  String get p6SharedEdges => 'Connections';

  @override
  String get p6BackupTitle => 'Backup & hardening';

  @override
  String get p6BackupSub =>
      'Backup status, session and security posture reported by the server.';

  @override
  String p6BackupLast(String when) {
    return 'Last backup: $when';
  }

  @override
  String get p6BackupNever => 'No backup recorded yet';

  @override
  String p6BackupStatus(String status) {
    return 'Status: $status';
  }

  @override
  String get p6BackupPending =>
      'Backup status is not reported by the server yet - treat backups as not configured.';

  @override
  String p6SecuritySessions(String count) {
    return 'Active sessions: $count';
  }

  @override
  String p6SecurityRefreshCookie(String value) {
    return 'Refresh cookie: $value';
  }

  @override
  String p6SecurityTwoFactor(String value) {
    return 'Two-factor: $value';
  }

  @override
  String get p6SecurityUnknown => 'not reported';

  @override
  String get p6ExportModules =>
      'Includes tasks, projects, goals, habits, notes, people and finance (rials).';

  @override
  String get areasNameHint => 'e.g. Work, Health, Family…';

  @override
  String get areasIconLabel => 'Icon';

  @override
  String get areasOrderLabel => 'Order';

  @override
  String get areasOrderHint => 'Lower numbers come first';

  @override
  String get areasMoveUp => 'Move up';

  @override
  String get areasMoveDown => 'Move down';

  @override
  String get areasDescriptionLabel => 'Description';

  @override
  String get areasAddProject => 'Add project';

  @override
  String get areasAddGoal => 'Add goal';

  @override
  String get areasAddTask => 'Add task';

  @override
  String get areasAddHabit => 'Add habit';

  @override
  String get areasAddNote => 'Add note';

  @override
  String get areasAddPerson => 'Add person';

  @override
  String get areasAddTransaction => 'Add transaction';

  @override
  String get areasFinanceTitle => 'Money in this area';

  @override
  String get areasIncome => 'Income';

  @override
  String get areasExpense => 'Expense';

  @override
  String get areasBalance => 'Balance';

  @override
  String get areasBudget => 'Budget';

  @override
  String get areasAccounts => 'Accounts';

  @override
  String get areasTransactions => 'Transactions';

  @override
  String get areasBudgets => 'Budgets';

  @override
  String get areasEnvelopes => 'Envelopes';

  @override
  String get areasEvents => 'Events';

  @override
  String get areaFilterAll => 'All areas';

  @override
  String get areaFilterLabel => 'Filter by area';

  @override
  String get areaCreateFirst => 'Create your first area';

  @override
  String get hubTabOverview => 'Overview';

  @override
  String get hubTabTasks => 'Tasks';

  @override
  String get hubTabMilestones => 'Milestones & nodes';

  @override
  String get hubTabFinance => 'Finance';

  @override
  String get hubTabGoals => 'Goals';

  @override
  String get hubTabPeople => 'People';

  @override
  String get hubTabNotesFiles => 'Notes & files';

  @override
  String get hubTabTimeline => 'Timeline';

  @override
  String get hubTabRelated => 'Related';

  @override
  String get hubHealth => 'Health';

  @override
  String get hubProgress => 'Progress';

  @override
  String get hubBudgetVsActual => 'Budget vs actual';

  @override
  String get hubSpent => 'Spent';

  @override
  String get hubIncome => 'Income';

  @override
  String get hubNet => 'Net';

  @override
  String get hubRemaining => 'Remaining';

  @override
  String get hubStartDate => 'Start';

  @override
  String get hubTargetDate => 'Target';

  @override
  String get hubAddTask => 'Add task';

  @override
  String get hubAddIncome => 'Add income';

  @override
  String get hubAddExpense => 'Add expense';

  @override
  String get hubAddBudget => 'Add budget';

  @override
  String get hubCreateGoal => 'Create goal';

  @override
  String get hubLinkGoal => 'Link goal';

  @override
  String get hubAddPerson => 'Add person';

  @override
  String get hubLinkPerson => 'Link person';

  @override
  String get hubCreateNote => 'Create note';

  @override
  String get hubUploadFile => 'Upload file';

  @override
  String get hubRecentTransactions => 'Recent transactions';

  @override
  String get hubNoTransactions => 'No transactions for this project yet.';

  @override
  String get hubTaskBoard => 'Board';

  @override
  String get hubTaskList => 'List';

  @override
  String get hubNoteCreated => 'Note created in this project';

  @override
  String get hubNoteTitleHint => 'Note title';

  @override
  String get hubLinkCreated => 'Linked';

  @override
  String get hubQuickAdd => 'Quick add';

  @override
  String get directAddTask => 'Add task';

  @override
  String get directAddNote => 'Add note';

  @override
  String get directAddTransaction => 'Add transaction';

  @override
  String get directAddProject => 'Add project';

  @override
  String get navMore => 'More';

  @override
  String get navGroupToday => 'Today & plan';

  @override
  String get navGroupWork => 'Projects & goals';

  @override
  String get navGroupLife => 'Life';

  @override
  String get navGroupMoney => 'Money';

  @override
  String get navGroupTools => 'Tools & insights';

  @override
  String get overviewOverdue => 'Overdue';

  @override
  String get overviewOnboardingTitle => 'Start with your first area';

  @override
  String get overviewOnboardingBody =>
      'Nothing is prefilled. Create an area for a part of life you manage, then add a project and a task inside it — everything else connects from there.';

  @override
  String get overviewOnboardingArea => 'Create your first area';

  @override
  String get overviewOnboardingProject => 'Create a project';

  @override
  String get overviewOnboardingTask => 'Add a task';

  @override
  String get overviewNextActions => 'Next actions';

  @override
  String get searchShortcutHint => 'Search (Ctrl/⌘ K)';

  @override
  String get quickCaptureShortcutHint => 'Quick capture (Ctrl/⌘ J)';

  @override
  String get areasEnvelopeTarget => 'Envelope target';

  @override
  String get areasEnvelopeBalance => 'Envelope balance';

  @override
  String get hubTasksByStatus => 'Tasks by status';

  @override
  String errorCodeLabel(String code) {
    return 'Error code: $code';
  }

  @override
  String get pageNotFound => 'Page not found';

  @override
  String get taskMarkDone => 'Mark as done';

  @override
  String get taskMarkNotDone => 'Mark as not done';

  @override
  String get tasksNew => 'New task';

  @override
  String get tasksEdit => 'Edit task';

  @override
  String get tasksCreate => 'Create task';

  @override
  String get tasksDeleteTitle => 'Delete task?';

  @override
  String tasksDeleteBody(String title) {
    return '“$title” will be permanently deleted. This cannot be undone.';
  }

  @override
  String get tasksDeleted => 'Task deleted';

  @override
  String get tasksTitleRequired => 'Title is required';

  @override
  String get tasksEstimateLabel => 'Estimate (minutes)';

  @override
  String get tasksEstimateHint => 'e.g. 45';

  @override
  String get tasksEstimateInvalid =>
      'Enter a whole number of minutes, or leave it empty.';

  @override
  String get tasksDueDate => 'Due date';

  @override
  String get tasksNoDate => 'No date';

  @override
  String get tasksClearDate => 'Clear date';

  @override
  String get tasksLoadMore => 'Load more';

  @override
  String tasksTotal(int count) {
    return '$count total';
  }

  @override
  String get tasksDescriptionHint => 'Optional notes';

  @override
  String get edit => 'Edit';

  @override
  String get daftarShab => 'Daftar-e Shab';

  @override
  String get todayIntentionHint => 'What is today\'s intention?';

  @override
  String get todayPlanDay => 'Plan the day';

  @override
  String todayDoneOf(String done, String total) {
    return '$done of $total done';
  }

  @override
  String get todayNextUp => 'Next up';

  @override
  String get todayThreadTitle => 'Today\'s thread';

  @override
  String get palettePlaceholder => 'Command, search, or ask…';

  @override
  String get paletteActions => 'Actions';

  @override
  String get paletteGoTo => 'Go to';

  @override
  String get paletteCreateTask => 'Create task';

  @override
  String get paletteCreateNote => 'Create note';

  @override
  String get paletteAskAi => 'Ask AI';

  @override
  String get paletteFooter => '↑↓ select · Enter run · Esc close';

  @override
  String get shortcutsTitle => 'Keyboard shortcuts';

  @override
  String get areasConstellation => 'Life constellation';

  @override
  String get projectNextAction => 'Next action';

  @override
  String get financeMonthNet => 'This month, net';

  @override
  String get areaRoomPulse => 'Area pulse';

  @override
  String areaRoomShare(String percent) {
    return '$percent% of your life system';
  }

  @override
  String areaRoomCreated(String date) {
    return 'Created $date';
  }

  @override
  String get areaRoomNext => 'Next action';

  @override
  String get areaRoomAttention => 'Needs attention';

  @override
  String get areaRoomAllClear => 'All clear — nothing needs attention here.';

  @override
  String get areaRoomKpis => 'This room at a glance';

  @override
  String get areaKpiProjects => 'Active projects';

  @override
  String get areaKpiOpenTasks => 'Open tasks';

  @override
  String get areaKpiOverdue => 'Overdue';

  @override
  String get areaKpiDueToday => 'Due today';

  @override
  String get areaKpiGoals => 'Goal progress';

  @override
  String get areaKpiHabits => 'Habits today';

  @override
  String get areaKpiStreak => 'Best streak';

  @override
  String get areaKpiMonthNet => 'Net this Jalali month';

  @override
  String get areaKpiPeople => 'People';

  @override
  String get areaKpiNotes => 'Notes';

  @override
  String get areaKpiEvents => 'Upcoming events';

  @override
  String get areaLensOverview => 'Overview';

  @override
  String get areaLensWork => 'Work';

  @override
  String get areaLensMoney => 'Money';

  @override
  String get areaLensLife => 'Life';

  @override
  String get areaLensTimeline => 'Timeline';

  @override
  String get areaChartActivity => 'Activity — last 12 weeks';

  @override
  String get areaChartFinance => 'Money — last 6 Jalali months';

  @override
  String get areaChartTasks => 'Tasks completed per week';

  @override
  String get areaChartDistribution => 'What lives here';

  @override
  String get areaChartHeatmap => 'Habit check-ins — 12 weeks';

  @override
  String get areaPulseThriving => 'Thriving';

  @override
  String get areaPulseSteady => 'Steady';

  @override
  String get areaPulseStrained => 'Strained';

  @override
  String get areaPulseCritical => 'Critical';

  @override
  String get areaPulseNone =>
      'No signal yet — add something to start the pulse.';

  @override
  String get areaPulseTasks => 'Tasks';

  @override
  String get areaPulseProjects => 'Projects';

  @override
  String get areaPulseGoals => 'Goals';

  @override
  String get areaPulseHabits => 'Habits';

  @override
  String get areaPulseBudget => 'Budget';

  @override
  String get areaAttOverdue => 'Overdue task';

  @override
  String get areaAttDeadline => 'Deadline soon';

  @override
  String get areaAttStalled => 'Stalled project';

  @override
  String get areaAttBudget => 'Budget pressure';

  @override
  String get areaAttStaleContact => 'Not contacted in a while';

  @override
  String get areaAttKr => 'Key result needs a check-in';

  @override
  String get areaAttDueToday => 'Due today';

  @override
  String areaDaysAgo(String days) {
    return '$days days';
  }

  @override
  String areaDaysLeft(String days) {
    return 'in $days days';
  }

  @override
  String get areaEmptyProjects =>
      'No projects here yet — create the first one in this room.';

  @override
  String get areaEmptyGoals =>
      'No goals here yet — set the first outcome for this room.';

  @override
  String get areaEmptyTasks => 'No open tasks — capture the next step.';

  @override
  String get areaEmptyHabits =>
      'No habits here yet — start one small daily check-in.';

  @override
  String get areaEmptyPeople =>
      'No people here yet — add who belongs to this room.';

  @override
  String get areaEmptyNotes =>
      'No notes here yet — write the first thought down.';

  @override
  String get areaEmptyEvents => 'Nothing scheduled in the next two weeks.';

  @override
  String get areaEmptyFinance =>
      'No money movement yet — record the first expense or income.';

  @override
  String get areaEmptyTimeline =>
      'No activity yet — everything you do here will appear.';

  @override
  String get areaMoneyRiver => 'Money river';

  @override
  String get areaBudgetPressure => 'Budget used this month';

  @override
  String get areaEnvelopeProgress => 'Envelopes';

  @override
  String get areaHabitDoneToday => 'Done today';

  @override
  String areaLastContact(String date) {
    return 'Last contact $date';
  }

  @override
  String get areaNeverContacted => 'Never contacted';

  @override
  String areaOpenPromises(String count) {
    return '$count open promises';
  }

  @override
  String areaStalledBadge(String days) {
    return 'Stalled ${days}d';
  }

  @override
  String get areaHealthOnTrack => 'On track';

  @override
  String get areaHealthAtRisk => 'At risk';

  @override
  String get areaHealthDone => 'Done';

  @override
  String get areaTasksBoard => 'Open tasks';

  @override
  String get areaCompleteTask => 'Complete';

  @override
  String get areaArchive => 'Archive area';

  @override
  String get areaUnarchive => 'Unarchive area';

  @override
  String get areaIncomeMonth => 'Income this month';

  @override
  String get areaExpenseMonth => 'Expense this month';

  @override
  String get settingsTokensTitle => 'Access tokens (MCP / API)';

  @override
  String get settingsTokensHint =>
      'Tokens let Muse and other MCP clients read or update your Personal OS. The secret is shown only once.';

  @override
  String get settingsTokensEmpty => 'No access tokens yet.';

  @override
  String get settingsTokenCreate => 'Create token';

  @override
  String get settingsTokenName => 'Token name';

  @override
  String get settingsTokenNameHint => 'e.g. Muse MCP';

  @override
  String get settingsTokenWrite => 'Allow writing (create/update)';

  @override
  String get settingsTokenExpiry => 'Expiry';

  @override
  String get settingsTokenExpiry30 => '30 days';

  @override
  String get settingsTokenExpiry90 => '90 days';

  @override
  String get settingsTokenExpiry365 => '1 year';

  @override
  String get settingsTokenExpiryNever => 'Never';

  @override
  String get settingsTokenCreatedTitle => 'Copy your token now';

  @override
  String get settingsTokenCreatedBody =>
      'This secret is shown only once and cannot be recovered. Paste it into the secure connection page, never into chat.';

  @override
  String get settingsTokenCopy => 'Copy';

  @override
  String get settingsTokenCopied => 'Token copied.';

  @override
  String get settingsTokenRevoke => 'Revoke';

  @override
  String get settingsTokenRevokeTitle => 'Revoke this token?';

  @override
  String get settingsTokenRevokeBody =>
      'Clients using it will immediately lose access.';

  @override
  String get settingsTokenRevoked => 'Token revoked.';

  @override
  String get settingsTokenReadOnly => 'Read only';

  @override
  String get settingsTokenReadWrite => 'Read + write';

  @override
  String get settingsTokenLastUsed => 'Last used';

  @override
  String get settingsTokenNeverUsed => 'Never used';

  @override
  String get settingsTokenExpires => 'Expires';

  @override
  String get settingsTokenInactive => 'Inactive';
}
