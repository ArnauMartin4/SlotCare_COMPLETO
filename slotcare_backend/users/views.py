from rest_framework import viewsets, status, permissions
from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.decorators import action, api_view, permission_classes
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.authtoken.models import Token
from django.contrib.auth import authenticate
from django.db import transaction
from django.db.models import Q

from .models import CustomUser, Missatge, RegistreSessio, SesionJuego, Noticia
from .serializers import (
    CustomUserSerializer, 
    MissatgeSerializer, 
    UserCreationSerializer, 
    UserSerializer, 
    SesionJuegoSerializer, 
    NoticiaSerializer
)
from .permissions import CanManageUsers

MAX_INTENTS = 3

# --- AUTENTICACIÓ I REGISTRE ---

class RegisterClientView(APIView):
    """Permet el registre d'un nou Client i li assigna un terapeuta automàticament."""
    permission_classes = [permissions.AllowAny]

    def post(self, request):
        serializer = UserCreationSerializer(data=request.data)
        
        try:
            if serializer.is_valid(raise_exception=True):
                # 1. Busquem terapeutes disponibles a la base de dades
                terapeutes = CustomUser.objects.filter(rol='Terapeuta')
                
                # 2. Triem un terapeuta a l'atzar per repartir la càrrega
                terapeuta_escollit = terapeutes.order_by('?').first() 
                
                # 3. Guardem l'usuari forçant el rol a Client i assignant el terapeuta (CORREGIT: doble 's')
                user = serializer.save(
                    rol='Client',
                    terapeuta_assignat=terapeuta_escollit
                )
                
                missatge_final = "Compte de client creat correctament."
                if terapeuta_escollit:
                    missatge_final += f" S'ha assignat automàticament al terapeuta: {terapeuta_escollit.username}."
                else:
                    missatge_final += " Atenció: No hi ha cap terapeuta disponible al sistema."

                return Response({
                    "message": missatge_final, 
                    "username": user.username
                }, status=status.HTTP_201_CREATED)
            
        except Exception as e:
             return Response({
                 "error": "Error intern del servidor al registrar.", 
                 "details": str(e)
             }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)
             
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)


class LoginView(APIView):
    """Gestió de l'inici de sessió, bloqueig i registre (Requisits 2, 4, 5)."""
    permission_classes = [permissions.AllowAny]
    
    @transaction.atomic
    def post(self, request):
        username = request.data.get('username')
        password = request.data.get('password')
        sistema = request.data.get('sistema', 'Flutter App') 

        try:
            user = CustomUser.objects.get(username=username)
        except CustomUser.DoesNotExist:
            RegistreSessio.objects.create(
                username=username, sistema=sistema, inici_correcte=False, raó_fallida="Usuari inexistent"
            )
            return Response({"error": "Nom d'usuari o contrasenya invàlids."}, status=status.HTTP_401_UNAUTHORIZED)
            
        if user.esta_bloquejat:
            RegistreSessio.objects.create(
                username=username, sistema=sistema, inici_correcte=False, raó_fallida="Compte bloquejat per intents fallits"
            )
            return Response({"error": f"{MAX_INTENTS} intents d'inici de sessió incorrectes. El compte està bloquejat."}, status=status.HTTP_403_FORBIDDEN)
            
        authenticated_user = authenticate(username=username, password=password)
        
        if authenticated_user is not None:
            user.comptador_intents_fallits = 0
            user.save()
            
            token, created = Token.objects.get_or_create(user=user)
            RegistreSessio.objects.create(
                username=username, sistema=sistema, inici_correcte=True
            )
            return Response({
                "message": "Inici de sessió correcte.", 
                "rol": user.rol,
                'user_id': user.id,
                "token": token.key 
            }, status=status.HTTP_200_OK)
        else:
            user.comptador_intents_fallits += 1
            raó = "Contrasenya incorrecta"
            
            if user.comptador_intents_fallits >= MAX_INTENTS:
                user.esta_bloquejat = True
                raó += f". Compte bloquejat (>{MAX_INTENTS} intents)."
                
            user.save()
            
            RegistreSessio.objects.create(
                username=username, sistema=sistema, inici_correcte=False, raó_fallida=raó
            )
            
            if user.esta_bloquejat:
                return Response({"error": f"{MAX_INTENTS} intents d'inici de sessió incorrectes. El compte està bloquejat."}, 
                                status=status.HTTP_403_FORBIDDEN)
            else:
                return Response({"error": "Nom d'usuari o contrasenya invàlids."}, status=status.HTTP_401_UNAUTHORIZED)


# --- GESTIÓ D'USUARIS (RBAC) ---

