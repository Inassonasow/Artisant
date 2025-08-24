import { API } from '../api.js';
import { Favorites } from '../ui/favorites.js';
import { showToast } from '../ui/toast.js';

class FavorisPage {
    constructor() {
        this.api = new API();
        this.favorites = new Favorites();
        this.favoriteProducts = [];
        this.recommendations = [];
        
        this.init();
    }
    
    async init() {
        this.loadFavoriteProducts();
        this.loadRecommendations();
        this.setupEventListeners();
        this.updateFavoritesCount();
        this.updateStatistics();
    }
    
    async loadFavoriteProducts() {
        const favoriteIds = this.favorites.getFavorites();
        
        if (favoriteIds.length === 0) {
            this.showEmptyState();
            return;
        }
        
        try {
            // Load product details for each favorite
            const productPromises = favoriteIds.map(id => this.api.getProduct(id));
            this.favoriteProducts = await Promise.all(productPromises);
            
            this.renderFavorites();
            this.hideEmptyState();
            
        } catch (error) {
            console.error('Erreur lors du chargement des favoris:', error);
            showToast('Erreur lors du chargement des favoris', 'error');
        }
    }
    
    async loadRecommendations() {
        try {
            const response = await this.api.getProducts({ limit: 4 });
            this.recommendations = response.results || response;
            this.renderRecommendations();
        } catch (error) {
            console.error('Erreur lors du chargement des recommandations:', error);
        }
    }
    
    renderFavorites() {
        const favoritesGrid = document.getElementById('favorites-grid');
        const favoritesList = document.getElementById('favorites-list');
        
        if (!favoritesGrid || !favoritesList) return;
        
        if (this.favoriteProducts.length === 0) {
            this.showEmptyState();
            return;
        }
        
        // Grid view
        favoritesGrid.innerHTML = this.favoriteProducts.map(product => 
            this.renderFavoriteCard(product, 'grid')
        ).join('');
        
        // List view
        favoritesList.innerHTML = this.favoriteProducts.map(product => 
            this.renderFavoriteCard(product, 'list')
        ).join('');
        
        // Add event listeners
        this.setupFavoriteEventListeners();
    }
    
    renderFavoriteCard(product, viewType) {
        const isFavorite = this.favorites.isFavorite(product.id);
        
        if (viewType === 'grid') {
            return `
                <article class="product-card" data-product-id="${product.id}">
                    <div class="product-card__image">
                        <img src="${product.image || '/assets/images/placeholder.jpg'}" 
                             alt="${product.name}" 
                             loading="lazy">
                        <button class="product-card__favorite active" 
                                data-product-id="${product.id}"
                                aria-label="Retirer des favoris">
                            <svg class="icon" aria-hidden="true">
                                <use href="#heart"></use>
                            </svg>
                        </button>
                    </div>
                    
                    <div class="product-card__content">
                        <h3 class="product-card__title">
                            <a href="product.html?id=${product.id}">${product.name}</a>
                        </h3>
                        
                        <p class="product-card__description">${product.description}</p>
                        
                        <div class="product-card__meta">
                            <span class="product-card__category">${product.category?.name || 'Catégorie'}</span>
                            <span class="product-card__artisan">${product.artisan?.name || 'Artisan'}</span>
                        </div>
                        
                        <div class="product-card__footer">
                            <span class="product-card__price">${this.formatPrice(product.price)}</span>
                            <span class="product-card__availability ${product.available ? 'available' : 'unavailable'}">
                                ${product.available ? 'Disponible' : 'Non disponible'}
                            </span>
                        </div>
                    </div>
                </article>
            `;
        } else {
            return `
                <article class="favorite-item" data-product-id="${product.id}">
                    <div class="favorite-item__image">
                        <img src="${product.image || '/assets/images/placeholder.jpg'}" 
                             alt="${product.name}" 
                             loading="lazy">
                    </div>
                    
                    <div class="favorite-item__content">
                        <h3 class="favorite-item__title">
                            <a href="product.html?id=${product.id}">${product.name}</a>
                        </h3>
                        
                        <p class="favorite-item__description">${product.description}</p>
                        
                        <div class="favorite-item__meta">
                            <span class="favorite-item__category">${product.category?.name || 'Catégorie'}</span>
                            <span class="favorite-item__artisan">${product.artisan?.name || 'Artisan'}</span>
                            <span class="favorite-item__price">${this.formatPrice(product.price)}</span>
                        </div>
                    </div>
                    
                    <div class="favorite-item__actions">
                        <button class="btn btn--outline btn--small" 
                                onclick="window.location.href='product.html?id=${product.id}'">
                            Voir le produit
                        </button>
                        <button class="btn btn--danger btn--small remove-favorite" 
                                data-product-id="${product.id}">
                            Retirer
                        </button>
                    </div>
                </article>
            `;
        }
    }
    
