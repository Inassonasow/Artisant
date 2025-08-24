"""
Configuration de production pour Artisanat Sénégalais
Utilisez ce fichier en production avec des variables d'environnement sécurisées
"""

import os
from pathlib import Path
from .settings import *

# Build paths inside the project like this: BASE_DIR / 'subdir'.
BASE_DIR = Path(__file__).resolve().parent.parent

# SECURITY WARNING: keep the secret key used in production secret!
SECRET_KEY = os.environ.get('DJANGO_SECRET_KEY')

# SECURITY WARNING: don't run with debug turned on in production!
DEBUG = False

ALLOWED_HOSTS = os.environ.get('DJANGO_ALLOWED_HOSTS', '').split(',')

# Database
# https://docs.djangoproject.com/en/4.2/ref/settings/#databases

DATABASES = {
    'default': {
        'ENGINE': 'django.db.backends.postgresql',
        'NAME': os.environ.get('DB_NAME'),
        'USER': os.environ.get('DB_USER'),
        'PASSWORD': os.environ.get('DB_PASSWORD'),
        'HOST': os.environ.get('DB_HOST'),
        'PORT': os.environ.get('DB_PORT', '5432'),
    }
}

# Configuration CORS pour la production
CORS_ALLOWED_ORIGINS = os.environ.get('CORS_ALLOWED_ORIGINS', '').split(',')
CORS_ALLOW_CREDENTIALS = True

# Configuration des médias
MEDIA_URL = '/media/'
MEDIA_ROOT = BASE_DIR / 'media'

# Configuration des fichiers statiques
STATIC_URL = '/static/'
STATIC_ROOT = BASE_DIR / 'staticfiles'

# Configuration du cache pour la production
CACHES = {
    'default': {
        'BACKEND': 'django.core.cache.backends.redis.RedisCache',
        'LOCATION': os.environ.get('REDIS_URL', 'redis://127.0.0.1:6379/1'),
        'OPTIONS': {
            'CLIENT_CLASS': 'django_redis.client.DefaultClient',
        }
    }
}

# Configuration des sessions
SESSION_ENGINE = 'django.contrib.sessions.backends.cache'
SESSION_CACHE_ALIAS = 'default'
SESSION_COOKIE_SECURE = True
CSRF_COOKIE_SECURE = True
SESSION_COOKIE_HTTPONLY = True
CSRF_COOKIE_HTTPONLY = True

# Configuration de la sécurité
SECURE_BROWSER_XSS_FILTER = True
SECURE_CONTENT_TYPE_NOSNIFF = True
SECURE_HSTS_SECONDS = 31536000  # 1 an
SECURE_HSTS_INCLUDE_SUBDOMAINS = True
SECURE_HSTS_PRELOAD = True
SECURE_SSL_REDIRECT = True
SECURE_PROXY_SSL_HEADER = ('HTTP_X_FORWARDED_PROTO', 'https')

# Configuration des logs
LOGGING = {
    'version': 1,
    'disable_existing_loggers': False,
    'formatters': {
        'verbose': {
            'format': '{levelname} {asctime} {module} {process:d} {thread:d} {message}',
            'style': '{',
        },
        'simple': {
            'format': '{levelname} {message}',
            'style': '{',
        },
    },
    'handlers': {
        'file': {
            'level': 'INFO',
            'class': 'logging.handlers.RotatingFileHandler',
            'filename': BASE_DIR / 'logs' / 'django.log',
            'maxBytes': 1024 * 1024 * 5,  # 5 MB
            'backupCount': 5,
            'formatter': 'verbose',
        },
        'console': {
            'level': 'INFO',
            'class': 'logging.StreamHandler',
            'formatter': 'simple',
        },
    },
    'root': {
        'handlers': ['file', 'console'],
        'level': 'INFO',
    },
    'loggers': {
        'django': {
            'handlers': ['file', 'console'],
            'level': 'INFO',
            'propagate': False,
        },
        'core': {
            'handlers': ['file', 'console'],
            'level': 'INFO',
            'propagate': False,
        },
    },
}

# Configuration de l'email pour la production
EMAIL_BACKEND = 'django.core.mail.backends.smtp.EmailBackend'
EMAIL_HOST = os.environ.get('EMAIL_HOST')
EMAIL_PORT = int(os.environ.get('EMAIL_PORT', 587))
EMAIL_USE_TLS = os.environ.get('EMAIL_USE_TLS', 'True').lower() == 'true'
EMAIL_HOST_USER = os.environ.get('EMAIL_HOST_USER')
EMAIL_HOST_PASSWORD = os.environ.get('EMAIL_HOST_PASSWORD')
DEFAULT_FROM_EMAIL = os.environ.get('DEFAULT_FROM_EMAIL')

# Configuration des tests
TEST_RUNNER = 'django.test.runner.DiscoverRunner'

# Configuration des fixtures
FIXTURE_DIRS = [
    BASE_DIR / 'fixtures',
]

# Configuration des performances
COMPRESS_ENABLED = True
COMPRESS_CSS_FILTERS = [
    'compressor.filters.css_default.CssAbsoluteFilter',
    'compressor.filters.cssmin.rCSSMinFilter',
]
COMPRESS_JS_FILTERS = [
    'compressor.filters.jsmin.JSMinFilter',
]

# Configuration du cache des templates
TEMPLATES[0]['OPTIONS']['loaders'] = [
    ('django.template.loaders.cached.Loader', [
        'django.template.loaders.filesystem.Loader',
        'django.template.loaders.app_directories.Loader',
    ]),
]

