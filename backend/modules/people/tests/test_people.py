"""Tests for people module."""
import pytest
from datetime import datetime, date, time, timedelta
from django.utils import timezone
from modules.people.infrastructure.models import (
    Contact, ContactGroup, ContactGroupMember,
    AvailabilityRule, ContactEvent, Interaction
)
from modules.people.domain.enums import (
    RelationshipType, AvailabilityType, ContactEventType,
    InteractionType, ContactEventSource
)
from modules.people.application.services import (
    ContactService, AvailabilityService, ContactEventService,
    InteractionService, ContactSummaryService
)
from modules.people.application.commands import *
from modules.people.application.queries import *

UserModel = None


@pytest.fixture
def user(db):
    from django.contrib.auth import get_user_model
    return get_user_model().objects.create_user(
        email="test@example.com",
        password="testpassword123",
    )


@pytest.mark.django_db
class TestContactModel:
    """Test Contact model."""

    def test_create_contact(self, user):
        contact = Contact.objects.create(
            owner=user,
            first_name="John",
            last_name="Doe",
            email="john@example.com",
            phone="+1234567890",
            relationship_type=RelationshipType.FRIEND,
        )
        assert contact.first_name == "John"
        assert contact.last_name == "Doe"
        assert contact.display_name == "John Doe"
        assert contact.relationship_type == RelationshipType.FRIEND
        assert contact.owner == user

    def test_contact_display_name_auto(self, user):
        contact = Contact.objects.create(owner=user, first_name="Jane", last_name="Smith")
        assert contact.display_name == "Jane Smith"

    def test_contact_archive(self, user):
        contact = Contact.objects.create(owner=user, first_name="Test", last_name="User")
        assert contact.archived_at is None

        contact.archive()
        assert contact.archived_at is not None
        assert contact.is_archived is True

        contact.unarchive()
        assert contact.archived_at is None
        assert contact.is_archived is False


@pytest.mark.django_db
class TestContactGroup:
    """Test ContactGroup model."""

    def test_create_group(self, user):
        group = ContactGroup.objects.create(
            owner=user,
            name="Family",
            description="Family members",
            color="#ff0000",
        )
        assert group.name == "Family"
        assert group.color == "#ff0000"
        assert group.owner == user

    def test_group_members(self, user):
        group = ContactGroup.objects.create(owner=user, name="Work")
        contact1 = Contact.objects.create(owner=user, first_name="Alice", last_name="Smith")
        contact2 = Contact.objects.create(owner=user, first_name="Bob", last_name="Jones")

        group.add_contact(contact1.id)
        group.add_contact(contact2.id)

        assert contact1.id in group.contact_ids
        assert contact2.id in group.contact_ids
        assert len(group.contact_ids) == 2

        group.remove_contact(contact1.id)
        assert contact1.id not in group.contact_ids
        assert len(group.contact_ids) == 1


@pytest.mark.django_db
class TestAvailabilityRule:
    """Test AvailabilityRule model."""

    def test_create_availability_rule(self, user):
        contact = Contact.objects.create(owner=user, first_name="John", last_name="Doe")
        rule = AvailabilityRule.objects.create(
            owner=user,
            contact=contact,
            weekday=0,  # Monday
            start_time=time(9, 0),
            end_time=time(17, 0),
            availability_type=AvailabilityType.FREE,
        )
        assert rule.weekday == 0
        assert rule.start_time == time(9, 0)
        assert rule.end_time == time(17, 0)
        assert rule.availability_type == AvailabilityType.FREE
        assert rule.contact == contact

    def test_availability_rule_is_valid_on(self, user):
        contact = Contact.objects.create(owner=user, first_name="John", last_name="Doe")
        rule = AvailabilityRule.objects.create(
            owner=user,
            contact=contact,
            weekday=0,  # Monday
            start_time=time(9, 0),
            end_time=time(17, 0),
        )
        monday = date(2024, 1, 1)  # Monday
        tuesday = date(2024, 1, 2)  # Tuesday

        assert rule.is_valid_on(monday) is True
        assert rule.is_valid_on(tuesday) is False

    def test_availability_rule_date_range(self, user):
        contact = Contact.objects.create(owner=user, first_name="John", last_name="Doe")
        rule = AvailabilityRule.objects.create(
            owner=user,
            contact=contact,
            weekday=0,
            start_time=time(9, 0),
            end_time=time(17, 0),
            valid_from=date(2024, 1, 1),
            valid_until=date(2024, 12, 31),
        )
        assert rule.is_valid_on(date(2024, 1, 1)) is True  # Monday in range
        assert rule.is_valid_on(date(2023, 12, 25)) is False  # Before valid_from
        assert rule.is_valid_on(date(2025, 1, 6)) is False  # After valid_until