    renderRecommendations() {
        const recommendationsGrid = document.getElementById('recommendations-grid');
        if (!recommendationsGrid || this.recommendations.length === 0) return;
        
        recommendationsGrid.innerHTML = this.recommendations.map(product => `
            <article class="product-card">
                <div class="product-card__image">
                    <a href="product.html?id=${product.id}">
                        <img src="${product.image || '/assets/images/placeholder.jpg'}" 
                             alt="${product.name}" 
                             loading="lazy">
                    </a>
                </div>
                
                <div class="product-card__content">
                    <h3 class="product-card__title">
                        <a href="product.html?id=${product.id}">${product.name}</a>
                    </h3>
                    
                    <p class="product-card__description">${product.description}</p>
                    
                    <div class="product-card__footer">
                        <span class="product-card__price">${this.formatPrice(product.price)}</span>
                        <button class="btn btn--outline btn--small add-to-favorites" 
                                data-product-id="${product.id}">
                            <svg class="icon" aria-hidden="true">
                                <use href="#heart"></use>
                            </svg>
                            Ajouter
                        </button>
                    </div>
                </div>
            </article>
        `).join('');
        
        // Add event listeners for recommendation cards
        this.setupRecommendationEventListeners();
    }
    
    setupFavoriteEventListeners() {
        // Remove favorite buttons
        const removeButtons = document.querySelectorAll('.remove-favorite, .product-card__favorite');
        removeButtons.forEach(button => {
            button.addEventListener('click', (e) => {
                e.preventDefault();
                const productId = button.dataset.productId;
                this.removeFavorite(productId);
            });
        });
    }
    
    setupRecommendationEventListeners() {
        const addButtons = document.querySelectorAll('.add-to-favorites');
        addButtons.forEach(button => {
            button.addEventListener('click', (e) => {
                e.preventDefault();
                const productId = button.dataset.productId;
                this.addToFavorites(productId);
            });
        });
    }
    
    removeFavorite(productId) {
        this.favorites.removeFavorite(productId);
        
        // Remove from local array
        this.favoriteProducts = this.favoriteProducts.filter(p => p.id != productId);
        
        // Update UI
        this.renderFavorites();
        this.updateFavoritesCount();
        this.updateStatistics();
        
        showToast('Produit retiré des favoris', 'info');
        
        // Check if we should show empty state
        if (this.favoriteProducts.length === 0) {
            this.showEmptyState();
        }
    }
    
    addToFavorites(productId) {
        this.favorites.addFavorite(productId);
        
        // Add to local array if not already there
        const existingProduct = this.favoriteProducts.find(p => p.id == productId);
        if (!existingProduct) {
            const product = this.recommendations.find(p => p.id == productId);
            if (product) {
                this.favoriteProducts.push(product);
                this.renderFavorites();
                this.updateStatistics();
            }
        }
        
        this.updateFavoritesCount();
        showToast('Produit ajouté aux favoris', 'success');
    }
    
    setupEventListeners() {
        // Export favorites
        const exportBtn = document.getElementById('export-favorites');
        if (exportBtn) {
            exportBtn.addEventListener('click', () => {
                this.exportFavorites();
            });
        }
        
        // Import favorites
        const importBtn = document.getElementById('import-favorites');
        if (importBtn) {
            importBtn.addEventListener('click', () => {
                this.importFavorites();
            });
        }
        
        // Clear all favorites
        const clearAllBtn = document.getElementById('clear-all-favorites');
        if (clearAllBtn) {
            clearAllBtn.addEventListener('click', () => {
                this.clearAllFavorites();
            });
        }
        
        // Import file input
        const importInput = document.getElementById('import-input');
        if (importInput) {
            importInput.addEventListener('change', (e) => {
                this.handleImportFile(e.target.files[0]);
            });
        }
    }
    
