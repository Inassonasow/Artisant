"""
Configuration locale pour le développement
Copiez ce fichier vers local_settings.py et ajustez les valeurs
"""

import os
from pathlib import Path

# Build paths inside the project like this: BASE_DIR / 'subdir'.
BASE_DIR = Path(__file__).resolve().parent.parent

# SECURITY WARNING: keep the secret key used in production secret!
SECRET_KEY = 'django-insecure-change-this-in-production-123456789'

# SECURITY WARNING: don't run with debug turned on in production!
DEBUG = True

ALLOWED_HOSTS = ['localhost', '127.0.0.1', '0.0.0.0']

# Database
# https://docs.djangoproject.com/en/4.2/ref/settings/#databases

DATABASES = {
    'default': {
        'ENGINE': 'django.db.backends.sqlite3',
        'NAME': BASE_DIR / 'db.sqlite3',
    }
}

# Configuration CORS pour le développement
CORS_ALLOWED_ORIGINS = [
    "http://localhost:8000",
    "http://127.0.0.1:8000",
    "http://localhost:3000",
    "http://127.0.0.1:3000",
]

CORS_ALLOW_CREDENTIALS = True

# Configuration des médias
MEDIA_URL = '/media/'
MEDIA_ROOT = BASE_DIR / 'media'

# Configuration des fichiers statiques
STATIC_URL = '/static/'
STATIC_ROOT = BASE_DIR / 'staticfiles'

# Configuration du cache pour le développement
CACHES = {
    'default': {
        'BACKEND': 'django.core.cache.backends.locmem.LocMemCache',
        'LOCATION': 'unique-snowflake',
    }
}

# Configuration des sessions
SESSION_COOKIE_SECURE = False
CSRF_COOKIE_SECURE = False

# Configuration des logs
LOGGING = {
    'version': 1,
    'disable_existing_loggers': False,
    'handlers': {
        'console': {
            'class': 'logging.StreamHandler',
        },
        'file': {
            'class': 'logging.FileHandler',
            'filename': BASE_DIR / 'logs' / 'django.log',
        },
    },
    'root': {
        'handlers': ['console', 'file'],
        'level': 'INFO',
    },
    'loggers': {
        'django': {
            'handlers': ['console', 'file'],
            'level': 'INFO',
            'propagate': False,
        },
        'core': {
            'handlers': ['console', 'file'],
            'level': 'DEBUG',
            'propagate': False,
        },
    },
}

# Configuration de l'email pour le développement
EMAIL_BACKEND = 'django.core.mail.backends.console.EmailBackend'
EMAIL_HOST = 'localhost'
EMAIL_PORT = 1025
EMAIL_USE_TLS = False
EMAIL_HOST_USER = ''
EMAIL_HOST_PASSWORD = ''

# Configuration des tests
TEST_RUNNER = 'django.test.runner.DiscoverRunner'

# Configuration des fixtures
FIXTURE_DIRS = [
    BASE_DIR / 'fixtures',
]

# Configuration des outils de développement
if DEBUG:
    INSTALLED_APPS += [
        'debug_toolbar',
    ]
    
    MIDDLEWARE += [
        'debug_toolbar.middleware.DebugToolbarMiddleware',
    ]
    
    INTERNAL_IPS = [
        '127.0.0.1',
        'localhost',
    ]

# Configuration des performances
if DEBUG:
    # Désactiver la compression en développement
    COMPRESS_ENABLED = False
    
    # Désactiver le cache des templates
    TEMPLATES[0]['OPTIONS']['loaders'] = [
        'django.template.loaders.filesystem.Loader',
        'django.template.loaders.app_directories.Loader',
    ]

# Configuration des outils de sécurité en développement
if DEBUG:
    # Désactiver HTTPS en développement
    SECURE_SSL_REDIRECT = False
    SECURE_HSTS_SECONDS = 0
    SECURE_HSTS_INCLUDE_SUBDOMAINS = False
    SECURE_HSTS_PRELOAD = False
    
    # Permettre les cookies non sécurisés en développement
    SESSION_COOKIE_SECURE = False
    CSRF_COOKIE_SECURE = False

# Configuration des outils de débogage
if DEBUG:
    # Activer les outils de débogage Django
    DEBUG_TOOLBAR_CONFIG = {
        'SHOW_TOOLBAR_CALLBACK': lambda request: True,
    }
    
    # Configuration des outils de profilage
    PROFILING_ENABLED = True
    PROFILING_OUTPUT_DIR = BASE_DIR / 'profiles'

# Configuration des tests de performance
if DEBUG:
    # Activer les tests de performance
    PERFORMANCE_TESTING = True
    
    # Configuration des seuils de performance
    PERFORMANCE_THRESHOLDS = {
        'database_queries': 10,
        'response_time': 200,  # ms
        'memory_usage': 50,    # MB
    }

# Configuration des outils de qualité de code
if DEBUG:
    # Activer les outils de qualité de code
    CODE_QUALITY_TOOLS = True
    
    # Configuration des outils de linting
    LINTING_CONFIG = {
        'python': {
            'tool': 'flake8',
            'max_line_length': 88,
            'ignore': ['E501', 'W503'],
        },
        'javascript': {
            'tool': 'eslint',
            'config_file': '.eslintrc.js',
        },
        'css': {
            'tool': 'stylelint',
            'config_file': '.stylelintrc.json',
        },
    }

# Configuration des outils de documentation
if DEBUG:
    # Activer la génération automatique de documentation
    AUTO_DOCS = True
    
    # Configuration de la documentation
    DOCS_CONFIG = {
        'output_dir': BASE_DIR / 'docs' / 'auto',
        'include_private': True,
        'include_inherited': True,
    }

# Configuration des outils de migration
if DEBUG:
    # Activer les outils de migration avancés
    ADVANCED_MIGRATIONS = True
    
    # Configuration des migrations
    MIGRATION_CONFIG = {
        'auto_generate': True,
        'check_consistency': True,
        'backup_before_migrate': True,
    }

# Configuration des outils de sauvegarde
if DEBUG:
    # Activer les outils de sauvegarde automatique
    AUTO_BACKUP = True
    
    # Configuration des sauvegardes
    BACKUP_CONFIG = {
        'enabled': True,
        'schedule': 'daily',
        'retention_days': 7,
        'include_media': True,
        'compression': True,
    }

# Configuration des outils de monitoring
if DEBUG:
    # Activer le monitoring en développement
    DEV_MONITORING = True
    
    # Configuration du monitoring
    MONITORING_CONFIG = {
        'enabled': True,
        'collect_metrics': True,
        'log_queries': True,
        'log_requests': True,
        'alert_on_errors': True,
    }

# Configuration des outils de développement avancés
if DEBUG:
    # Activer les outils de développement avancés
    ADVANCED_DEV_TOOLS = True
    
    # Configuration des outils
    DEV_TOOLS_CONFIG = {
        'query_inspector': True,
        'template_debugger': True,
        'cache_inspector': True,
        'signal_debugger': True,
        'middleware_debugger': True,
    }

