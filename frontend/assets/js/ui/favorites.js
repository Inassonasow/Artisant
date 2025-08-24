/**
 * Module de gestion des favoris avec localStorage
 */

export class Favorites {
    constructor() {
        this.storageKey = 'artisanat_favorites';
        this.favorites = this.loadFavorites();
        
        this.init();
    }
    
    init() {
        // Écouter les changements de favoris depuis d'autres modules
        document.addEventListener('favorite:toggled', (e) => {
            this.updateFavoritesCount();
        });
        
        // Mettre à jour le compteur initial
        this.updateFavoritesCount();
    }
    
    /**
     * Ajoute ou retire un produit des favoris
     */
    toggleFavorite(productId) {
        const index = this.favorites.indexOf(productId);
        
        if (index > -1) {
            // Retirer des favoris
            this.favorites.splice(index, 1);
            this.showNotification('Produit retiré des favoris', 'info');
        } else {
            // Ajouter aux favoris
            this.favorites.push(productId);
            this.showNotification('Produit ajouté aux favoris', 'success');
        }
        
        // Sauvegarder et mettre à jour
        this.saveFavorites();
        this.updateFavoritesCount();
        
        // Émettre un événement
        this.emitEvent('favorite:toggled', { productId, isFavorite: this.isFavorite(productId) });
        
        return this.isFavorite(productId);
    }
    
    /**
     * Vérifie si un produit est dans les favoris
     */
    isFavorite(productId) {
        return this.favorites.includes(productId);
    }
    
    /**
     * Ajoute un produit aux favoris
     */
    addFavorite(productId) {
        if (!this.isFavorite(productId)) {
            this.favorites.push(productId);
            this.saveFavorites();
            this.updateFavoritesCount();
            this.showNotification('Produit ajouté aux favoris', 'success');
            this.emitEvent('favorite:added', { productId });
        }
        return true;
    }
    
    /**
     * Retire un produit des favoris
     */
    removeFavorite(productId) {
        const index = this.favorites.indexOf(productId);
        if (index > -1) {
            this.favorites.splice(index, 1);
            this.saveFavorites();
            this.updateFavoritesCount();
            this.showNotification('Produit retiré des favoris', 'info');
            this.emitEvent('favorite:removed', { productId });
            return true;
        }
        return false;
    }
    
    /**
     * Récupère tous les favoris
     */
    getFavorites() {
        return [...this.favorites];
    }
    
    /**
     * Récupère le nombre de favoris
     */
    getCount() {
        return this.favorites.length;
    }
    
    /**
     * Efface tous les favoris
     */
    clearFavorites() {
        this.favorites = [];
        this.saveFavorites();
        this.updateFavoritesCount();
        this.showNotification('Tous les favoris ont été supprimés', 'info');
        this.emitEvent('favorite:cleared');
    }
    
    /**
     * Vérifie si les favoris sont vides
     */
    isEmpty() {
        return this.favorites.length === 0;
    }
    
    /**
     * Récupère les détails des produits favoris
     */
    async getFavoriteProducts(api) {
        if (this.isEmpty()) {
            return [];
        }
        
        try {
            const products = [];
            for (const productId of this.favorites) {
                try {
                    const product = await api.getProduct(productId);
                    if (product) {
                        products.push(product);
                    }
                } catch (error) {
                    console.warn(`Impossible de récupérer le produit ${productId}:`, error);
                    // Retirer le produit des favoris s'il n'existe plus
                    this.removeFavorite(productId);
                }
            }
            return products;
        } catch (error) {
            console.error('Erreur lors de la récupération des produits favoris:', error);
            return [];
        }
    }
    
    /**
     * Exporte les favoris
     */
    exportFavorites() {
        try {
            const data = {
                favorites: this.favorites,
                exportDate: new Date().toISOString(),
                version: '1.0'
            };
            
            const blob = new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' });
            const url = URL.createObjectURL(blob);
            
            const a = document.createElement('a');
            a.href = url;
            a.download = `favoris-artisanat-${new Date().toISOString().split('T')[0]}.json`;
            document.body.appendChild(a);
            a.click();
            document.body.removeChild(a);
            
            URL.revokeObjectURL(url);
            this.showNotification('Favoris exportés avec succès', 'success');
            
        } catch (error) {
            console.error('Erreur lors de l\'export des favoris:', error);
            this.showNotification('Erreur lors de l\'export des favoris', 'error');
        }
    }
    
