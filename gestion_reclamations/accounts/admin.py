from django.contrib import admin
from django.contrib.auth.admin import UserAdmin

from .models import CustomUser


@admin.register(CustomUser)
class CustomUserAdmin(UserAdmin):
    # Colonnes affichées dans la liste
    list_display = [
        "email",
        "username",
        "first_name",
        "last_name",
        "role",
        "service",
        "is_active",
        "is_staff",
    ]
    list_filter = ["role", "is_active", "is_staff"]
    search_fields = ["email", "username", "first_name", "last_name"]
    ordering = ["email"]

    # Formulaire d'édition — ajoute nos champs custom
    fieldsets = UserAdmin.fieldsets + (
        (
            "Informations métier",
            {"fields": ("role", "telephone", "service", "avatar", "derniere_activite")},
        ),
    )

    # Formulaire de création — ajoute nos champs custom
    add_fieldsets = UserAdmin.add_fieldsets + (
        (
            "Informations métier",
            {
                "fields": (
                    "email",
                    "first_name",
                    "last_name",
                    "role",
                    "telephone",
                    "service",
                )
            },
        ),
    )
