from django.contrib.auth.password_validation import validate_password
from rest_framework import serializers

from .models import CustomUser


class RegisterSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, validators=[validate_password])
    password2 = serializers.CharField(
        write_only=True, label="Confirmer le mot de passe"
    )

    class Meta:
        model = CustomUser
        fields = [
            "id",
            "email",
            "username",
            "first_name",
            "last_name",
            "telephone",
            "service",
            "role",
            "password",
            "password2",
        ]

    def validate(self, attrs):
        if attrs["password"] != attrs["password2"]:
            raise serializers.ValidationError(
                {"password": "Les mots de passe ne correspondent pas."}
            )
        return attrs

    def validate_role(self, value):
        """
        Un rôle TECHNICIEN ou ADMIN ne peut être attribué
        que par un admin (vérifié dans la vue).
        """
        if value not in [r[0] for r in CustomUser.Role.choices]:
            raise serializers.ValidationError("Rôle invalide.")
        return value

    def create(self, validated_data):
        validated_data.pop("password2")
        password = validated_data.pop("password")
        user = CustomUser(**validated_data)
        user.set_password(password)
        if user.role in ("TECHNICIEN", "ADMIN"):
            user.is_staff = True
        user.save()
        return user


class UserLightSerializer(serializers.ModelSerializer):
    full_name = serializers.SerializerMethodField()

    class Meta:
        model = CustomUser
        fields = ["id", "full_name", "email", "role", "service"]

    def get_full_name(self, obj):
        return obj.get_full_name() or obj.email


class ProfilSerializer(serializers.ModelSerializer):
    class Meta:
        model = CustomUser
        fields = [
            "id",
            "email",
            "username",
            "first_name",
            "last_name",
            "role",
            "telephone",
            "service",
            "avatar",
            "derniere_activite",
        ]
        read_only_fields = ["email", "role", "derniere_activite"]


class TechnicienSerializer(serializers.ModelSerializer):
    full_name = serializers.SerializerMethodField()

    class Meta:
        model = CustomUser
        fields = ["id", "full_name", "email", "service"]

    def get_full_name(self, obj):
        return obj.get_full_name() or obj.email
