# Plateforme Artisanat Sénégalais

Une plateforme web moderne et responsive pour valoriser l'artisanat sénégalais, construite avec Django REST API et Vanilla JavaScript.

## 🎯 Objectif

Valoriser l'artisanat sénégalais en offrant une plateforme moderne, accessible et SEO-friendly pour découvrir les artisans et leurs créations.

## 🚀 Fonctionnalités

### Frontend
- **Design moderne et responsive** : Mobile-first avec breakpoints adaptés
- **Catalogue de produits** : Recherche, filtres, tri et pagination
- **Profils d'artisans** : Informations détaillées et géolocalisation
- **Système de favoris** : Stockage local avec synchronisation
- **Mode sombre/clair** : Basculement automatique selon les préférences système
- **Internationalisation** : Support FR/EN avec fichiers JSON
- **Accessibilité** : ARIA, navigation clavier, skip-links
- **SEO optimisé** : Meta tags, Open Graph, JSON-LD, sitemap

### Backend
- **API REST Django** : Endpoints complets pour toutes les entités
- **Filtres avancés** : Recherche, catégories, prix, disponibilité
- **Pagination** : Gestion efficace des grandes collections
- **Sécurité** : CORS, CSRF, limitation de débit
- **Admin Django** : Interface d'administration complète

## 🛠️ Technologies

- **Frontend** : HTML5, CSS3 (Flexbox/Grid), Vanilla JavaScript (ES6+)
- **Backend** : Django 4.2, Django REST Framework 3.14
- **Base de données** : SQLite (développement)
- **Icons** : Heroicons
- **Maps** : Leaflet (optionnel)

## 📁 Structure du projet

```
artisanat/
├── backend/
│   ├── artisanat_api/          # Projet Django principal
│   ├── apps/
│   │   └── core/              # Application principale
│   │       ├── models.py      # Modèles de données
│   │       ├── serializers.py # Sérialiseurs DRF
│   │       ├── views.py       # Vues API
│   │       ├── urls.py        # URLs de l'API
│   │       ├── filters.py     # Filtres personnalisés
│   │       └── admin.py       # Configuration admin
│   ├── fixtures/              # Données de démonstration
│   ├── manage.py              # Script de gestion Django
│   └── requirements.txt       # Dépendances Python
├── frontend/
│   ├── assets/
│   │   ├── css/               # Styles CSS modulaires
│   │   ├── js/                # JavaScript modulaire
│   │   └── i18n/              # Fichiers de traduction
│   ├── pages/                 # Pages HTML
│   └── index.html             # Page d'accueil
└── README.md                  # Ce fichier
```

## 🚀 Installation et lancement

### Prérequis
- Python 3.8+
- pip
- Navigateur web moderne

### 1. Cloner le projet
```bash
git clone <repository-url>
cd artisanat
```

### 2. Backend Django
```bash
# Créer un environnement virtuel
python -m venv venv

# Activer l'environnement (Windows)
venv\Scripts\activate

# Activer l'environnement (Linux/Mac)
source venv/bin/activate

# Installer les dépendances
cd backend
pip install -r requirements.txt

# Appliquer les migrations
python manage.py makemigrations
python manage.py migrate

# Charger les données de démonstration
python manage.py loaddata fixtures/categories.json
python manage.py loaddata fixtures/artisans.json
python manage.py loaddata fixtures/products.json

# Créer un superutilisateur (optionnel)
python manage.py createsuperuser

# Lancer le serveur
python manage.py runserver
```

Le backend sera accessible sur `http://localhost:8000`
L'API sera accessible sur `http://localhost:8000/api/`
L'admin Django sera accessible sur `http://localhost:8000/admin/`

### 3. Frontend
```bash
# Depuis la racine du projet
cd frontend

# Ouvrir avec un serveur local (ex: Live Server VS Code)
# Ou utiliser Python pour servir les fichiers statiques
python -m http.server 5500
```

Le frontend sera accessible sur `http://localhost:5500`

## 📚 API Endpoints

### Base URL: `http://localhost:8000/api/`

| Endpoint | Méthode | Description |
|----------|---------|-------------|
| `/categories/` | GET | Liste des catégories |
| `/artisans/` | GET | Liste des artisans |
| `/artisans/{id}/products/` | GET | Produits d'un artisan |
| `/products/` | GET | Liste des produits (avec filtres) |
| `/products/{id}/` | GET | Détail d'un produit |
| `/products/{id}/testimonials/` | GET | Témoignages d'un produit |
| `/products/{id}/add_testimonial/` | POST | Ajouter un témoignage |
| `/inquiries/` | POST | Créer une demande de contact |

