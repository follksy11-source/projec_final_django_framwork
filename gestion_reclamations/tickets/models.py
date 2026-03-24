from django.conf import settings
from django.db import models
from django.utils import timezone


class Ticket(models.Model):
    """
    Ticket de réclamation / incident / demande soumis par un citoyen ou agent.
    """

    class TypeTicket(models.TextChoices):
        INCIDENT = "INCIDENT", "Incident technique"
        RECLAMATION = "RECLAMATION", "Réclamation"
        DEMANDE = "DEMANDE", "Demande de service"

    class Statut(models.TextChoices):
        OUVERT = "OUVERT", "Ouvert"
        EN_COURS = "EN_COURS", "En cours de traitement"
        RESOLU = "RESOLU", "Résolu"
        CLOS = "CLOS", "Clos / Archivé"

    class Priorite(models.TextChoices):
        BASSE = "BASSE", "Basse"
        NORMALE = "NORMALE", "Normale"
        HAUTE = "HAUTE", "Haute"
        CRITIQUE = "CRITIQUE", "Critique"

    # --- Champs de base ---
    titre = models.CharField(max_length=200)
    description = models.TextField()
    type_ticket = models.CharField(
        max_length=15, choices=TypeTicket.choices, default=TypeTicket.INCIDENT
    )
    statut = models.CharField(
        max_length=10, choices=Statut.choices, default=Statut.OUVERT
    )
    priorite = models.CharField(
        max_length=10, choices=Priorite.choices, default=Priorite.NORMALE
    )

    # --- Relations ---
    auteur = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="tickets_crees"
    )
    assigne_a = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="tickets_assignes",
    )

    # --- Dates ---
    date_creation = models.DateTimeField(auto_now_add=True)
    date_modification = models.DateTimeField(auto_now=True)
    date_resolution = models.DateTimeField(null=True, blank=True)

    # Amélioration 1 : délai cible de résolution
    delai_resolution = models.DateTimeField(
        null=True, blank=True, help_text="Date limite souhaitée pour la résolution"
    )

    # Amélioration 2 : pièce jointe (screenshot, doc...)
    piece_jointe = models.FileField(upload_to="tickets/pj/", null=True, blank=True)

    # Amélioration 3 : nombre de vues (pour les stats)
    nb_vues = models.PositiveIntegerField(default=0)

    # Amélioration 4 : note de satisfaction après résolution (1 à 5)
    note_satisfaction = models.PositiveSmallIntegerField(
        null=True,
        blank=True,
        help_text="Note laissée par le citoyen après résolution (1-5)",
    )

    class Meta:
        ordering = ["-date_creation"]
        verbose_name = "Ticket"
        verbose_name_plural = "Tickets"

    def __str__(self):
        return f"[{self.statut}] {self.titre}"

    # --- Méthodes métier ---
    @property
    def est_en_retard(self):
        """Vrai si le ticket n'est pas résolu et dépasse son délai."""
        if self.delai_resolution and self.statut not in ("RESOLU", "CLOS"):
            return timezone.now() > self.delai_resolution
        return False

    @property
    def duree_traitement(self):
        """Durée en heures entre création et résolution."""
        if self.date_resolution:
            delta = self.date_resolution - self.date_creation
            return round(delta.total_seconds() / 3600, 1)
        return None


class Commentaire(models.Model):
    """
    Commentaire posté sur un ticket (citoyen ou technicien).
    """

    ticket = models.ForeignKey(
        Ticket, on_delete=models.CASCADE, related_name="commentaires"
    )
    auteur = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE)
    contenu = models.TextField()
    date = models.DateTimeField(auto_now_add=True)

    # Amélioration : commentaire interne (visible techniciens/admins seulement)
    est_interne = models.BooleanField(
        default=False,
        help_text="Si coché, ce commentaire n'est pas visible par le citoyen",
    )

    class Meta:
        ordering = ["date"]

    def __str__(self):
        return f"Commentaire de {self.auteur} sur #{self.ticket.id}"


class HistoriqueStatut(models.Model):
    """
    Trace chaque changement de statut d'un ticket.
    Permet l'audit complet du cycle de vie.
    """

    ticket = models.ForeignKey(
        Ticket, on_delete=models.CASCADE, related_name="historique"
    )
    ancien_statut = models.CharField(max_length=10)
    nouveau_statut = models.CharField(max_length=10)
    date_changement = models.DateTimeField(auto_now_add=True)
    modifie_par = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, null=True
    )
    # Amélioration : motif du changement
    motif = models.CharField(
        max_length=255,
        blank=True,
        help_text="Raison du changement de statut (optionnel)",
    )

    class Meta:
        ordering = ["-date_changement"]

    def __str__(self):
        return f"#{self.ticket.id} : {self.ancien_statut} → {self.nouveau_statut}"
