# Dockerfile pour le frontend Artisanat Sénégalais
FROM node:18-alpine

# Définir les variables d'environnement
ENV NODE_ENV=development
ENV PORT=8000
ENV HOST=0.0.0.0

# Définir le répertoire de travail
WORKDIR /app

# Installer les dépendances système
RUN apk add --no-cache \
    git \
    curl \
    python3 \
    make \
    g++ \
    libc6-compat

# Copier les fichiers de dépendances
COPY package*.json ./

# Installer les dépendances
RUN npm ci --only=production && npm cache clean --force

# Copier le code source
COPY . .

# Créer les répertoires nécessaires
RUN mkdir -p /app/dist /app/logs

# Créer un utilisateur non-root pour la sécurité
RUN addgroup -g 1001 -S nodejs && \
    adduser -S nodejs -u 1001

# Changer les permissions
RUN chown -R nodejs:nodejs /app

# Passer à l'utilisateur nodejs
USER nodejs

# Exposer le port
EXPOSE 8000

# Script de démarrage
COPY docker-entrypoint.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

# Point d'entrée
ENTRYPOINT ["docker-entrypoint.sh"]

# Commande par défaut
CMD ["npm", "run", "dev"]