# Configuration des outils de sécurité
SECURE_REFERRER_POLICY = 'strict-origin-when-cross-origin'
SECURE_CROSS_ORIGIN_OPENER_POLICY = 'same-origin-allow-popups'

# Configuration des cookies
SESSION_COOKIE_AGE = 3600 * 24 * 7  # 7 jours
SESSION_EXPIRE_AT_BROWSER_CLOSE = False
SESSION_SAVE_EVERY_REQUEST = False

# Configuration des fichiers uploadés
FILE_UPLOAD_MAX_MEMORY_SIZE = 10 * 1024 * 1024  # 10 MB
DATA_UPLOAD_MAX_MEMORY_SIZE = 10 * 1024 * 1024  # 10 MB
FILE_UPLOAD_TEMP_DIR = BASE_DIR / 'tmp'

# Configuration des outils de monitoring
MONITORING_ENABLED = True
MONITORING_CONFIG = {
    'enabled': True,
    'collect_metrics': True,
    'log_queries': False,  # Désactivé en production pour les performances
    'log_requests': True,
    'alert_on_errors': True,
    'performance_thresholds': {
        'database_queries': 20,
        'response_time': 500,  # ms
        'memory_usage': 100,   # MB
    }
}

# Configuration des outils de sauvegarde
BACKUP_CONFIG = {
    'enabled': True,
    'schedule': 'daily',
    'retention_days': 30,
    'include_media': True,
    'compression': True,
    'encryption': True,
    'storage_backend': 's3',  # ou 'local', 'gcs', etc.
    'storage_config': {
        'bucket_name': os.environ.get('BACKUP_BUCKET_NAME'),
        'access_key': os.environ.get('BACKUP_ACCESS_KEY'),
        'secret_key': os.environ.get('BACKUP_SECRET_KEY'),
        'region': os.environ.get('BACKUP_REGION'),
    }
}

# Configuration des outils de CDN
CDN_ENABLED = True
CDN_CONFIG = {
    'enabled': True,
    'static_url': os.environ.get('CDN_STATIC_URL'),
    'media_url': os.environ.get('CDN_MEDIA_URL'),
    'cloudfront_distribution': os.environ.get('CLOUDFRONT_DISTRIBUTION'),
}

# Configuration des outils de cache avancés
CACHE_MIDDLEWARE_SECONDS = 300
CACHE_MIDDLEWARE_KEY_PREFIX = 'artisanat'
CACHE_MIDDLEWARE_ALIAS = 'default'

# Configuration des outils de compression
GZIP_CONTENT_TYPES = [
    'text/html',
    'text/css',
    'text/javascript',
    'application/javascript',
    'application/json',
    'application/xml',
    'application/xml+rss',
    'text/xml',
]

# Configuration des outils de sécurité avancés
SECURITY_MIDDLEWARE = [
    'django.middleware.security.SecurityMiddleware',
    'django.contrib.sessions.middleware.SessionMiddleware',
    'corsheaders.middleware.CorsMiddleware',
    'django.middleware.common.CommonMiddleware',
    'django.middleware.csrf.CsrfViewMiddleware',
    'django.contrib.auth.middleware.AuthenticationMiddleware',
    'django.contrib.messages.middleware.MessageMiddleware',
    'django.middleware.clickjacking.XFrameOptionsMiddleware',
]

# Configuration des outils de performance
PERFORMANCE_MIDDLEWARE = [
    'django.middleware.cache.UpdateCacheMiddleware',
    'django.middleware.common.CommonMiddleware',
    'django.middleware.cache.FetchFromCacheMiddleware',
]

# Configuration des outils de monitoring avancés
ADVANCED_MONITORING = {
    'enabled': True,
    'apm_enabled': True,
    'apm_config': {
        'service_name': 'artisanat-senegal',
        'server_url': os.environ.get('APM_SERVER_URL'),
        'secret_token': os.environ.get('APM_SECRET_TOKEN'),
    },
    'health_checks': {
        'enabled': True,
        'endpoint': '/health/',
        'checks': ['database', 'cache', 'external_services'],
    }
}

# Configuration des outils de déploiement
DEPLOYMENT_CONFIG = {
    'environment': 'production',
    'version': os.environ.get('APP_VERSION', '1.0.0'),
    'deployment_date': os.environ.get('DEPLOYMENT_DATE'),
    'rollback_enabled': True,
    'health_check_url': os.environ.get('HEALTH_CHECK_URL'),
}

# Configuration des outils de maintenance
MAINTENANCE_MODE = False
MAINTENANCE_CONFIG = {
    'enabled': False,
    'message': 'Site en maintenance. Veuillez revenir plus tard.',
    'allowed_ips': os.environ.get('MAINTENANCE_ALLOWED_IPS', '').split(','),
    'exclude_urls': ['/admin/', '/health/'],
}

# Configuration des outils de rate limiting
RATE_LIMITING = {
    'enabled': True,
    'default_rate': '100/hour',
    'api_rate': '1000/hour',
    'login_rate': '5/minute',
    'contact_rate': '10/hour',
}

# Configuration des outils de sécurité avancés
SECURITY_HEADERS = {
    'X-Frame-Options': 'DENY',
    'X-Content-Type-Options': 'nosniff',
    'X-XSS-Protection': '1; mode=block',
    'Referrer-Policy': 'strict-origin-when-cross-origin',
    'Content-Security-Policy': "default-src 'self'; script-src 'self' 'unsafe-inline' 'unsafe-eval'; style-src 'self' 'unsafe-inline'; img-src 'self' data: https:; font-src 'self' https:; connect-src 'self' https:;",
}

