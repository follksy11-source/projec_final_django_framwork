from django.urls import path
from rest_framework.routers import DefaultRouter

from .views import StatistiquesView, TicketViewSet

router = DefaultRouter()
router.register(r"tickets", TicketViewSet, basename="ticket")

urlpatterns = router.urls + [
    path("statistiques/", StatistiquesView.as_view(), name="statistiques"),
]