class UserManagementViewSet(viewsets.ModelViewSet):
    """Gestiona la creació, modificació, eliminació i consulta d'usuaris (Requisits 1, 3)."""
    serializer_class = CustomUserSerializer
    permission_classes = [CanManageUsers]
    queryset = CustomUser.objects.all()
    
    def get_serializer_class(self):
        if self.action == 'create':
            return UserCreationSerializer
        return CustomUserSerializer

    def get_queryset(self):
        user = self.request.user
        if user.rol == 'Client':
            return self.queryset.filter(pk=user.pk)
        
        if user.rol == 'Admin':
            return self.queryset.filter(rol='Client')
            
        return self.queryset

    def perform_create(self, serializer):
        rol_assignat = self.request.data.get('rol', 'Client')
        
        if self.request.user.rol == 'Admin' and rol_assignat != 'Client':
            from rest_framework.exceptions import PermissionDenied
            raise PermissionDenied("L'Administrador només pot donar d'alta Clients.")
        
        terapeuta_escollit = None
        if rol_assignat == 'Client':
            terapeuta_escollit = CustomUser.objects.filter(rol='Terapeuta').order_by('?').first()

        user = CustomUser.objects.create_user(
            username=serializer.validated_data['username'],
            email=serializer.validated_data['email'],
            password=serializer.validated_data['password'],
            first_name=serializer.validated_data['first_name'],
            last_name=serializer.validated_data['last_name'],
            rol=rol_assignat,
            edat=serializer.validated_data.get('edat'),
            joc_preferit=serializer.validated_data.get('joc_preferit'),
            frequencia_joc=serializer.validated_data.get('frequencia_joc'),
            terapeuta_assignat=terapeuta_escollit # CORREGIT: doble 's'
        )

    @action(detail=True, methods=['post'], permission_classes=[CanManageUsers])
    def desbloquejar(self, request, pk=None):
        try:
            user_a_desbloquejar = CustomUser.objects.get(pk=pk)
        except CustomUser.DoesNotExist:
            return Response({"error": "Usuari no trobat."}, status=status.HTTP_404_NOT_FOUND)
            
        if request.user.rol == 'Admin' and user_a_desbloquejar.rol != 'Client':
            return Response({"error": "L'Administrador només pot desbloquejar Clients."}, status=status.HTTP_403_FORBIDDEN)
            
        if user_a_desbloquejar.esta_bloquejat:
            user_a_desbloquejar.desbloquejar_compte() 
            return Response({"message": f"Compte de '{user_a_desbloquejar.username}' desbloquejat."}, 
                            status=status.HTTP_200_OK)
        
        return Response({"message": "El compte ja estava desbloquejat."}, status=status.HTTP_200_OK)
    

# Gestió de sessions de joc
@api_view(['GET', 'POST'])
@permission_classes([IsAuthenticated])
def guardar_sesion_juego(request):
    if request.method == 'GET':
        sesiones = SesionJuego.objects.filter(usuario=request.user).order_by('-id')
        serializer = SesionJuegoSerializer(sesiones, many=True)
        return Response(serializer.data)
    
    serializer = SesionJuegoSerializer(data=request.data, context={'request': request})
    if serializer.is_valid():
        serializer.save()
        return Response({'status': 'Sesión guardada correctamente'}, status=201)
    return Response(serializer.errors, status=400)


@api_view(['GET'])
@permission_classes([AllowAny])
def llista_noticies(request):
    noticies = Noticia.objects.all().order_by('-data_publicacio')
    serializer = NoticiaSerializer(noticies, many=True)
    return Response(serializer.data)

class MissatgeViewSet(viewsets.ModelViewSet):
    serializer_class = MissatgeSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        user = self.request.user
        return Missatge.objects.filter(Q(emisor=user) | Q(receptor=user))

    def perform_create(self, serializer):
        serializer.save(emisor=self.request.user)


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def llista_terapeutes(request):
    terapeutes = CustomUser.objects.filter(rol='Terapeuta')
    serializer = UserSerializer(terapeutes, many=True)
    return Response(serializer.data)


# =========================================================
# NOUS ENDPOINTS PER A LA GESTIÓ DEL TERAPEUTA I ELS LÍMITS
# =========================================================

@api_view(['GET'])
@permission_classes([IsAuthenticated])
def meus_pacients(request):
    """Retorna la llista de pacients assignats al terapeuta actual."""
    if request.user.rol != 'Terapeuta':
        return Response({"error": "Accés denegat. Només per a terapeutes."}, status=status.HTTP_403_FORBIDDEN)
    
    # Busquem tots els usuaris que tenen a aquest terapeuta assignat (CORREGIT: doble 's')
    pacients = CustomUser.objects.filter(terapeuta_assignat=request.user)
    serializer = UserSerializer(pacients, many=True)
    return Response(serializer.data)

@api_view(['POST'])
@permission_classes([IsAuthenticated])
def actualitzar_limit_pacient(request, pacient_id):
    """Permet al terapeuta actualitzar el límit de temps d'un pacient seu."""
    if request.user.rol != 'Terapeuta':
        return Response({"error": "Accés denegat."}, status=status.HTTP_403_FORBIDDEN)
        
    try:
        # Assegurem que el pacient existeix i pertany a aquest terapeuta (CORREGIT: doble 's')
        pacient = CustomUser.objects.get(id=pacient_id, terapeuta_assignat=request.user)
        nou_limit = request.data.get('limit_temps_diari')
        
        if nou_limit is not None:
            pacient.limit_temps_diari = int(nou_limit)
            pacient.save()
            return Response({"message": "Límit actualitzat correctament.", "nou_limit": pacient.limit_temps_diari})
        else:
            return Response({"error": "No s'ha proporcionat el nou límit."}, status=status.HTTP_400_BAD_REQUEST)
            
    except CustomUser.DoesNotExist:
        return Response({"error": "Pacient no trobat o no està assignat a tu."}, status=status.HTTP_404_NOT_FOUND)

@api_view(['GET'])
@permission_classes([IsAuthenticated])
def obtenir_el_meu_limit(request):
    """Permet al pacient saber quin és el seu límit actual dictat pel terapeuta."""
    return Response({"limit_temps_diari": request.user.limit_temps_diari})