@pytest.mark.django_db
class TestContactEvent:
    """Test ContactEvent model."""

    def test_create_contact_event(self, user):
        contact = Contact.objects.create(owner=user, first_name="Jane", last_name="Doe")
        start = timezone.now() + timedelta(hours=1)
        end = start + timedelta(hours=2)

        event = ContactEvent.objects.create(
            owner=user,
            contact=contact,
            title="Meeting",
            description="Project discussion",
            event_type=ContactEventType.MEETING,
            start=start,
            end=end,
        )
        assert event.title == "Meeting"
        assert event.event_type == ContactEventType.MEETING
        assert event.duration == timedelta(hours=2)

    def test_contact_event_confirm(self, user):
        contact = Contact.objects.create(owner=user, first_name="Jane", last_name="Doe")
        event = ContactEvent.objects.create(
            owner=user,
            contact=contact,
            title="Meeting",
            start=timezone.now() + timedelta(hours=1),
            end=timezone.now() + timedelta(hours=2),
            source=ContactEventSource.ASSUMED,
        )
        assert event.source == ContactEventSource.ASSUMED

        event.confirm()
        assert event.source == ContactEventSource.CONFIRMED
        assert event.last_confirmed is not None


@pytest.mark.django_db
class TestInteraction:
    """Test Interaction model."""

    def test_create_interaction(self, user):
        contact = Contact.objects.create(owner=user, first_name="John", last_name="Doe")
        interaction = Interaction.objects.create(
            owner=user,
            contact=contact,
            interaction_type=InteractionType.CALL,
            title="Phone call",
            description="Discussed project timeline",
        )
        assert interaction.title == "Phone call"
        assert interaction.interaction_type == InteractionType.CALL

    def test_follow_up_due(self, user):
        contact = Contact.objects.create(owner=user, first_name="Jane", last_name="Doe")
        past_date = date.today() - timedelta(days=1)
        future_date = date.today() + timedelta(days=1)

        interaction1 = Interaction.objects.create(
            owner=user,
            contact=contact,
            interaction_type=InteractionType.NOTE,
            follow_up_date=past_date,
        )
        interaction2 = Interaction.objects.create(
            owner=user,
            contact=contact,
            interaction_type=InteractionType.NOTE,
            follow_up_date=future_date,
        )
        interaction3 = Interaction.objects.create(
            owner=user,
            contact=contact,
            interaction_type=InteractionType.NOTE,
            follow_up_date=None,
        )

        assert interaction1.is_follow_up_due is True
        assert interaction2.is_follow_up_due is False
        assert interaction3.is_follow_up_due is False


@pytest.mark.django_db
class TestContactService:
    """Test ContactService."""

    def test_create_contact(self, user):
        service = ContactService()
        command = CreateContactCommand(
            owner_id=user.id,
            first_name="New",
            last_name="Contact",
            email="new@example.com",
            relationship_type=RelationshipType.COLLEAGUE,
        )
        contact_dto = service.create_contact(command)

        assert contact_dto.first_name == "New"
        assert contact_dto.last_name == "Contact"
        assert contact_dto.email == "new@example.com"
        assert contact_dto.relationship_type == RelationshipType.COLLEAGUE
        assert contact_dto.owner_id == user.id

    def test_update_contact(self, user):
        service = ContactService()
        command = CreateContactCommand(owner_id=user.id, first_name="Original")
        contact_dto = service.create_contact(command)

        update_cmd = UpdateContactCommand(
            contact_id=contact_dto.id,
            owner_id=user.id,
            first_name="Updated",
            email="updated@example.com",
        )
        updated = service.update_contact(update_cmd)

        assert updated.first_name == "Updated"
        assert updated.email == "updated@example.com"

    def test_archive_unarchive_contact(self, user):
        service = ContactService()
        command = CreateContactCommand(owner_id=user.id, first_name="To Archive")
        contact_dto = service.create_contact(command)

        archive_cmd = ArchiveContactCommand(contact_id=contact_dto.id, owner_id=user.id)
        archived = service.archive_contact(archive_cmd)
        assert archived.is_archived is True

        unarchive_cmd = UnarchiveContactCommand(contact_id=contact_dto.id, owner_id=user.id)
        unarchived = service.unarchive_contact(unarchive_cmd)
        assert unarchived.is_archived is False


