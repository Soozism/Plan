"""
Identity API serializers.
"""
from rest_framework import serializers
from django.contrib.auth import get_user_model
from shared.domain.value_objects import Timezone
from modules.identity.infrastructure.models import PersonalAccessToken, User, UserSession
from modules.identity.application.services import IdentityService

UserModel = get_user_model()


class UserSerializer(serializers.ModelSerializer):
    """User serializer."""
    full_name = serializers.CharField(source="get_full_name", read_only=True)

    class Meta:
        model = UserModel
        fields = [
            "id", "email", "first_name", "last_name", "full_name",
            "is_active", "is_verified", "is_staff",
            "timezone", "locale", "avatar",
            "last_login", "date_joined",
        ]
        read_only_fields = [
            "id", "is_active", "is_verified", "is_staff",
            "last_login", "date_joined",
        ]

    def validate_email(self, value):
        value = value.strip().lower()
        qs = UserModel.objects.filter(email__iexact=value)
        if self.instance is not None:
            qs = qs.exclude(pk=self.instance.pk)
        if qs.exists():
            raise serializers.ValidationError(
                "A user with this email already exists."
            )
        return value

    def validate_timezone(self, value):
        try:
            return Timezone(name=value).name
        except ValueError:
            raise serializers.ValidationError(f"Invalid timezone: {value}")

    def update(self, instance, validated_data):
        # A changed email is unverified until proven again.
        new_email = validated_data.get("email")
        if new_email and new_email.lower() != instance.email.lower():
            instance.is_verified = False
        return super().update(instance, validated_data)


class UserRegistrationSerializer(serializers.Serializer):
    """User registration serializer."""
    email = serializers.EmailField()
    password = serializers.CharField(write_only=True, min_length=8)
    password_confirm = serializers.CharField(write_only=True)
    first_name = serializers.CharField(max_length=150, required=False, allow_blank=True)
    last_name = serializers.CharField(max_length=150, required=False, allow_blank=True)

    def validate(self, attrs):
        if attrs["password"] != attrs["password_confirm"]:
            raise serializers.ValidationError({"password_confirm": "Passwords do not match"})
        return attrs

    def create(self, validated_data):
        validated_data.pop("password_confirm")
        service = IdentityService()
        return service.register_user(**validated_data)


class UserLoginSerializer(serializers.Serializer):
    """User login serializer."""
    email = serializers.EmailField()
    password = serializers.CharField(write_only=True)


class PasswordChangeSerializer(serializers.Serializer):
    """Password change serializer."""
    current_password = serializers.CharField(write_only=True)
    new_password = serializers.CharField(write_only=True, min_length=8)
    new_password_confirm = serializers.CharField(write_only=True)

    def validate(self, attrs):
        if attrs["new_password"] != attrs["new_password_confirm"]:
            raise serializers.ValidationError({"new_password_confirm": "Passwords do not match"})
        return attrs


class PasswordResetRequestSerializer(serializers.Serializer):
    """Password reset request serializer."""
    email = serializers.EmailField()


class PasswordResetConfirmSerializer(serializers.Serializer):
    """Password reset confirmation serializer."""
    token = serializers.CharField()
    new_password = serializers.CharField(write_only=True, min_length=8)
    new_password_confirm = serializers.CharField(write_only=True)

    def validate(self, attrs):
        if attrs["new_password"] != attrs["new_password_confirm"]:
            raise serializers.ValidationError({"new_password_confirm": "Passwords do not match"})
        return attrs


class EmailVerificationSerializer(serializers.Serializer):
    """Email verification serializer."""
    token = serializers.CharField()


class UserSessionSerializer(serializers.ModelSerializer):
    """User session serializer."""
    is_current = serializers.SerializerMethodField()

    class Meta:
        model = UserSession
        fields = [
            "id", "session_key", "ip_address", "user_agent",
            "created_at", "expires_at", "revoked_at", "is_current",
        ]
        read_only_fields = fields

    def get_is_current(self, obj):
        request = self.context.get("request")
        auth = getattr(request, "auth", None) if request else None
        if auth is None:
            return False
        # request.auth is the validated SimpleJWT token; the session key is
        # a claim inside it, not an attribute (getattr always missed).
        if hasattr(auth, "get"):
            session_key = auth.get("session_key")
        else:
            session_key = getattr(auth, "session_key", None)
        return session_key is not None and obj.session_key == session_key


class PersonalAccessTokenSerializer(serializers.ModelSerializer):
    """Token metadata only — never the secret or its hash."""

    is_active = serializers.BooleanField(source="is_active_token", read_only=True)

    class Meta:
        model = PersonalAccessToken
        fields = [
            "id", "name", "prefix", "scopes", "expires_at",
            "last_used_at", "revoked_at", "is_active", "created_at",
        ]
        read_only_fields = fields


class CreatePersonalAccessTokenSerializer(serializers.Serializer):
    name = serializers.CharField(max_length=120)
    scopes = serializers.ListField(
        child=serializers.ChoiceField(choices=PersonalAccessToken.ALL_SCOPES),
        required=False, default=["read"],
    )
    expires_in_days = serializers.IntegerField(
        required=False, allow_null=True, min_value=1, max_value=3650,
    )
