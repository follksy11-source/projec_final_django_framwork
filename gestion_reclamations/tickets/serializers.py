from accounts.models import CustomUser
from accounts.serializers import UserLightSerializer
from rest_framework import serializers

from .models import Commentaire, HistoriqueStatut, Ticket


class CommentaireSerializer(serializers.ModelSerializer):
    auteur = UserLightSerializer(read_only=True)

    class Meta:
        model = Commentaire
        fields = ["id", "auteur", "contenu", "date", "est_interne"]
        read_only_fields = ["auteur", "date"]

    def to_representation(self, instance):
        """Masquer les commentaires internes aux citoyens."""
        data = super().to_representation(instance)
        request = self.context.get("request")
        if request and instance.est_interne:
            user = request.user
            if user.role == "CITOYEN":
                return None  # Filtré dans TicketSerializer
        return data


class HistoriqueStatutSerializer(serializers.ModelSerializer):
    modifie_par = UserLightSerializer(read_only=True)

    class Meta:
        model = HistoriqueStatut
        fields = [
            "id",
            "ancien_statut",
            "nouveau_statut",
            "date_changement",
            "modifie_par",
            "motif",
        ]


class TicketSerializer(serializers.ModelSerializer):
    """Serializer complet — détail d'un ticket."""

    auteur = UserLightSerializer(read_only=True)
    assigne_a = UserLightSerializer(read_only=True)
    commentaires = serializers.SerializerMethodField()
    historique = HistoriqueStatutSerializer(many=True, read_only=True)
    est_en_retard = serializers.BooleanField(read_only=True)
    duree_traitement = serializers.FloatField(read_only=True)

    # Champ en écriture pour assigner un technicien par son ID
    assigne_a_id = serializers.PrimaryKeyRelatedField(
        source="assigne_a",
        queryset=CustomUser.objects.filter(role="TECHNICIEN"),
        write_only=True,
        required=False,
        allow_null=True,
    )

    class Meta:
        model = Ticket
        fields = [
            "id",
            "titre",
            "description",
            "type_ticket",
            "statut",
            "priorite",
            "auteur",
            "assigne_a",
            "assigne_a_id",
            "date_creation",
            "date_modification",
            "date_resolution",
            "delai_resolution",
            "piece_jointe",
            "nb_vues",
            "note_satisfaction",
            "commentaires",
            "historique",
            "est_en_retard",
            "duree_traitement",
        ]
        read_only_fields = [
            "auteur",
            "date_creation",
            "date_modification",
            "nb_vues",
            "date_resolution",
        ]

    def get_commentaires(self, obj):
        """Filtrer les commentaires internes selon le rôle."""
        request = self.context.get("request")
        qs = obj.commentaires.all()
        if request and request.user.role == "CITOYEN":
            qs = qs.filter(est_interne=False)
        return CommentaireSerializer(qs, many=True, context=self.context).data

    def create(self, validated_data):
        validated_data["auteur"] = self.context["request"].user
        return super().create(validated_data)


class TicketListSerializer(serializers.ModelSerializer):
    """Serializer allégé — pour les listes (sans commentaires ni historique)."""

    auteur = UserLightSerializer(read_only=True)
    assigne_a = UserLightSerializer(read_only=True)
    est_en_retard = serializers.BooleanField(read_only=True)

    class Meta:
        model = Ticket
        fields = [
            "id",
            "titre",
            "type_ticket",
            "statut",
            "priorite",
            "auteur",
            "assigne_a",
            "date_creation",
            "est_en_retard",
            "nb_vues",
        ]


class NoteSerializer(serializers.Serializer):
    """Pour noter un ticket résolu (1 à 5)."""

    note = serializers.IntegerField(min_value=1, max_value=5)


class StatistiquesSerializer(serializers.Serializer):
    """Statistiques globales pour le dashboard admin."""

    total = serializers.IntegerField()
    par_statut = serializers.DictField()
    par_priorite = serializers.DictField()
    par_type = serializers.DictField()
    moyenne_resolution_heures = serializers.FloatField(allow_null=True)
    note_moyenne = serializers.FloatField(allow_null=True)
