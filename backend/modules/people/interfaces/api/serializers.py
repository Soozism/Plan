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
    tags = serializers.PrimaryKeyRelatedField(many=True, read_only=True)
    category = serializers.PrimaryKeyRelatedField(read_only=True)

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
    member_count = serializers.SerializerMethodField()

    class Meta:
        model = ContactGroup
        fields = [
            "id", "owner", "name", "description", "color",
            "member_count", "created_at", "updated_at",
        ]
        read_only_fields = ["id", "owner", "created_at", "updated_at"]

    def get_member_count(self, obj):
        return obj.members.count()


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
    class Meta:
        model = AvailabilityRule
        fields = [
            "id", "owner", "contact", "weekday", "start_time", "end_time",
            "availability_type", "valid_from", "valid_until", "source",
            "created_at", "updated_at",
        ]
        read_only_fields = ["id", "owner", "created_at", "updated_at"]


class ContactEventSerializer(serializers.ModelSerializer):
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
    is_follow_up_due = serializers.BooleanField(read_only=True)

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
    class Meta:
        model = Interaction
        fields = [
            "interaction_type", "title", "description",
            "occurred_at", "follow_up_date", "follow_up_notes",
        ]


class MutualAvailabilitySerializer(serializers.Serializer):
    start = serializers.DateTimeField()
    end = serializers.DateTimeField()
    duration_minutes = serializers.IntegerField()
    contact_availabilities = serializers.DictField(child=serializers.CharField())