from django.db.models import Avg, Q
from django.utils import timezone
from django_filters.rest_framework import DjangoFilterBackend
from rest_framework import filters, status, viewsets
from rest_framework.decorators import action
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import Commentaire, HistoriqueStatut, Ticket
from .permissions import (
    IsAdminRole,
    IsAuteurOrReadOnly,
    IsTechnicienOrAdmin,
    IsTechnicienOrAdminRole,
)
from .serializers import (
    CommentaireSerializer,
    NoteSerializer,
    StatistiquesSerializer,
    TicketListSerializer,
    TicketSerializer,
)


class TicketViewSet(viewsets.ModelViewSet):
    """
    CRUD complet des tickets + actions personnalisées.
    """

    permission_classes = [IsAuthenticated]
    filter_backends = [
        DjangoFilterBackend,
        filters.SearchFilter,
        filters.OrderingFilter,
    ]
    filterset_fields = ["statut", "priorite", "type_ticket", "assigne_a"]
    search_fields = ["titre", "description"]
    ordering_fields = ["date_creation", "priorite", "statut"]

    def get_queryset(self):
        user = self.request.user
        qs = Ticket.objects.select_related("auteur", "assigne_a").prefetch_related(
            "commentaires", "historique"
        )
        # Citoyen → seulement ses tickets
        if user.role == "CITOYEN":
            return qs.filter(auteur=user)
        # Technicien → ses tickets assignés + tous les tickets OUVERT
        if user.role == "TECHNICIEN":
            return qs.filter(Q(assigne_a=user) | Q(statut="OUVERT"))
        # Admin → tout
        return qs

    def get_serializer_class(self):
        if self.action == "list":
            return TicketListSerializer
        return TicketSerializer

    def retrieve(self, request, *args, **kwargs):
        """Incrémente nb_vues à chaque consultation du détail."""
        instance = self.get_object()
        Ticket.objects.filter(pk=instance.pk).update(nb_vues=instance.nb_vues + 1)
        instance.refresh_from_db()
        serializer = self.get_serializer(instance)
        return Response(serializer.data)

    # ------------------------------------------------------------------ #
    #  Action 1 : Changer le statut                                        #
    # ------------------------------------------------------------------ #
    @action(detail=True, methods=["patch"], permission_classes=[IsTechnicienOrAdmin])
    def changer_statut(self, request, pk=None):
        """PATCH /api/tickets/{id}/changer_statut/"""
        ticket = self.get_object()
        nouveau_statut = request.data.get("statut")
        motif = request.data.get("motif", "")

        if nouveau_statut not in dict(Ticket.Statut.choices):
            return Response(
                {"erreur": "Statut invalide."}, status=status.HTTP_400_BAD_REQUEST
            )

        ancien_statut = ticket.statut
        ticket.statut = nouveau_statut

        if nouveau_statut == Ticket.Statut.RESOLU:
            ticket.date_resolution = timezone.now()

        ticket.save()

        HistoriqueStatut.objects.create(
            ticket=ticket,
            ancien_statut=ancien_statut,
            nouveau_statut=nouveau_statut,
            modifie_par=request.user,
            motif=motif,
        )
        return Response(TicketSerializer(ticket, context={"request": request}).data)

    # ------------------------------------------------------------------ #
    #  Action 2 : Commenter un ticket                                      #
    # ------------------------------------------------------------------ #
    @action(detail=True, methods=["post"])
    def commenter(self, request, pk=None):
        """POST /api/tickets/{id}/commenter/"""
        ticket = self.get_object()
        serializer = CommentaireSerializer(
            data=request.data, context={"request": request}
        )

        # Les citoyens ne peuvent pas poster de commentaires internes
        if request.user.role == "CITOYEN" and request.data.get("est_interne"):
            return Response(
                {"erreur": "Action non autorisée."}, status=status.HTTP_403_FORBIDDEN
            )

        if serializer.is_valid():
            serializer.save(ticket=ticket, auteur=request.user)
            return Response(serializer.data, status=status.HTTP_201_CREATED)
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

    # ------------------------------------------------------------------ #
    #  Action 3 : Assigner à un technicien                                 #
    # ------------------------------------------------------------------ #
    @action(detail=True, methods=["patch"], permission_classes=[IsTechnicienOrAdmin])
    def assigner(self, request, pk=None):
        """PATCH /api/tickets/{id}/assigner/"""
        ticket = self.get_object()
        technicien_id = request.data.get("technicien_id")

        try:
            from accounts.models import CustomUser

            tech = CustomUser.objects.get(id=technicien_id, role="TECHNICIEN")
        except CustomUser.DoesNotExist:
            return Response(
                {"erreur": "Technicien introuvable."}, status=status.HTTP_404_NOT_FOUND
            )

        ancien_statut = ticket.statut
        ticket.assigne_a = tech
        ticket.statut = Ticket.Statut.EN_COURS
        ticket.save()

        HistoriqueStatut.objects.create(
            ticket=ticket,
            ancien_statut=ancien_statut,
            nouveau_statut=Ticket.Statut.EN_COURS,
            modifie_par=request.user,
            motif=f"Assigné à {tech.get_full_name()}",
        )
        return Response(TicketSerializer(ticket, context={"request": request}).data)

    # ------------------------------------------------------------------ #
    #  Action 4 : Noter un ticket résolu (citoyen uniquement)              #
    # ------------------------------------------------------------------ #
    @action(detail=True, methods=["patch"])
    def noter(self, request, pk=None):
        """PATCH /api/tickets/{id}/noter/"""
        ticket = self.get_object()

        if ticket.auteur != request.user:
            return Response(
                {"erreur": "Seul l'auteur peut noter ce ticket."},
                status=status.HTTP_403_FORBIDDEN,
            )
        if ticket.statut != Ticket.Statut.RESOLU:
            return Response(
                {"erreur": "Le ticket doit être résolu pour être noté."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        serializer = NoteSerializer(data=request.data)
        if serializer.is_valid():
            ticket.note_satisfaction = serializer.validated_data["note"]
            ticket.save()
            return Response(
                {"message": "Note enregistrée.", "note": ticket.note_satisfaction}
            )
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)


# ------------------------------------------------------------------ #
#  Vue statistiques (admin)                                            #
# ------------------------------------------------------------------ #
class StatistiquesView(APIView):
    """GET /api/statistiques/ — Dashboard admin + technicien."""

    permission_classes = [IsTechnicienOrAdminRole]  # <- modifié

    def get(self, request):
        tickets = Ticket.objects.all()

        # Technicien ne voit que ses tickets assignés + ouverts
        if request.user.role == "TECHNICIEN":
            from django.db.models import Q

            tickets = tickets.filter(Q(assigne_a=request.user) | Q(statut="OUVERT"))

        total = tickets.count()

        par_statut = {
            s: tickets.filter(statut=s).count() for s in dict(Ticket.Statut.choices)
        }
        par_priorite = {
            p: tickets.filter(priorite=p).count() for p in dict(Ticket.Priorite.choices)
        }
        par_type = {
            t: tickets.filter(type_ticket=t).count()
            for t in dict(Ticket.TypeTicket.choices)
        }

        resolus = tickets.filter(statut="RESOLU", date_resolution__isnull=False)
        if resolus.exists():
            durees = [
                (t.date_resolution - t.date_creation).total_seconds() / 3600
                for t in resolus
            ]
            moyenne_resolution = round(sum(durees) / len(durees), 1)
        else:
            moyenne_resolution = None

        note_moy = tickets.aggregate(m=Avg("note_satisfaction"))["m"]
        note_moy = round(note_moy, 2) if note_moy else None

        data = {
            "total": total,
            "par_statut": par_statut,
            "par_priorite": par_priorite,
            "par_type": par_type,
            "moyenne_resolution_heures": moyenne_resolution,
            "note_moyenne": note_moy,
        }
        return Response(StatistiquesSerializer(data).data)