### Filtres disponibles pour les produits
- `q` : Recherche textuelle (nom, description, matériaux)
- `category` : ID de la catégorie
- `price_min` / `price_max` : Fourchette de prix
- `artisan` : ID de l'artisan
- `available` : Disponibilité (true/false)

### Exemple de requête
```javascript
// Produits de bijoux disponibles entre 5000 et 15000 FCFA
fetch('/api/products/?category=1&price_min=5000&price_max=15000&available=true')
```

## 🎨 Personnalisation

### Thème
Le thème sombre/clair se base sur les préférences système et peut être modifié manuellement via le bouton de basculement.

### Langues
Les traductions sont dans `frontend/assets/i18n/`. Ajouter une nouvelle langue :
1. Créer `fr.json` (ou autre code langue)
2. Ajouter la langue dans `main.js` (CONFIG.languages)
3. Implémenter le sélecteur de langue

### Styles
Les styles sont organisés en modules :
- `base.css` : Variables CSS et styles de base
- `layout.css` : Structure et grilles
- `components.css` : Composants réutilisables
- `dark.css` : Mode sombre

## 🔧 Développement

### Ajouter un nouveau modèle
1. Créer le modèle dans `backend/apps/core/models.py`
2. Ajouter le sérialiseur dans `serializers.py`
3. Créer la vue dans `views.py`
4. Ajouter l'URL dans `urls.py`
5. Configurer l'admin dans `admin.py`
6. Créer et appliquer les migrations

### Ajouter une nouvelle page
1. Créer le fichier HTML dans `frontend/pages/`
2. Ajouter les styles CSS nécessaires
3. Implémenter la logique JavaScript
4. Mettre à jour la navigation

## 🧪 Tests

### Backend
```bash
cd backend
python manage.py test
```

### Frontend
Utiliser les outils de développement du navigateur :
- Console pour les erreurs JavaScript
- Network pour les appels API
- Lighthouse pour les performances et l'accessibilité

## 📱 Responsive Design

Breakpoints définis :
- **Mobile** : < 768px
- **Tablet** : 768px - 1024px
- **Desktop** : > 1024px

## ♿ Accessibilité

- Navigation au clavier
- Attributs ARIA
- Skip-links
- Contraste adaptatif
- Annonces pour lecteurs d'écran

## 🔍 SEO

- Meta tags optimisés
- Open Graph pour les réseaux sociaux
- Schema.org JSON-LD
- Sitemap et robots.txt
- URLs sémantiques

## 🚀 Performance

- Images optimisées
- CSS et JS minifiés
- Service Worker pour le cache
- Lazy loading des images
- Font preloading

## 📊 Données de démonstration

Le projet inclut des données d'exemple :
- **5 catégories** : Bijoux, Textiles, Décoration, Poterie, Cuir
- **3 artisans** : Avec profils complets et géolocalisation
- **4 produits** : Exemples de créations artisanales
- **Témoignages** : Avis clients fictifs

## 🐛 Dépannage

### Problèmes courants

**CORS errors**
- Vérifier que `django-cors-headers` est installé
- Vérifier les `CORS_ALLOWED_ORIGINS` dans `settings.py`

**Erreurs de migration**
- Supprimer `db.sqlite3` et `migrations/`
- Relancer `makemigrations` et `migrate`

**Problèmes de statiques**
- Vérifier `STATIC_URL` et `STATIC_ROOT` dans `settings.py`
- Utiliser `python manage.py collectstatic` en production

## 📈 Améliorations futures

- [ ] Système d'authentification utilisateur
- [ ] Panier d'achat et commandes
- [ ] Système de notation et avis
- [ ] Géolocalisation avancée avec Leaflet
- [ ] Notifications push
- [ ] PWA complète
- [ ] Tests automatisés frontend
- [ ] CI/CD pipeline

## 📄 Licence

Ce projet est développé dans le cadre de la valorisation de l'artisanat sénégalais.

## 🤝 Contribution

Les contributions sont les bienvenues ! Merci de :
1. Fork le projet
2. Créer une branche feature
3. Commiter vos changements
4. Pousser vers la branche
5. Ouvrir une Pull Request

## 📞 Support

Pour toute question ou problème :
- Ouvrir une issue sur GitHub
- Consulter la documentation Django et MDN
- Vérifier les logs du serveur Django

---

**Développé avec ❤️ pour l'artisanat sénégalais**



