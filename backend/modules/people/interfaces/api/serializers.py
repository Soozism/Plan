"""People API serializers."""
from rest_framework import serializers
from shared.domain.value_objects import Timezone
from modules.people.infrastructure.models import (
    Contact, ContactGroup, ContactGroupMember,
    AvailabilityRule, ContactEvent, Interaction
)
from modules.people.domain.enums import (
    RelationshipType, AvailabilityType, ContactEventType,
    InteractionType, ContactEventSource
)


class ContactSerializer(serializers.ModelSerializer):
    # Read views serialize application DTOs (owner_id, tag_ids/category_id)
    # as well as model instances (tags/category relations); support both.
    owner = serializers.UUIDField(source="owner_id", read_only=True)
    tags = serializers.SerializerMethodField()
    tag_ids = serializers.SerializerMethodField()
    category = serializers.SerializerMethodField()
    category_id = serializers.SerializerMethodField()
    area = serializers.SerializerMethodField()
    area_id = serializers.SerializerMethodField()
    area_name = serializers.SerializerMethodField()
    area_color = serializers.SerializerMethodField()
    rollup = serializers.SerializerMethodField()
    cadence_days = serializers.SerializerMethodField()
    cadence_tier = serializers.SerializerMethodField()
    last_touch = serializers.SerializerMethodField()
    next_due = serializers.SerializerMethodField()
    cadence_status = serializers.SerializerMethodField()
    overdue_days = serializers.SerializerMethodField()
    open_promises = serializers.SerializerMethodField()
    birthday_calendar = serializers.SerializerMethodField()
    birthday_jalali_month = serializers.SerializerMethodField()
    birthday_jalali_day = serializers.SerializerMethodField()

    def get_birthday_calendar(self, obj):
        return getattr(obj, "birthday_calendar", None) or "both"

    def get_birthday_jalali_month(self, obj):
        return getattr(obj, "birthday_jalali_month", None)

    def get_birthday_jalali_day(self, obj):
        return getattr(obj, "birthday_jalali_day", None)

    def _cadence(self, obj):
        cached = getattr(obj, "_cadence_cache", None)
        if cached is not None:
            return cached
        try:
            from modules.people.infrastructure.models import Contact as _C
            from modules.relations.application.phase2 import contact_cadence
            contact = obj if hasattr(obj, "_meta") else _C.objects.get(
                id=obj.id, owner_id=obj.owner_id)
            result = contact_cadence(contact.owner, contact)
        except Exception:
            result = {}
        try:
            obj._cadence_cache = result
        except Exception:
            pass
        return result

    def get_cadence_days(self, obj):
        return self._cadence(obj).get("cadence_days")

    def get_cadence_tier(self, obj):
        return self._cadence(obj).get("cadence_tier", "")

    def get_last_touch(self, obj):
        return self._cadence(obj).get("last_touch")

    def get_next_due(self, obj):
        return self._cadence(obj).get("next_due")

    def get_cadence_status(self, obj):
        return self._cadence(obj).get("cadence_status", "dormant")

    def get_overdue_days(self, obj):
        return self._cadence(obj).get("overdue_days", 0)

    def get_open_promises(self, obj):
        return self._cadence(obj).get("open_promises", [])

    def get_area_id(self, obj):
        area_id = getattr(obj, "area_id", None)
        return str(area_id) if area_id else None

    def get_area(self, obj):
        return self.get_area_id(obj)

    def get_area_name(self, obj):
        name = getattr(obj, "area_name", None)
        if name:
            return name
        area = getattr(obj, "area", None) if getattr(obj, "area_id", None) else None
        return getattr(area, "name", None)

    def get_area_color(self, obj):
        color = getattr(obj, "area_color", None)
        if color:
            return color
        area = getattr(obj, "area", None) if getattr(obj, "area_id", None) else None
        return getattr(area, "color", None)

    def get_rollup(self, obj):
        rollup = getattr(obj, "rollup", None)
        if rollup:
            return rollup
        if hasattr(obj, "_meta"):
            from modules.relations.application.rollups import contact_rollup
            return contact_rollup(obj.owner, obj)
        return {}

    def get_tag_ids(self, obj):
        tag_ids = getattr(obj, "tag_ids", None)
        if tag_ids is not None:
            return [str(tag_id) for tag_id in tag_ids]
        tags = getattr(obj, "tags", None)
        if tags is None:
            return []
        if hasattr(tags, "all"):
            return [str(tag.id) for tag in tags.all()]
        return [str(getattr(tag, "id", tag)) for tag in tags]

    def get_tags(self, obj):
        return self.get_tag_ids(obj)

    def get_category_id(self, obj):
        category_id = getattr(obj, "category_id", None)
        if category_id is None:
            category = getattr(obj, "category", None)
            category_id = getattr(category, "id", category)
        return str(category_id) if category_id else None

    def get_category(self, obj):
        return self.get_category_id(obj)

    class Meta:
        model = Contact
        fields = [
            "id", "owner", "first_name", "last_name", "display_name",
            "email", "phone", "address", "birthday", "timezone",
            "relationship_type", "description", "notes", "is_favorite",
            "is_archived", "tags", "tag_ids", "category", "category_id",
            "area", "area_id", "area_name", "area_color", "rollup",
            "cadence_days", "cadence_tier", "last_touch", "next_due",
            "birthday_calendar", "birthday_jalali_month",
            "birthday_jalali_day",
            "cadence_status", "overdue_days", "open_promises",
            "archived_at",
            "created_at", "updated_at",
        ]
        read_only_fields = ["id", "owner", "created_at", "updated_at", "archived_at", "display_name"]


