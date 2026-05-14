from django.contrib import admin
from django.contrib.auth.admin import UserAdmin
from .models import CustomUser, Missatge, RegistreSessio, Noticia, SesionJuego

# Registrem el model de registre de sessions
admin.site.register(RegistreSessio)

# Personalització del panell de l'usuari (Requisit 3 i 5)
class CustomUserAdmin(UserAdmin):
    """
    Personalitza el model d'usuari al panell d'administració 
    per mostrar el Rol, el terapeuta, els hàbits de joc i el bloqueig.
    """
    model = CustomUser
    
    # Columnes visibles a la llista d'usuaris (Ara veuràs el terapeuta aquí mateix!)
    list_display = ['username', 'email', 'rol', 'terapeuta_assignat', 'limit_temps_diari', 'esta_bloquejat']
    
    # Camps addicionals visibles a la vista de detall d'usuari
    # Hem afegit TOTS els camps nous per poder-los editar des de l'admin
    fieldsets = UserAdmin.fieldsets + (
        ('Informació de SlotCare (Salut)', {
            'fields': (
                'rol', 
                'terapeuta_assignat', 
                'limit_temps_diari', 
                'edat'
            )
        }),
        ('Hàbits de Joc (Dades del Pacient)', {
            'fields': (
                'joc_preferit', 
                'frequencia_joc', 
                'esta_bloquejat', 
                'comptador_intents_fallits'
            )
        }),
    )
    
    # Filtres laterals per trobar ràpidament usuaris per rol o terapeuta
    list_filter = ['rol', 'terapeuta_assignat', 'esta_bloquejat', 'is_staff']

# Registrem el nostre model d'usuari personalitzat amb la nostra configuració
admin.site.register(CustomUser, CustomUserAdmin)

class NoticiaAdmin(admin.ModelAdmin):
    list_display = ['titol', 'font', 'data_publicacio']
    search_fields = ['titol', 'contingut']

admin.site.register(Noticia, NoticiaAdmin)
admin.site.register(Missatge)

# També registrem les sessions de joc per veure-les des de l'admin si vols
admin.site.register(SesionJuego)