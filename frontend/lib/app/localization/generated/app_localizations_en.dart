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
      'Some overview widgets are waiting on backend endpoints that aren\'t implemented yet.';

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
      'Conversations, streaming answers and tool approvals.';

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
      'Record audio, transcribe it and run interpreted commands.';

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
      'Live summaries from Planner, Finance, Habits and Goals.';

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
}