@pytest.mark.django_db
class TestAvailabilityService:
    """Test AvailabilityService."""

    def test_create_availability_rule(self, user):
        service = AvailabilityService()
        contact = Contact.objects.create(owner=user, first_name="John", last_name="Doe")

        command = CreateAvailabilityRuleCommand(
            owner_id=user.id,
            contact_id=contact.id,
            weekday=0,  # Monday
            start_time=time(9, 0),
            end_time=time(17, 0),
            availability_type=AvailabilityType.FREE,
        )
        rule_dto = service.create_availability_rule(command)

        assert rule_dto.weekday == 0
        assert rule_dto.start_time == time(9, 0)
        assert rule_dto.end_time == time(17, 0)
        assert rule_dto.availability_type == AvailabilityType.FREE

    def test_list_availability_rules(self, user):
        service = AvailabilityService()
        contact = Contact.objects.create(owner=user, first_name="John", last_name="Doe")

        for weekday in [0, 1, 2]:
            command = CreateAvailabilityRuleCommand(
                owner_id=user.id,
                contact_id=contact.id,
                weekday=weekday,
                start_time=time(9, 0),
                end_time=time(17, 0),
            )
            service.create_availability_rule(command)

        query = GetAvailabilityRulesQuery(owner_id=user.id, contact_id=contact.id)
        response = service.list_availability_rules(query)

        assert response.total == 3


@pytest.mark.django_db
class TestContactEventService:
    """Test ContactEventService."""

    def test_create_event(self, user):
        service = ContactEventService()
        contact = Contact.objects.create(owner=user, first_name="Jane", last_name="Doe")
        start = timezone.now() + timedelta(hours=1)
        end = start + timedelta(hours=2)

        command = CreateContactEventCommand(
            owner_id=user.id,
            contact_id=contact.id,
            title="Team Meeting",
            event_type=ContactEventType.MEETING,
            start=start,
            end=end,
        )
        event_dto = service.create_event(command)

        assert event_dto.title == "Team Meeting"
        assert event_dto.event_type == ContactEventType.MEETING

    def test_confirm_event(self, user):
        service = ContactEventService()
        contact = Contact.objects.create(owner=user, first_name="Jane", last_name="Doe")
        start = timezone.now() + timedelta(hours=1)
        end = start + timedelta(hours=2)

        command = CreateContactEventCommand(
            owner_id=user.id,
            contact_id=contact.id,
            title="Meeting",
            start=start,
            end=end,
            source=ContactEventSource.ASSUMED,
        )
        event_dto = service.create_event(command)
        assert event_dto.source == ContactEventSource.ASSUMED

        confirm_cmd = ConfirmContactEventCommand(event_id=event_dto.id, owner_id=user.id)
        confirmed = service.confirm_event(confirm_cmd)
        assert confirmed.source == ContactEventSource.CONFIRMED


@pytest.mark.django_db
class TestInteractionService:
    """Test InteractionService."""

    def test_create_interaction(self, user):
        service = InteractionService()
        contact = Contact.objects.create(owner=user, first_name="John", last_name="Doe")

        command = CreateInteractionCommand(
            owner_id=user.id,
            contact_id=contact.id,
            interaction_type=InteractionType.CALL,
            title="Phone call",
            description="Discussed project",
        )
        interaction_dto = service.create_interaction(command)

        assert interaction_dto.title == "Phone call"
        assert interaction_dto.interaction_type == InteractionType.CALL

    def test_follow_up_due(self, user):
        service = InteractionService()
        contact = Contact.objects.create(owner=user, first_name="Jane", last_name="Doe")

        past_date = date.today() - timedelta(days=1)
        command = CreateInteractionCommand(
            owner_id=user.id,
            contact_id=contact.id,
            interaction_type=InteractionType.NOTE,
            follow_up_date=past_date,
        )
        interaction_dto = service.create_interaction(command)

        assert interaction_dto.follow_up_due is True


