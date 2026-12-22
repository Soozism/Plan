"""People API serializers."""
from rest_framework import serializers
from modules.people.infrastructure.models import (
    Contact, ContactGroup, ContactGroupMember,
    AvailabilityRule, ContactEvent, Interaction
)
from modules.people.domain.enums import (
    RelationshipType, AvailabilityType, ContactEventType,
    InteractionType, ContactEventSource
)


class ContactSerializer(serializers.ModelSerializer):
    # Read views serialize application DTOs (owner_id, no tags/category
    # relations) as well as model instances; support both shapes.
    owner = serializers.UUIDField(source="owner_id", read_only=True)
    tags = serializers.SerializerMethodField()
    category = serializers.SerializerMethodField()

    def get_tags(self, obj):
        tags = getattr(obj, "tags", None)
        if tags is None:
            return []
        return [str(tag.id) for tag in tags.all()]

    def get_category(self, obj):
        category_id = getattr(obj, "category_id", None)
        return str(category_id) if category_id else None

    class Meta:
        model = Contact
        fields = [
            "id", "owner", "first_name", "last_name", "display_name",
            "email", "phone", "address", "birthday", "timezone",
            "relationship_type", "description", "notes", "is_favorite",
            "is_archived", "tags", "category", "archived_at",
            "created_at", "updated_at",
        ]
        read_only_fields = ["id", "owner", "created_at", "updated_at", "archived_at", "display_name"]


class ContactCreateSerializer(serializers.ModelSerializer):
    class Meta:
        model = Contact
        fields = [
            "first_name", "last_name", "email", "phone", "address",
            "birthday", "timezone", "relationship_type", "description",
            "notes", "is_favorite", "tags", "category",
        ]


class ContactUpdateSerializer(serializers.ModelSerializer):
    class Meta:
        model = Contact
        fields = [
            "first_name", "last_name", "email", "phone", "address",
            "birthday", "timezone", "relationship_type", "description",
            "notes", "is_favorite", "tags", "category",
        ]


class ContactGroupSerializer(serializers.ModelSerializer):
    owner = serializers.UUIDField(source="owner_id", read_only=True)
    member_count = serializers.SerializerMethodField()

    class Meta:
        model = ContactGroup
        fields = [
            "id", "owner", "name", "description", "color",
            "member_count", "created_at", "updated_at",
        ]
        read_only_fields = ["id", "owner", "created_at", "updated_at"]

    def get_member_count(self, obj):
        # DTOs carry contact_count; model instances have a members relation.
        contact_count = getattr(obj, "contact_count", None)
        if contact_count is not None:
            return contact_count
        return obj.members.count() if hasattr(obj, "members") else 0


class ContactGroupCreateSerializer(serializers.ModelSerializer):
    class Meta:
        model = ContactGroup
        fields = ["name", "description", "color"]


class ContactGroupDetailSerializer(ContactGroupSerializer):
    contacts = ContactSerializer(many=True, read_only=True)

    class Meta(ContactGroupSerializer.Meta):
        fields = ContactGroupSerializer.Meta.fields + ["contacts"]


class ContactGroupUpdateSerializer(serializers.ModelSerializer):
    class Meta:
        model = ContactGroup
        fields = ["name", "description", "color"]


class ContactGroupMemberSerializer(serializers.ModelSerializer):
    contact = ContactSerializer(read_only=True)

    class Meta:
        model = ContactGroupMember
        fields = ["id", "group", "contact", "created_at"]
        read_only_fields = ["id", "created_at"]


class AvailabilityRuleSerializer(serializers.ModelSerializer):
    # DTOs expose owner_id/contact_id; model instances have those attrs too.
    owner = serializers.UUIDField(source="owner_id", read_only=True)
    contact = serializers.UUIDField(source="contact_id", read_only=True)

    class Meta:
        model = AvailabilityRule
        fields = [
            "id", "owner", "contact", "weekday", "start_time", "end_time",
            "availability_type", "valid_from", "valid_until", "source",
            "created_at", "updated_at",
        ]
        read_only_fields = ["id", "owner", "created_at", "updated_at"]


class ContactEventSerializer(serializers.ModelSerializer):
    owner = serializers.UUIDField(source="owner_id", read_only=True)
    contact = serializers.UUIDField(source="contact_id", read_only=True)

    class Meta:
        model = ContactEvent
        fields = [
            "id", "owner", "contact", "title", "description", "event_type",
            "start", "end", "timezone", "all_day", "location", "source",
            "last_confirmed", "created_at", "updated_at",
        ]
        read_only_fields = ["id", "owner", "created_at", "updated_at", "last_confirmed"]


class ContactEventCreateSerializer(serializers.ModelSerializer):
    class Meta:
        model = ContactEvent
        fields = [
            "contact", "title", "description", "event_type",
            "start", "end", "timezone", "all_day", "location", "source",
        ]


class ContactEventUpdateSerializer(serializers.ModelSerializer):
    class Meta:
        model = ContactEvent
        fields = [
            "title", "description", "event_type",
            "start", "end", "timezone", "all_day", "location", "source",
        ]