class _ContactWriteSerializer(serializers.ModelSerializer):
    # The frontend draft omits tags/category, but accept them (and the
    # tag_ids/category_id aliases) so assignments are not silently dropped.
    # Owner isolation is enforced in the service layer.
    tag_ids = serializers.ListField(
        child=serializers.UUIDField(), required=False, write_only=True
    )
    category_id = serializers.UUIDField(
        required=False, allow_null=True, write_only=True
    )
    area_id = serializers.UUIDField(
        required=False, allow_null=True, write_only=True
    )
    last_name = serializers.CharField(required=False, allow_blank=True, default="")

    def validate_timezone(self, value):
        try:
            return Timezone(name=value).name
        except ValueError:
            raise serializers.ValidationError(f"Invalid timezone: {value}")


class ContactCreateSerializer(_ContactWriteSerializer):
    class Meta:
        model = Contact
        fields = [
            "first_name", "last_name", "email", "phone", "address",
            "birthday", "timezone", "relationship_type", "description",
            "notes", "is_favorite", "tags", "category", "area",
            "tag_ids", "category_id", "area_id",
            "cadence_days", "cadence_tier", "last_touch_at",
            "birthday_calendar", "birthday_jalali_month",
            "birthday_jalali_day",
        ]


class ContactUpdateSerializer(_ContactWriteSerializer):
    last_name = serializers.CharField(required=False, allow_blank=True)

    class Meta:
        model = Contact
        fields = [
            "first_name", "last_name", "email", "phone", "address",
            "birthday", "timezone", "relationship_type", "description",
            "notes", "is_favorite", "tags", "category", "area",
            "tag_ids", "category_id", "area_id",
            "cadence_days", "cadence_tier", "last_touch_at",
            "birthday_calendar", "birthday_jalali_month",
            "birthday_jalali_day",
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
        if hasattr(obj, "members"):
            return obj.members.filter(
                is_deleted=False, contact__is_deleted=False
            ).count()
        return 0


class ContactGroupCreateSerializer(serializers.ModelSerializer):
    class Meta:
        model = ContactGroup
        fields = ["name", "description", "color"]


class ContactGroupDetailSerializer(ContactGroupSerializer):
    # The model has no ``contacts`` attribute (membership is via
    # ContactGroupMember), so a nested serializer field was silently
    # omitted from the response.
    contacts = serializers.SerializerMethodField()

    class Meta(ContactGroupSerializer.Meta):
        fields = ContactGroupSerializer.Meta.fields + ["contacts"]

    def get_contacts(self, obj):
        members = obj.members.filter(
            is_deleted=False, contact__is_deleted=False
        ).select_related("contact")
        return ContactSerializer([m.contact for m in members], many=True).data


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
    calendar_event_id = serializers.UUIDField(read_only=True, allow_null=True)

    class Meta:
        model = ContactEvent
        fields = [
            "id", "owner", "contact", "title", "description", "event_type",
            "start", "end", "timezone", "all_day", "location", "source",
            "last_confirmed", "calendar_event_id", "created_at", "updated_at",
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