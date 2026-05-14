from rest_framework import serializers
from .models import CustomUser, Missatge
from .validators import SlotCarePasswordValidator
from .models import SesionJuego
from .models import Noticia

class CustomUserSerializer(serializers.ModelSerializer):
    # ... (aquest serialitzador és per a la gestió CRUD, no per al registre)
    class Meta:
        model = CustomUser
        fields = ['id', 'username', 'email', 'first_name', 'last_name', 'rol', 'esta_bloquejat', 'comptador_intents_fallits']
        read_only_fields = ['comptador_intents_fallits'] 
        

class UserCreationSerializer(serializers.ModelSerializer):
    """Serialitzador per a la creació d'usuaris (Requisit 1)."""
    password = serializers.CharField(
        write_only=True, 
        required=True, 
        style={'input_type': 'password'},
        validators=[SlotCarePasswordValidator()] # Apliquem el validador estricte
    )
    
    class Meta:
        model = CustomUser
        # AFEGIM 'terapeuta_assignat' als camps
        fields = ['username', 'email', 'first_name', 'last_name', 'password', 'rol', 'edat', 'joc_preferit', 'frequencia_joc', 'terapeuta_assignat']
        extra_kwargs = {
            'first_name': {'required': True}, 
            'last_name': {'required': True}, 
            'edat': {'required': True},                  
            'joc_preferit': {'required': True},        
            'frequencia_joc': {'required': True},       
            'rol': {'required': False, 'default': 'Client'},
            'terapeuta_assignat': {'required': False}, # No és obligatori en el JSON d'entrada perquè el posem nosaltres
        }

    def create(self, validated_data):
        # ARA SÍ: Afegim 'terapeuta_assignat' a la creació de l'usuari
        user = CustomUser.objects.create_user(
            username=validated_data['username'],
            email=validated_data['email'],
            password=validated_data['password'],
            first_name=validated_data['first_name'],
            last_name=validated_data['last_name'],
            rol=validated_data.get('rol', 'Client'),
            edat=validated_data.get('edat'),
            joc_preferit=validated_data.get('joc_preferit'),
            frequencia_joc=validated_data.get('frequencia_joc'),
            terapeuta_assignat=validated_data.get('terapeuta_assignat') # <--- Línia corregida
        )
        return user

class SesionJuegoSerializer(serializers.ModelSerializer):
    class Meta:
        model = SesionJuego
        fields = ['duracion_segundos', 'perdida_estimada']

    def create(self, validated_data):
        # El usuario lo sacaremos del token, no del JSON por seguridad
        validated_data['usuario'] = self.context['request'].user
        return super().create(validated_data)


class NoticiaSerializer(serializers.ModelSerializer): #creo el serializer de noticia amb TOTES les dades
    class Meta:
        model = Noticia
        fields = '__all__'

class MissatgeSerializer(serializers.ModelSerializer):
    # afegeixo els camps de lectura per veure el nom d'usuari directament
    emisor_username = serializers.ReadOnlyField(source='emisor.username')
    receptor_username = serializers.ReadOnlyField(source='receptor.username')

    class Meta:
        model = Missatge
        fields = [
            'id', 
            'emisor', 
            'emisor_username', 
            'receptor', 
            'receptor_username', 
            'contenido', 
            'fecha_envio', 
            'leido'
        ]
        # L'emisor el posare des de la vista segons l'usuari loguejat
        read_only_fields = ['emisor', 'fecha_envio']

class UserSerializer(serializers.ModelSerializer): 
    # Serializer enriquit perquè el terapeuta pugui veure-ho tot dels seus pacients
    class Meta:
        model = CustomUser
        fields = ['id', 'username', 'first_name', 'last_name', 'edat', 'joc_preferit', 'frequencia_joc', 'limit_temps_diari']