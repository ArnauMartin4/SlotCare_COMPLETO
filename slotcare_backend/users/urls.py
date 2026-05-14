from django.urls import path, include, re_path
from rest_framework.routers import DefaultRouter
from .views import (
    LoginView, 
    RegisterClientView, 
    UserManagementViewSet, 
    guardar_sesion_juego, 
    llista_noticies, 
    MissatgeViewSet, 
    llista_terapeutes,
    meus_pacients,              # NOU: Importem la llista de pacients del terapeuta
    actualitzar_limit_pacient,  # NOU: Importem l'actualització del límit
    obtenir_el_meu_limit        # NOU: Importem la consulta del límit per al pacient
)

# Router per a les vistes de gestió d'usuaris (CRUD)
router = DefaultRouter()
router.register(r'gestion', UserManagementViewSet, basename='gestion')
router.register(r'missatges', MissatgeViewSet, basename='missatge') 


urlpatterns = [
    # Rutes d'Autenticació: 
    re_path(r'^register/?$', RegisterClientView.as_view(), name='register_client'), 
    re_path(r'^login/?$', LoginView.as_view(), name='api_login'),
    path('guardar-sesion/', guardar_sesion_juego, name='guardar-sesion'),
    path('noticies/', llista_noticies, name='llista_noticies'),
    path('terapeutes-llista/', llista_terapeutes, name='llista_terapeutes'),

    # --- NOVES RUTES PER A LA GESTIÓ DE LÍMITS ---
    path('meus-pacients/', meus_pacients, name='meus_pacients'),
    path('actualitzar-limit/<int:pacient_id>/', actualitzar_limit_pacient, name='actualitzar_limit_pacient'),
    path('meu-limit/', obtenir_el_meu_limit, name='obtenir_el_meu_limit'),

    # Rutes de Gestió d'Usuaris i missatges
    path('', include(router.urls)), 
]