@pytest.mark.django_db
class TestContactSummaryService:
    """Test ContactSummaryService."""

    def test_get_contact_summary(self, user):
        service = ContactSummaryService()
        contact = Contact.objects.create(owner=user, first_name="John", last_name="Doe")
        ContactEvent.objects.create(
            owner=user, contact=contact, title="Event 1",
            start=timezone.now() + timedelta(hours=1),
            end=timezone.now() + timedelta(hours=2),
        )
        Interaction.objects.create(
            owner=user, contact=contact,
            interaction_type=InteractionType.NOTE,
            title="Note 1",
        )

        query = GetContactSummaryQuery(contact_id=contact.id, owner_id=user.id)
        summary = service.get_contact_summary(query)

        assert summary.contact.id == contact.id
        assert len(summary.upcoming_events) >= 1
        assert len(summary.recent_interactions) >= 1
        assert summary.total_interactions >= 1


@pytest.mark.django_db
class TestPeopleInputParsing:
    """Regression: raw JSON strings must be parsed before the typed service.

    Previously the views passed ``request.data`` strings straight into the
    commands and the service crashed on ``command.start_time.hour`` (500).
    """

    def test_availability_input_serializer_parses_times(self):
        import uuid as uuid_module

        from modules.people.interfaces.api.serializers import (
            AvailabilityRuleInputSerializer,
        )

        serializer = AvailabilityRuleInputSerializer(data={
            "contact": str(uuid_module.uuid4()),
            "weekday": 1,
            "start_time": "09:00:00",
            "end_time": "17:00:00",
            "valid_from": "2026-01-01",
        })
        assert serializer.is_valid(), serializer.errors
        assert serializer.validated_data["start_time"] == time(9, 0)
        assert serializer.validated_data["end_time"] == time(17, 0)
        assert serializer.validated_data["valid_from"] == date(2026, 1, 1)

    def test_create_availability_rule_via_api_with_string_times(self, user):
        from rest_framework.test import APIClient

        contact = Contact.objects.create(owner=user, first_name="Ada")
        client = APIClient()
        client.force_authenticate(user=user)
        response = client.post(
            "/api/v1/people/availability-rules/",
            {
                "contact": str(contact.id),
                "weekday": 1,
                "start_time": "09:00:00",
                "end_time": "17:00:00",
            },
            format="json",
        )
        assert response.status_code == 201, response.content
        rule = AvailabilityRule.objects.get(contact=contact)
        assert rule.start_time == time(9, 0)
        assert rule.end_time == time(17, 0)

    def test_invalid_time_is_400_not_500(self, user):
        from rest_framework.test import APIClient

        contact = Contact.objects.create(owner=user, first_name="Ada")
        client = APIClient()
        client.force_authenticate(user=user)
        response = client.post(
            "/api/v1/people/availability-rules/",
            {
                "contact": str(contact.id),
                "weekday": 1,
                "start_time": "not-a-time",
                "end_time": "17:00:00",
            },
            format="json",
        )
        assert response.status_code == 400


@pytest.mark.django_db
class TestInteractionPatchResponseId:
    """Regression: PATCH /people/interactions/{id}/ lacked ``id``.

    InteractionViewSet has no custom update, so the default
    ModelViewSet update rendered InteractionUpdateSerializer, whose
    fields did not include ``id``.
    """

    def test_patch_interaction_response_includes_id(self, user):
        from rest_framework.test import APIClient

        contact = Contact.objects.create(owner=user, first_name="Ada")
        interaction = Interaction.objects.create(
            owner=user,
            contact=contact,
            interaction_type=InteractionType.CALL,
            title="Before",
        )
        client = APIClient()
        client.force_authenticate(user=user)

        response = client.patch(
            f"/api/v1/people/interactions/{interaction.id}/",
            {"title": "After"},
            format="json",
        )

        assert response.status_code == 200, response.content
        assert response.data["id"] == str(interaction.id)
        assert response.data["title"] == "After"
        interaction.refresh_from_db()
        assert interaction.title == "After"