    /**
     * Importe des favoris
     */
    importFavorites(file) {
        return new Promise((resolve, reject) => {
            const reader = new FileReader();
            
            reader.onload = (e) => {
                try {
                    const data = JSON.parse(e.target.result);
                    
                    // Validation basique
                    if (!data.favorites || !Array.isArray(data.favorites)) {
                        throw new Error('Format de fichier invalide');
                    }
                    
                    // Fusionner avec les favoris existants
                    const newFavorites = [...new Set([...this.favorites, ...data.favorites])];
                    
                    if (newFavorites.length > this.favorites.length) {
                        this.favorites = newFavorites;
                        this.saveFavorites();
                        this.updateFavoritesCount();
                        
                        const addedCount = newFavorites.length - this.favorites.length;
                        this.showNotification(`${addedCount} favoris importés avec succès`, 'success');
                        
                        this.emitEvent('favorite:imported', { count: addedCount });
                        resolve(addedCount);
                    } else {
                        this.showNotification('Aucun nouveau favori à importer', 'info');
                        resolve(0);
                    }
                    
                } catch (error) {
                    console.error('Erreur lors de l\'import des favoris:', error);
                    this.showNotification('Erreur lors de l\'import des favoris', 'error');
                    reject(error);
                }
            };
            
            reader.onerror = () => {
                reject(new Error('Erreur de lecture du fichier'));
            };
            
            reader.readAsText(file);
        });
    }
    
    /**
     * Charge les favoris depuis le localStorage
     */
    loadFavorites() {
        try {
            const stored = localStorage.getItem(this.storageKey);
            if (stored) {
                const parsed = JSON.parse(stored);
                return Array.isArray(parsed) ? parsed : [];
            }
        } catch (error) {
            console.warn('Erreur lors du chargement des favoris:', error);
        }
        return [];
    }
    
    /**
     * Sauvegarde les favoris dans le localStorage
     */
    saveFavorites() {
        try {
            localStorage.setItem(this.storageKey, JSON.stringify(this.favorites));
        } catch (error) {
            console.error('Erreur lors de la sauvegarde des favoris:', error);
            this.showNotification('Erreur lors de la sauvegarde des favoris', 'error');
        }
    }
    
    /**
     * Met à jour le compteur de favoris dans l'interface
     */
    updateFavoritesCount() {
        const countElements = document.querySelectorAll('#favorites-count, .nav__favorites-count');
        countElements.forEach(element => {
            element.textContent = this.getCount();
        });
        
        // Mettre à jour l'état des boutons de favoris
        this.updateFavoriteButtons();
    }
    
    /**
     * Met à jour l'état visuel des boutons de favoris
     */
    updateFavoriteButtons() {
        const favoriteButtons = document.querySelectorAll('[data-product-id]');
        favoriteButtons.forEach(button => {
            const productId = button.dataset.productId;
            if (productId) {
                button.classList.toggle('product-card__favorite--active', this.isFavorite(productId));
            }
        });
    }
    
    /**
     * Affiche une notification
     */
    showNotification(message, type = 'info') {
        const notification = document.createElement('div');
        notification.className = `toast toast--${type} toast--show`;
        notification.innerHTML = `
            <div class="toast__header">
                <span class="toast__title">${this.getNotificationTitle(type)}</span>
                <button class="toast__close">&times;</button>
            </div>
            <div class="toast__message">${message}</div>
        `;
        
        // Ajouter au DOM
        document.body.appendChild(notification);
        
        // Supprimer après 3 secondes
        setTimeout(() => {
            notification.remove();
        }, 3000);
        
        // Gérer la fermeture manuelle
        const closeButton = notification.querySelector('.toast__close');
        closeButton.addEventListener('click', () => {
            notification.remove();
        });
    }
    
    /**
     * Retourne le titre de la notification selon le type
     */
    getNotificationTitle(type) {
        switch (type) {
            case 'success': return 'Succès';
            case 'error': return 'Erreur';
            case 'warning': return 'Attention';
            default: return 'Information';
        }
    }
    
    /**
     * Émet un événement personnalisé
     */
    emitEvent(eventName, detail = {}) {
        const event = new CustomEvent(eventName, {
            detail,
            bubbles: true
        });
        document.dispatchEvent(event);
    }
    
    /**
     * Synchronise les favoris avec le serveur (optionnel)
     */
    async syncWithServer(api) {
        try {
            // Ici on pourrait implémenter une synchronisation avec le serveur
            // pour sauvegarder les favoris dans la base de données
            console.log('Synchronisation des favoris avec le serveur...');
            
            // Pour l'instant, on ne fait rien
            return true;
        } catch (error) {
            console.error('Erreur lors de la synchronisation des favoris:', error);
            return false;
        }
    }
}




