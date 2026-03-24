from rest_framework import generics, permissions, status
from rest_framework.response import Response

from .models import CustomUser
from .serializers import ProfilSerializer, RegisterSerializer, TechnicienSerializer


class RegisterView(generics.CreateAPIView):
    """
    POST /api/auth/register/
    - Public : crée un CITOYEN
    - Admin connecté : peut créer TECHNICIEN ou ADMIN
    """

    queryset = CustomUser.objects.all()
    serializer_class = RegisterSerializer
    permission_classes = [permissions.AllowAny]

    def create(self, request, *args, **kwargs):
        role_demande = request.data.get("role", "CITOYEN")

        # Seul un admin peut créer un technicien ou un admin
        if role_demande in ("TECHNICIEN", "ADMIN"):
            if not request.user.is_authenticated or request.user.role != "ADMIN":
                return Response(
                    {
                        "erreur": "Seul un administrateur peut créer "
                        "un technicien ou un administrateur."
                    },
                    status=status.HTTP_403_FORBIDDEN,
                )

        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.save()

        return Response(
            {
                "message": f"Compte {user.role} créé avec succès.",
                "user": {
                    "id": user.id,
                    "email": user.email,
                    "role": user.role,
                    "full_name": user.get_full_name(),
                },
            },
            status=status.HTTP_201_CREATED,
        )


class ProfilView(generics.RetrieveUpdateAPIView):
    """GET/PATCH /api/auth/profil/"""

    serializer_class = ProfilSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_object(self):
        return self.request.user


class TechnicienListView(generics.ListAPIView):
    """GET /api/auth/techniciens/"""

    serializer_class = TechnicienSerializer
    permission_classes = [permissions.IsAuthenticated]
    queryset = CustomUser.objects.filter(role="TECHNICIEN").order_by("first_name")