    exportFavorites() {
        const favorites = this.favorites.getFavorites();
        
        if (favorites.length === 0) {
            showToast('Aucun favori à exporter', 'info');
            return;
        }
        
        const exportData = {
            version: '1.0',
            exportDate: new Date().toISOString(),
            favorites: favorites,
            productDetails: this.favoriteProducts
        };
        
        const dataStr = JSON.stringify(exportData, null, 2);
        const dataBlob = new Blob([dataStr], { type: 'application/json' });
        
        const link = document.createElement('a');
        link.href = URL.createObjectURL(dataBlob);
        link.download = `favoris-artisanat-${new Date().toISOString().split('T')[0]}.json`;
        link.click();
        
        showToast('Favoris exportés avec succès', 'success');
    }
    
    importFavorites() {
        const importInput = document.getElementById('import-input');
        if (importInput) {
            importInput.click();
        }
    }
    
    async handleImportFile(file) {
        if (!file) return;
        
        try {
            const text = await file.text();
            const importData = JSON.parse(text);
            
            if (!importData.favorites || !Array.isArray(importData.favorites)) {
                throw new Error('Format de fichier invalide');
            }
            
            // Clear current favorites
            this.favorites.clearAll();
            
            // Import new favorites
            importData.favorites.forEach(id => {
                this.favorites.addFavorite(id);
            });
            
            // Reload favorites
            await this.loadFavoriteProducts();
            this.updateFavoritesCount();
            this.updateStatistics();
            
            showToast(`${importData.favorites.length} favoris importés avec succès`, 'success');
            
        } catch (error) {
            console.error('Erreur lors de l\'import:', error);
            showToast('Erreur lors de l\'import du fichier', 'error');
        }
        
        // Reset file input
        const importInput = document.getElementById('import-input');
        if (importInput) {
            importInput.value = '';
        }
    }
    
    clearAllFavorites() {
        if (this.favoriteProducts.length === 0) {
            showToast('Aucun favori à effacer', 'info');
            return;
        }
        
        if (confirm('Êtes-vous sûr de vouloir effacer tous vos favoris ?')) {
            this.favorites.clearAll();
            this.favoriteProducts = [];
            
            this.showEmptyState();
            this.updateFavoritesCount();
            this.updateStatistics();
            
            showToast('Tous les favoris ont été effacés', 'info');
        }
    }
    
    showEmptyState() {
        const emptyState = document.getElementById('empty-favorites');
        const favoritesGrid = document.getElementById('favorites-grid');
        const favoritesList = document.getElementById('favorites-list');
        
        if (emptyState) emptyState.style.display = 'flex';
        if (favoritesGrid) favoritesGrid.style.display = 'none';
        if (favoritesList) favoritesList.style.display = 'none';
    }
    
    hideEmptyState() {
        const emptyState = document.getElementById('empty-favorites');
        const favoritesGrid = document.getElementById('favorites-grid');
        const favoritesList = document.getElementById('favorites-list');
        
        if (emptyState) emptyState.style.display = 'none';
        if (favoritesGrid) favoritesGrid.style.display = 'grid';
        if (favoritesList) favoritesList.style.display = 'block';
    }
    
    updateFavoritesCount() {
        const countElement = document.getElementById('favorites-count');
        if (countElement) {
            const count = this.favoriteProducts.length;
            countElement.textContent = `${count} produit${count > 1 ? 's' : ''} favori${count > 1 ? 's' : ''}`;
        }
    }
    
    updateStatistics() {
        const totalElement = document.getElementById('total-favorites');
        const categoriesElement = document.getElementById('favorites-categories');
        const artisansElement = document.getElementById('favorites-artisans');
        const valueElement = document.getElementById('favorites-value');
        
        if (totalElement) {
            totalElement.textContent = this.favoriteProducts.length;
        }
        
        if (categoriesElement) {
            const categories = new Set(this.favoriteProducts.map(p => p.category?.id)).size;
            categoriesElement.textContent = categories;
        }
        
        if (artisansElement) {
            const artisans = new Set(this.favoriteProducts.map(p => p.artisan?.id)).size;
            artisansElement.textContent = artisans;
        }
        
        if (valueElement) {
            const totalValue = this.favoriteProducts.reduce((sum, p) => sum + (p.price || 0), 0);
            valueElement.textContent = this.formatPrice(totalValue);
        }
    }
    
    formatPrice(price) {
        return new Intl.NumberFormat('fr-FR', {
            style: 'currency',
            currency: 'XOF',
            minimumFractionDigits: 0
        }).format(price);
    }
}

// Initialize the page when DOM is loaded
document.addEventListener('DOMContentLoaded', () => {
    new FavorisPage();
});

