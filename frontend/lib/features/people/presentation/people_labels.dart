import '../../../app/localization/generated/app_localizations.dart';
import '../../../core/design_system/components/surfaces.dart';
import '../domain/contact.dart';

String relationshipTypeLabel(AppLocalizations l10n, RelationshipType value) =>
    switch (value) {
      RelationshipType.family => l10n.peopleRelationshipFamily,
      RelationshipType.friend => l10n.peopleRelationshipFriend,
      RelationshipType.colleague => l10n.peopleRelationshipColleague,
      RelationshipType.client => l10n.peopleRelationshipClient,
      RelationshipType.vendor => l10n.peopleRelationshipVendor,
      RelationshipType.other => l10n.peopleRelationshipOther,
    };

BadgeTone relationshipTypeTone(RelationshipType value) => switch (value) {
      RelationshipType.family => BadgeTone.info,
      RelationshipType.friend => BadgeTone.success,
      RelationshipType.colleague => BadgeTone.accent,
      RelationshipType.client => BadgeTone.warning,
      RelationshipType.vendor => BadgeTone.neutral,
      RelationshipType.other => BadgeTone.neutral,
    };

String interactionTypeLabel(AppLocalizations l10n, InteractionType value) =>
    switch (value) {
      InteractionType.call => l10n.peopleInteractionTypeCall,
      InteractionType.meeting => l10n.peopleInteractionTypeMeeting,
      InteractionType.message => l10n.peopleInteractionTypeMessage,
      InteractionType.note => l10n.peopleInteractionTypeNote,
      InteractionType.followUp => l10n.peopleInteractionTypeFollowUp,
      InteractionType.other => l10n.peopleInteractionTypeOther,
    };

BadgeTone interactionTypeTone(InteractionType value) => switch (value) {
      InteractionType.call => BadgeTone.info,
      InteractionType.meeting => BadgeTone.accent,
      InteractionType.message => BadgeTone.success,
      InteractionType.note => BadgeTone.neutral,
      InteractionType.followUp => BadgeTone.warning,
      InteractionType.other => BadgeTone.neutral,
    };

String contactEventTypeLabel(AppLocalizations l10n, ContactEventType value) =>
    switch (value) {
      ContactEventType.meeting => l10n.peopleEventTypeMeeting,
      ContactEventType.appointment => l10n.peopleEventTypeAppointment,
      ContactEventType.workSchedule => l10n.peopleEventTypeWorkSchedule,
      ContactEventType.personalEvent => l10n.peopleEventTypePersonalEvent,
      ContactEventType.holiday => l10n.peopleEventTypeHoliday,
      ContactEventType.other => l10n.peopleEventTypeOther,
    };

BadgeTone contactEventTypeTone(ContactEventType value) => switch (value) {
      ContactEventType.meeting => BadgeTone.accent,
      ContactEventType.appointment => BadgeTone.info,
      ContactEventType.workSchedule => BadgeTone.neutral,
      ContactEventType.personalEvent => BadgeTone.success,
      ContactEventType.holiday => BadgeTone.warning,
      ContactEventType.other => BadgeTone.neutral,
    };

String eventSourceLabel(AppLocalizations l10n, ContactEventSource value) =>
    switch (value) {
      ContactEventSource.confirmed => l10n.peopleSourceConfirmed,
      ContactEventSource.estimated => l10n.peopleSourceEstimated,
      ContactEventSource.assumed => l10n.peopleSourceAssumed,
    };

BadgeTone eventSourceTone(ContactEventSource value) => switch (value) {
      ContactEventSource.confirmed => BadgeTone.success,
      ContactEventSource.estimated => BadgeTone.warning,
      ContactEventSource.assumed => BadgeTone.neutral,
    };

String availabilityTypeLabel(AppLocalizations l10n, AvailabilityType value) =>
    switch (value) {
      AvailabilityType.free => l10n.peopleAvailabilityFree,
      AvailabilityType.busy => l10n.peopleAvailabilityBusy,
      AvailabilityType.unknown => l10n.peopleAvailabilityUnknown,
    };

BadgeTone availabilityTypeTone(AvailabilityType value) => switch (value) {
      AvailabilityType.free => BadgeTone.success,
      AvailabilityType.busy => BadgeTone.error,
      AvailabilityType.unknown => BadgeTone.neutral,
    };

/// `weekday` is 0=Monday .. 6=Sunday, matching the backend.
String weekdayLabel(AppLocalizations l10n, int weekday) => switch (weekday) {
      0 => l10n.peopleWeekdayMonday,
      1 => l10n.peopleWeekdayTuesday,
      2 => l10n.peopleWeekdayWednesday,
      3 => l10n.peopleWeekdayThursday,
      4 => l10n.peopleWeekdayFriday,
      5 => l10n.peopleWeekdaySaturday,
      6 => l10n.peopleWeekdaySunday,
      _ => l10n.peopleWeekdayMonday,
    };
