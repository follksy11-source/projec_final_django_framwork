from django.urls import path

from .views import ProfilView, RegisterView, TechnicienListView

urlpatterns = [
    path("register/", RegisterView.as_view(), name="register"),
    path("profil/", ProfilView.as_view(), name="profil"),
    path("techniciens/", TechnicienListView.as_view(), name="techniciens"),
]
