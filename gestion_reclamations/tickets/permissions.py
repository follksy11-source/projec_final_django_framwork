from rest_framework.permissions import SAFE_METHODS, BasePermission


class IsAuteurOrReadOnly(BasePermission):
    """
    Lecture : tout utilisateur connecté.
    Modification : seulement l'auteur du ticket.
    """

    def has_object_permission(self, request, view, obj):
        if request.method in SAFE_METHODS:
            return True
        return obj.auteur == request.user


class IsTechnicienOrAdmin(BasePermission):
    """Réservé aux techniciens et admins (changement de statut, assignation)."""

    def has_permission(self, request, view):
        return request.user.is_authenticated and request.user.role in (
            "TECHNICIEN",
            "ADMIN",
        )


class IsAdminRole(BasePermission):
    """Réservé aux administrateurs uniquement."""

    def has_permission(self, request, view):
        return request.user.is_authenticated and request.user.role == "ADMIN"


class IsAuteurCommentaire(BasePermission):
    """Seul l'auteur peut supprimer son commentaire."""

    def has_object_permission(self, request, view, obj):
        if request.method in SAFE_METHODS:
            return True
        return obj.auteur == request.user


# Nouvelle permission — dashboard accessible admin ET technicien
class IsTechnicienOrAdminRole(BasePermission):
    def has_permission(self, request, view):
        return request.user.is_authenticated and request.user.role in (
            "TECHNICIEN",
            "ADMIN",
        )