@pytest.mark.django_db
class TestPeopleListApiRegression:
    """Regression: paginated people lists 500'd (missing repo.paginate).

    ``GET /api/v1/people/contacts/?page=1&page_size=100`` raised
    ``AttributeError: 'ContactRepository' object has no attribute
    'paginate'`` in production; the same applied to groups,
    interactions and contact events. There were no API list tests.
    """

    def _client(self, user):
        from rest_framework.test import APIClient

        client = APIClient()
        client.force_authenticate(user=user)
        return client

    def _other_user(self):
        from django.contrib.auth import get_user_model

        return get_user_model().objects.create_user(
            email="other@example.com", password="password123"
        )

    def test_contacts_list_exact_frontend_url_empty(self, user):
        response = self._client(user).get(
            "/api/v1/people/contacts/?page=1&page_size=100"
        )
        assert response.status_code == 200, response.content
        assert response.data["items"] == []
        assert response.data["total"] == 0
        assert response.data["page_size"] == 100

    def test_contacts_list_populated_includes_tag_ids_and_category(self, user):
        # Unified canonical tag/category live in core (feature 3).
        from modules.core.infrastructure.models import Category, Tag

        tag = Tag.objects.create(owner=user, name="vip")
        category = Category.objects.create(owner=user, name="clients")
        contact = Contact.objects.create(
            owner=user, first_name="Ali", last_name="Rezaei", category=category
        )
        contact.tags.add(tag)

        response = self._client(user).get(
            "/api/v1/people/contacts/?page=1&page_size=100"
        )
        assert response.status_code == 200, response.content
        assert response.data["total"] == 1
        item = response.data["items"][0]
        assert [str(t) for t in item["tag_ids"]] == [str(tag.id)]
        assert str(item["category_id"]) == str(category.id)
        assert str(item["category"]) == str(category.id)

    def test_contacts_list_owner_isolation(self, user):
        other = self._other_user()
        Contact.objects.create(owner=user, first_name="Mine")
        Contact.objects.create(owner=other, first_name="Theirs")

        response = self._client(user).get(
            "/api/v1/people/contacts/?page=1&page_size=100"
        )
        assert response.status_code == 200, response.content
        names = [item["first_name"] for item in response.data["items"]]
        assert names == ["Mine"]

    def test_groups_interactions_events_availability_lists(self, user):
        contact = Contact.objects.create(owner=user, first_name="Ada")
        ContactGroup.objects.create(owner=user, name="Friends")
        Interaction.objects.create(
            owner=user, contact=contact,
            interaction_type=InteractionType.CALL, title="Call",
        )
        ContactEvent.objects.create(
            owner=user, contact=contact, title="Lunch",
            start=timezone.now(), end=timezone.now() + timedelta(hours=1),
        )
        AvailabilityRule.objects.create(
            owner=user, contact=contact, weekday=0,
            start_time=time(9, 0), end_time=time(17, 0),
        )
        client = self._client(user)
        for url in (
            "/api/v1/people/contact-groups/?page=1&page_size=100",
            f"/api/v1/people/interactions/?contact_id={contact.id}&page=1&page_size=100",
            f"/api/v1/people/contact-events/?contact_id={contact.id}&page=1&page_size=100",
            f"/api/v1/people/availability-rules/?contact_id={contact.id}&page=1&page_size=100",
        ):
            response = client.get(url)
            assert response.status_code == 200, (url, response.content)
            assert response.data["total"] == 1, url
            assert response.data["page_size"] == 100, url

    def test_contacts_list_invalid_params_are_400_not_500(self, user):
        client = self._client(user)
        for url in (
            "/api/v1/people/contacts/?relationship_type=alien",
            "/api/v1/people/contacts/?ordering=nope",
            "/api/v1/people/contacts/?page=abc&page_size=xyz",
            "/api/v1/people/contacts/?is_favorite=maybe",
            "/api/v1/people/interactions/?contact_id=not-a-uuid",
        ):
            response = client.get(url)
            assert response.status_code == 400, (url, response.content)
        # Comma-separated ordering is valid DRF convention.
        response = client.get(
            "/api/v1/people/contacts/?ordering=last_name,first_name"
        )
        assert response.status_code == 200, response.content

    def test_contact_create_invalid_enum_and_birthday_are_400(self, user):
        client = self._client(user)
        response = client.post(
            "/api/v1/people/contacts/",
            {"first_name": "Ada", "relationship_type": "alien"},
            format="json",
        )
        assert response.status_code == 400, response.content
        response = client.post(
            "/api/v1/people/contacts/",
            {"first_name": "Ada", "birthday": "not-a-date"},
            format="json",
        )
        assert response.status_code == 400, response.content

    def test_group_duplicate_is_409_and_patch_works(self, user):
        client = self._client(user)
        response = client.post(
            "/api/v1/people/contact-groups/", {"name": "Friends"}, format="json"
        )
        assert response.status_code == 201, response.content
        group_id = response.data["id"]
        response = client.post(
            "/api/v1/people/contact-groups/", {"name": "Friends"}, format="json"
        )
        assert response.status_code == 409, response.content
        response = client.patch(
            f"/api/v1/people/contact-groups/{group_id}/",
            {"description": "Close friends"},
            format="json",
        )
        assert response.status_code == 200, response.content
        assert response.data["description"] == "Close friends"

    def test_group_detail_includes_contacts(self, user):
        contact = Contact.objects.create(owner=user, first_name="Ada")
        group = ContactGroup.objects.create(owner=user, name="Friends")
        group.add_contact(contact.id)
        response = self._client(user).get(
            f"/api/v1/people/contact-groups/{group.id}/"
        )
        assert response.status_code == 200, response.content
        assert [c["id"] for c in response.data["contacts"]] == [str(contact.id)]
        assert response.data["member_count"] == 1

    def test_contact_event_and_availability_rule_patch_work(self, user):
        contact = Contact.objects.create(owner=user, first_name="Ada")
        event = ContactEvent.objects.create(
            owner=user, contact=contact, title="Lunch",
            start=timezone.now(), end=timezone.now() + timedelta(hours=1),
        )
        rule = AvailabilityRule.objects.create(
            owner=user, contact=contact, weekday=0,
            start_time=time(9, 0), end_time=time(17, 0),
            availability_type="busy",
        )
        client = self._client(user)
        response = client.patch(
            f"/api/v1/people/contact-events/{event.id}/",
            {"title": "Dinner"},
            format="json",
        )
        assert response.status_code == 200, response.content
        assert response.data["title"] == "Dinner"
        # Patching only start_time must work (previously required both
        # and then crashed on increment_version).
        response = client.patch(
            f"/api/v1/people/availability-rules/{rule.id}/",
            {"start_time": "10:00:00"},
            format="json",
        )
        assert response.status_code == 200, response.content
        assert response.data["start_time"] == "10:00:00"
        assert response.data["availability_type"] == "busy"

    def test_mutual_availability_returns_common_slots(self, user):
        contact = Contact.objects.create(owner=user, first_name="Ada")
        # 2026-12-21 is a Monday (weekday 0).
        AvailabilityRule.objects.create(
            owner=user, contact=contact, weekday=0,
            start_time=time(9, 0), end_time=time(12, 0),
            availability_type="free",
        )
        response = self._client(user).get(
            "/api/v1/people/availability/mutual/"
            f"?contact_ids={contact.id}"
            "&start_date=2026-12-21&end_date=2026-12-21&duration=60"
        )
        assert response.status_code == 200, response.content
        assert len(response.data) == 3

    def test_contact_patch_other_owner_is_404(self, user):
        other = self._other_user()
        contact = Contact.objects.create(owner=other, first_name="Theirs")
        response = self._client(user).patch(
            f"/api/v1/people/contacts/{contact.id}/",
            {"first_name": "Hacked"},
            format="json",
        )
        assert response.status_code == 404, response.content
