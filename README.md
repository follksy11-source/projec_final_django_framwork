# Application de Gestion des Réclamations
### Ministère de la Justice et de la Législation — Togo

> Application fullstack **Django REST + Flutter** permettant aux citoyens de soumettre des réclamations et aux techniciens/admins de les gérer via un tableau de bord complet.

---

## Sommaire

1. [Prérequis](#prérequis)
2. [Architecture du projet](#architecture-du-projet)
3. [Installation du backend Django](#installation-du-backend-django)
4. [Installation du frontend Flutter](#installation-du-frontend-flutter)
5. [Comptes utilisateurs](#comptes-utilisateurs)
6. [Endpoints API](#endpoints-api)
7. [Fonctionnalités](#fonctionnalités)
8. [Structure des fichiers](#structure-des-fichiers)
9. [Dépannage](#dépannage)

---

## Prérequis

Assure-toi d'avoir installé les outils suivants avant de commencer.

| Outil | Version minimale | Vérification |
|-------|-----------------|--------------|
| Python | 3.10+ | `python3 --version` |
| PostgreSQL | 14+ | `psql --version` |
| Flutter | 3.0+ | `flutter --version` |
| Git | 2.x | `git --version` |

---

## Architecture du projet

```
projet/
├── gestion_reclamations/     # Backend Django
│   ├── config/               # Configuration (settings, urls, wsgi)
│   ├── accounts/             # Gestion utilisateurs + auth JWT
│   ├── tickets/              # Modèles, vues, serializers tickets
│   ├── requirements.txt
│   └── manage.py
│
└── reclamations_app/         # Frontend Flutter
    ├── lib/
    │   ├── models/           # Ticket, User, Statistiques
    │   ├── services/         # API, Auth, Ticket, Notification
    │   ├── providers/        # Riverpod (auth, tickets, stats)
    │   ├── screens/          # Tous les écrans
    │   ├── widgets/          # Composants réutilisables
    │   ├── app_router.dart   # Navigation go_router
    │   ├── app_theme.dart    # Thème couleur ministère
    │   └── main.dart
    └── pubspec.yaml
```

**Flux de communication :**
```
Flutter App  →  HTTP/JSON  →  Django REST API  →  PostgreSQL
                              (JWT Bearer Token)
```

---

## Installation du backend Django

### Étape 1 — Cloner et créer l'environnement virtuel

```bash
git clone https://github.com/lawsonlatevisena
cd gestion_reclamations

python3 -m venv venv
source venv/bin/activate          # Linux / macOS
# venv\Scripts\activate           # Windows
```

### Étape 2 — Installer les dépendances

```bash
pip install -r requirements.txt
```

Si `requirements.txt` n'existe pas encore :

```bash
pip install django djangorestframework djangorestframework-simplejwt \
            django-cors-headers psycopg2-binary Pillow django-filter
pip freeze > requirements.txt
```

### Étape 3 — Créer la base de données PostgreSQL

```bash
sudo -u postgres psql
```

Dans le shell psql :

```sql
CREATE DATABASE reclamations_db;
CREATE USER reclamations_user WITH PASSWORD 'motdepasse123';
GRANT ALL PRIVILEGES ON DATABASE reclamations_db TO reclamations_user;
ALTER SCHEMA public OWNER TO reclamations_user;
\q
```

### Étape 4 — Configurer `config/settings.py`

Vérifie que les paramètres de base de données correspondent :

```python
DATABASES = {
    'default': {
        'ENGINE':   'django.db.backends.postgresql',
        'NAME':     'reclamations_db',
        'USER':     'reclamations_user',
        'PASSWORD': 'motdepasse123',
        'HOST':     'localhost',
        'PORT':     '5432',
    }
}
```

### Étape 5 — Migrations et superutilisateur

```bash
python manage.py makemigrations accounts
python manage.py makemigrations tickets
python manage.py migrate
python manage.py createsuperuser
```

### Étape 6 — Lancer le serveur

```bash
python manage.py runserver
```

Le serveur tourne sur : `http://127.0.0.1:8000`

Interface d'administration : `http://127.0.0.1:8000/admin/`

---

## Installation du frontend Flutter

### Étape 1 — Créer le projet et installer les packages

```bash
flutter create reclamations_app
cd reclamations_app
flutter pub get
```

### Étape 2 — Configurer l'URL de l'API

Dans `lib/services/api_service.dart`, modifie `baseUrl` selon ton contexte :

```dart
// Émulateur Android → localhost Django
static const String baseUrl = 'http://10.0.2.2:8000/api';

// Appareil physique → remplace par l'IP de ta machine
// static const String baseUrl = 'http://192.168.1.XX:8000/api';

// Desktop Linux/macOS
// static const String baseUrl = 'http://127.0.0.1:8000/api';
```

> Pour trouver l'IP de ta machine sous Linux : `ip addr show` ou `hostname -I`

### Étape 3 — Lancer l'application

```bash
flutter run
```

Choisir l'appareil cible dans la liste affichée.

Pour compiler un APK Android :

```bash
flutter build apk --release
```

---

## Comptes utilisateurs

### Créer des comptes de test via le shell Django

```bash
python manage.py shell
```

```python
from accounts.models import CustomUser

# Citoyen (accès public)
CustomUser.objects.create_user(
    username='citoyen1', email='citoyen@test.com',
    password='Test1234!', first_name='Jean', last_name='Dupont',
    role='CITOYEN', telephone='90000001'
)

# Technicien
CustomUser.objects.create_user(
    username='tech1', email='tech@test.com',
    password='Test1234!', first_name='Amadou', last_name='Kone',
    role='TECHNICIEN', service='Cellule Informatique'
)

# Admin
u = CustomUser.objects.create_user(
    username='admin1', email='admin@test.com',
    password='Test1234!', first_name='Kofi', last_name='Mensah',
    role='ADMIN', service='Direction Générale'
)
u.is_staff = True
u.save()

exit()
```

### Créer via l'API (endpoint public)

```bash
# Citoyen — sans token
curl -X POST http://127.0.0.1:8000/api/auth/register/ \
  -H "Content-Type: application/json" \
  -d '{
    "email": "nouveau@test.com",
    "username": "nouveau1",
    "first_name": "Prénom",
    "last_name": "Nom",
    "role": "CITOYEN",
    "password": "Test1234!",
    "password2": "Test1234!"
  }'

# Technicien — nécessite un token ADMIN
curl -X POST http://127.0.0.1:8000/api/auth/register/ \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer VOTRE_TOKEN_ADMIN" \
  -d '{
    "email": "tech2@test.com",
    "username": "tech2",
    "first_name": "Prénom",
    "last_name": "Nom",
    "role": "TECHNICIEN",
    "service": "Support",
    "password": "Test1234!",
    "password2": "Test1234!"
  }'
```

### Tableau des accès par rôle

| Rôle | Tickets visibles | Changer statut | Assigner | Dashboard | Créer TECH/ADMIN |
|------|-----------------|----------------|----------|-----------|-----------------|
| CITOYEN | Ses tickets uniquement | ✗ | ✗ | ✗ | ✗ |
| TECHNICIEN | Tous les tickets | ✓ | ✓ | ✓ | ✗ |
| ADMIN | Tous les tickets | ✓ | ✓ | ✓ | ✓ |

---

## Endpoints API

### Authentification

| Méthode | Endpoint | Description | Accès |
|---------|----------|-------------|-------|
| POST | `/api/auth/register/` | Créer un compte | Public (CITOYEN) / Admin (TECH/ADMIN) |
| POST | `/api/auth/login/` | Connexion → access + refresh token | Public |
| POST | `/api/auth/refresh/` | Renouveler le token | Token valide |
| POST | `/api/auth/logout/` | Déconnexion (blacklist token) | Connecté |
| GET/PATCH | `/api/auth/profil/` | Voir/modifier son profil | Connecté |
| GET | `/api/auth/techniciens/` | Liste des techniciens | Connecté |

### Tickets

| Méthode | Endpoint | Description | Accès |
|---------|----------|-------------|-------|
| GET | `/api/tickets/` | Lister les tickets (filtres dispo) | Connecté |
| POST | `/api/tickets/` | Créer un ticket | Connecté |
| GET | `/api/tickets/{id}/` | Détail d'un ticket | Connecté |
| PATCH | `/api/tickets/{id}/changer_statut/` | Changer le statut | Tech/Admin |
| POST | `/api/tickets/{id}/commenter/` | Ajouter un commentaire | Connecté |
| PATCH | `/api/tickets/{id}/assigner/` | Assigner à un technicien | Tech/Admin |
| PATCH | `/api/tickets/{id}/noter/` | Note de satisfaction (1-5) | Auteur du ticket |
| GET | `/api/statistiques/` | Stats globales dashboard | Tech/Admin |

### Paramètres de filtre disponibles sur `/api/tickets/`

```
?statut=OUVERT|EN_COURS|RESOLU|CLOS
?priorite=BASSE|NORMALE|HAUTE|CRITIQUE
?type_ticket=INCIDENT|RECLAMATION|DEMANDE
?search=mot_cle
?ordering=-date_creation|priorite|statut
```

### Exemple de requête authentifiée

```bash
# 1. Login
TOKEN=$(curl -s -X POST http://127.0.0.1:8000/api/auth/login/ \
  -H "Content-Type: application/json" \
  -d '{"email":"admin@test.com","password":"Test1234!"}' \
  | python3 -c "import sys,json; print(json.load(sys.stdin)['access'])")

# 2. Créer un ticket
curl -X POST http://127.0.0.1:8000/api/tickets/ \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -d '{
    "titre": "Problème accès casier judiciaire",
    "description": "Impossible d accéder au service en ligne.",
    "type_ticket": "INCIDENT",
    "priorite": "HAUTE"
  }'
```

---

## Fonctionnalités

### Application Flutter

- **Authentification** — Login / Register / Logout avec JWT stocké localement
- **Liste des tickets** — Recherche en temps réel + filtres (statut, priorité, type, tri)
- **Détail ticket** — Historique complet, commentaires, commentaires internes (tech/admin)
- **Création ticket** — Formulaire avec type et priorité
- **Notation** — Le citoyen note de 1 à 5 après résolution
- **Dashboard (Tech/Admin)** — 3 onglets :
  - *Statistiques* : KPI, camembert statuts, barres priorités/types
  - *Gestion tickets* : changer statut et assigner directement depuis la liste
  - *Assignation rapide* : tickets ouverts non assignés en attente
- **Notifications locales** — Alerte à chaque changement de statut (Android/iOS)
- **Profil** — Affichage des infos + déconnexion

### Backend Django

- **API REST complète** avec Django REST Framework
- **JWT** (SimpleJWT) avec rotation des refresh tokens et blacklist au logout
- **Permissions par rôle** — CITOYEN / TECHNICIEN / ADMIN
- **Historique** — Chaque changement de statut est tracé avec auteur et motif
- **Commentaires internes** — Invisibles pour les citoyens
- **Statistiques** — Agrégations par statut, priorité, type, durée de traitement, note moyenne
- **Admin Django** — Interface de gestion complète

---

## Structure des fichiers

### Backend Django

```
gestion_reclamations/
├── config/
│   ├── settings.py       # Configuration principale
│   ├── urls.py           # Routes globales
│   └── wsgi.py
├── accounts/
│   ├── models.py         # CustomUser (email, role, service, avatar)
│   ├── serializers.py    # Register, Profil, UserLight, Technicien
│   ├── views.py          # Register, Profil, TechnicienList
│   ├── urls.py
│   └── admin.py
├── tickets/
│   ├── models.py         # Ticket, Commentaire, HistoriqueStatut
│   ├── serializers.py    # Ticket, TicketList, Commentaire, Stats
│   ├── views.py          # TicketViewSet, StatistiquesView
│   ├── permissions.py    # IsAuteur, IsTechnicien, IsAdmin
│   ├── urls.py
│   └── admin.py
├── manage.py
└── requirements.txt
```

### Frontend Flutter

```
reclamations_app/lib/
├── main.dart                          # Point d'entrée + initDateFormatting
├── app_theme.dart                     # Couleurs, thème Material 3
├── app_router.dart                    # Navigation go_router
├── models/
│   ├── ticket.dart                    # Ticket, Commentaire, HistoriqueStatut
│   ├── user.dart                      # User
│   └── statistiques.dart             # Statistiques dashboard
├── services/
│   ├── api_service.dart               # Base HTTP + gestion erreurs
│   ├── auth_service.dart              # Login, logout, refresh token
│   ├── ticket_service.dart            # CRUD tickets + stats
│   └── notification_service.dart      # Notifications locales
├── providers/
│   ├── auth_provider.dart             # AuthState + AuthNotifier
│   ├── ticket_provider.dart           # TicketList + TicketDetail (family)
│   └── stats_provider.dart           # StatsNotifier
├── screens/
│   ├── login_screen.dart
│   ├── register_screen.dart
│   ├── home_screen.dart
│   ├── ticket_list_screen.dart
│   ├── ticket_detail_screen.dart
│   ├── create_ticket_screen.dart
│   ├── admin_dashboard_screen.dart
│   └── profil_screen.dart
└── widgets/
    ├── ticket_card.dart
    ├── status_badge.dart
    ├── priorite_badge.dart
    └── filter_sheet.dart
```

---

## Dépannage

### `permission denied for table django_migrations`

```bash
sudo -u postgres psql -d reclamations_db
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO reclamations_user;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO reclamations_user;
ALTER SCHEMA public OWNER TO reclamations_user;
\q
```

### `column accounts_customuser.avatar does not exist`

Les migrations sont désynchronisées. Repart proprement :

```bash
rm -f accounts/migrations/0*.py
rm -f tickets/migrations/0*.py
sudo -u postgres psql -c "DROP DATABASE reclamations_db;"
sudo -u postgres psql -c "CREATE DATABASE reclamations_db OWNER reclamations_user;"
sudo -u postgres psql -d reclamations_db -c "ALTER SCHEMA public OWNER TO reclamations_user;"
python manage.py makemigrations accounts tickets
python manage.py migrate
```

### Flutter — `Invalid radix-10 number` au clic sur tickets

La route `/tickets/new` doit être **avant** `/tickets/:id` dans `app_router.dart`.

### Flutter — `Linux settings must be set` (notifications)

Normal sur Linux desktop. Les notifications locales sont désactivées automatiquement sur Linux/Web et fonctionnent uniquement sur Android/iOS.

### Flutter — `baseUrl not defined`

Dans `auth_service.dart` et `ticket_service.dart`, utilise `ApiService.baseUrl` :

```dart
Uri.parse('${ApiService.baseUrl}/auth/login/')
```

### Connexion Flutter → Django sur appareil physique

1. Assure-toi que ton PC et l'appareil sont sur le même réseau Wi-Fi
2. Récupère l'IP de ton PC : `hostname -I`
3. Dans `api_service.dart` : `static const String baseUrl = 'http://192.168.X.X:8000/api';`
4. Lance Django avec : `python manage.py runserver 0.0.0.0:8000`

---

## Commandes utiles

### Django

```bash
python manage.py runserver                  # Lancer le serveur
python manage.py makemigrations             # Créer les migrations
python manage.py migrate                    # Appliquer les migrations
python manage.py createsuperuser            # Créer un superutilisateur
python manage.py shell                      # Shell Python interactif
python manage.py test                       # Lancer les tests
python manage.py runserver 0.0.0.0:8000    # Accessible depuis le réseau local
```

### Flutter

```bash
flutter pub get          # Installer les packages
flutter run              # Lancer en mode debug
flutter build apk        # Compiler un APK debug
flutter build apk --release   # Compiler un APK release
flutter clean            # Nettoyer le cache
flutter logs             # Voir les logs
```

---

## Technologies utilisées

| Couche | Technologie | Version |
|--------|-------------|---------|
| Backend API | Django + Django REST Framework | 4.x + 3.x |
| Authentification | SimpleJWT | 5.x |
| Base de données | PostgreSQL | 14+ |
| Frontend mobile | Flutter / Dart | 3.x |
| Gestion d'état | Riverpod | 2.x |
| Navigation | go_router | 13.x |
| Graphiques | fl_chart | 0.68+ |
| HTTP client | package:http | 1.2+ |
| Stockage local | shared_preferences | 2.2+ |
| Notifications | flutter_local_notifications | 17.x |

---

## Auteurs

Projet réalisé dans le cadre du **TP Final — Cours Frameworks Python**
Université de Kara — Département de Mathématiques
Filière Développement Web et Mobile — 2024/2025

Dépôt GitHub : [https://github.com/lawsonlatevisena](https://github.com/lawsonlatevisena)