class InteractionSerializer(serializers.ModelSerializer):
    owner = serializers.UUIDField(source="owner_id", read_only=True)
    contact = serializers.UUIDField(source="contact_id", read_only=True)
    is_follow_up_due = serializers.SerializerMethodField()

    def get_is_follow_up_due(self, obj):
        # DTOs name it follow_up_due; the model exposes is_follow_up_due.
        value = getattr(obj, "is_follow_up_due", None)
        if value is None:
            value = getattr(obj, "follow_up_due", False)
        return bool(value)

    class Meta:
        model = Interaction
        fields = [
            "id", "owner", "contact", "interaction_type", "title",
            "description", "occurred_at", "follow_up_date", "follow_up_notes",
            "is_follow_up_due", "created_at", "updated_at",
        ]
        read_only_fields = ["id", "owner", "created_at", "updated_at"]


class InteractionCreateSerializer(serializers.ModelSerializer):
    class Meta:
        model = Interaction
        fields = [
            "contact", "interaction_type", "title", "description",
            "occurred_at", "follow_up_date", "follow_up_notes",
        ]


class InteractionUpdateSerializer(serializers.ModelSerializer):
    # InteractionViewSet has no custom update, so the default
    # ModelViewSet update renders this serializer as the PATCH/PUT
    # response; without ``id`` the response could not be matched back
    # to the interaction (the frontend parses a full Interaction).
    class Meta:
        model = Interaction
        fields = [
            "id", "interaction_type", "title", "description",
            "occurred_at", "follow_up_date", "follow_up_notes",
        ]
        read_only_fields = ["id"]


# --- Input serializers ---------------------------------------------------
# The write views build typed application commands, so request payloads must
# be parsed/validated here first. Passing raw JSON strings through (the old
# behaviour) crashed the service layer, e.g. ``command.start_time.hour`` on a
# ``str`` raised AttributeError -> HTTP 500.


class AvailabilityRuleInputSerializer(serializers.Serializer):
    contact = serializers.UUIDField()
    weekday = serializers.IntegerField(min_value=0, max_value=6)
    start_time = serializers.TimeField()
    end_time = serializers.TimeField()
    availability_type = serializers.ChoiceField(
        choices=[e.value for e in AvailabilityType], default=AvailabilityType.FREE.value
    )
    valid_from = serializers.DateField(required=False, allow_null=True)
    valid_until = serializers.DateField(required=False, allow_null=True)
    source = serializers.ChoiceField(
        choices=[e.value for e in ContactEventSource],
        default=ContactEventSource.ASSUMED.value,
    )

    def validate(self, attrs):
        if attrs["end_time"] <= attrs["start_time"]:
            raise serializers.ValidationError("end_time must be after start_time")
        return attrs


class AvailabilityRuleUpdateInputSerializer(serializers.Serializer):
    weekday = serializers.IntegerField(min_value=0, max_value=6, required=False)
    start_time = serializers.TimeField(required=False)
    end_time = serializers.TimeField(required=False)
    availability_type = serializers.ChoiceField(
        choices=[e.value for e in AvailabilityType], required=False
    )
    valid_from = serializers.DateField(required=False, allow_null=True)
    valid_until = serializers.DateField(required=False, allow_null=True)
    source = serializers.ChoiceField(
        choices=[e.value for e in ContactEventSource], required=False
    )


class ContactEventInputSerializer(serializers.Serializer):
    contact = serializers.UUIDField()
    title = serializers.CharField(required=False, allow_blank=True, default="")
    description = serializers.CharField(required=False, allow_blank=True, default="")
    event_type = serializers.ChoiceField(
        choices=[e.value for e in ContactEventType],
        default=ContactEventType.OTHER.value,
    )
    start = serializers.DateTimeField()
    end = serializers.DateTimeField()
    timezone = serializers.CharField(required=False, default="UTC")
    all_day = serializers.BooleanField(required=False, default=False)
    location = serializers.CharField(required=False, allow_blank=True, default="")
    source = serializers.ChoiceField(
        choices=[e.value for e in ContactEventSource],
        default=ContactEventSource.ASSUMED.value,
    )

    def validate(self, attrs):
        if attrs["end"] <= attrs["start"]:
            raise serializers.ValidationError("end must be after start")
        return attrs


class ContactEventUpdateInputSerializer(serializers.Serializer):
    title = serializers.CharField(required=False, allow_blank=True)
    description = serializers.CharField(required=False, allow_blank=True)
    event_type = serializers.ChoiceField(
        choices=[e.value for e in ContactEventType], required=False
    )
    start = serializers.DateTimeField(required=False)
    end = serializers.DateTimeField(required=False)
    timezone = serializers.CharField(required=False)
    all_day = serializers.BooleanField(required=False)
    location = serializers.CharField(required=False, allow_blank=True)
    source = serializers.ChoiceField(
        choices=[e.value for e in ContactEventSource], required=False
    )
    last_confirmed = serializers.DateTimeField(required=False, allow_null=True)


class InteractionInputSerializer(serializers.Serializer):
    contact = serializers.UUIDField()
    interaction_type = serializers.ChoiceField(
        choices=[e.value for e in InteractionType],
        default=InteractionType.NOTE.value,
    )
    title = serializers.CharField(required=False, allow_blank=True, default="")
    description = serializers.CharField(required=False, allow_blank=True, default="")
    occurred_at = serializers.DateTimeField(required=False, allow_null=True)
    follow_up_date = serializers.DateField(required=False, allow_null=True)
    follow_up_notes = serializers.CharField(required=False, allow_blank=True, default="")


class MutualAvailabilitySerializer(serializers.Serializer):
    start = serializers.DateTimeField()
    end = serializers.DateTimeField()
    duration_minutes = serializers.IntegerField()
    contact_availabilities = serializers.DictField(child=serializers.CharField())