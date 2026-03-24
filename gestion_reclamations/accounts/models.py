from django.contrib.auth.models import AbstractUser
from django.db import models
from django.utils import timezone


class CustomUser(AbstractUser):
    """
    Utilisateur personnalisé avec rôles métier.
    On utilise l'email comme identifiant principal (à la place du username).
    """

    class Role(models.TextChoices):
        CITOYEN = "CITOYEN", "Citoyen / Agent"
        TECHNICIEN = "TECHNICIEN", "Technicien Support"
        ADMIN = "ADMIN", "Administrateur"

    # --- Champs ajoutés ---
    email = models.EmailField(unique=True)
    role = models.CharField(max_length=15, choices=Role.choices, default=Role.CITOYEN)
    telephone = models.CharField(max_length=20, blank=True)

    # Amélioration 1 : photo de profil
    avatar = models.ImageField(upload_to="avatars/", null=True, blank=True)

    # Amélioration 2 : bio / service de rattachement
    service = models.CharField(
        max_length=100,
        blank=True,
        help_text="Ex: Service civil, Greffe, Informatique...",
    )

    # Amélioration 3 : date de dernière activité
    derniere_activite = models.DateTimeField(null=True, blank=True)

    # L'email remplace le username pour la connexion
    USERNAME_FIELD = "email"
    REQUIRED_FIELDS = ["username"]

    def __str__(self):
        return f"{self.get_full_name()} ({self.role})"

    # --- Propriétés pratiques ---
    @property
    def is_technicien(self):
        return self.role == self.Role.TECHNICIEN

    @property
    def is_admin_role(self):
        return self.role == self.Role.ADMIN

    @property
    def is_citoyen(self):
        return self.role == self.Role.CITOYEN

    def mettre_a_jour_activite(self):
        """Appelé à chaque requête authentifiée."""
        self.derniere_activite = timezone.now()
        self.save(update_fields=["derniere_activite"])
