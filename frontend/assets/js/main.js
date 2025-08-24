/**
 * Fichier principal de l'application
 * Initialise tous les modules et gère l'état global
 */

import { API } from './api.js';
import { Menu } from './ui/menu.js';
import { ThemeToggle } from './ui/theme-toggle.js';
import { Favorites } from './ui/favorites.js';
import { I18n } from './ui/i18n.js';

// Configuration globale
const CONFIG = {
            API_BASE_URL: 'http://localhost:8001/api',
    DEFAULT_LANGUAGE: 'fr',
    SUPPORTED_LANGUAGES: ['fr', 'en']
};

// Classe principale de l'application
class App {
    constructor() {
        this.api = new API(CONFIG.API_BASE_URL);
        this.menu = null;
        this.themeToggle = null;
        this.favorites = null;
        this.i18n = null;
        this.currentPage = this.getCurrentPage();
        
        this.init();
    }
    
    async init() {
        try {
            // Initialiser les modules UI
            this.initUI();
            
            // Initialiser l'internationalisation
            await this.initI18n();
            
            // Initialiser les fonctionnalités spécifiques à la page
            await this.initPageFeatures();
            
            // Mettre à jour le compteur de favoris
            this.updateFavoritesCount();
            
            console.log('Application initialisée avec succès');
        } catch (error) {
            console.error('Erreur lors de l\'initialisation:', error);
            this.showError('Erreur lors du chargement de l\'application');
        }
    }
    
    initUI() {
        // Initialiser le menu mobile
        this.menu = new Menu();
        
        // Initialiser le toggle de thème
        this.themeToggle = new ThemeToggle();
        
        // Initialiser la gestion des favoris
        this.favorites = new Favorites();
    }
    
    async initI18n() {
        this.i18n = new I18n(CONFIG.DEFAULT_LANGUAGE, CONFIG.SUPPORTED_LANGUAGES);
        await this.i18n.init();
    }
    
    async initPageFeatures() {
        switch (this.currentPage) {
            case 'index':
                await this.initHomePage();
                break;
            case 'produits':
                await this.initProductsPage();
                break;
            case 'artisans':
                await this.initArtisansPage();
                break;
            case 'produit':
                await this.initProductPage();
                break;
            case 'contact':
                await this.initContactPage();
                break;
            case 'favoris':
                await this.initFavoritesPage();
                break;
            default:
                console.log('Page non reconnue:', this.currentPage);
        }
    }
    
    async initHomePage() {
        try {
            // Charger les catégories
            await this.loadCategories();
            
            // Charger les produits à la une
            await this.loadFeaturedProducts();
            
            // Charger les statistiques
            await this.loadStats();
        } catch (error) {
            console.error('Erreur lors du chargement de la page d\'accueil:', error);
        }
    }
    
    async loadCategories() {
        try {
            const categories = await this.api.getCategories();
            this.renderCategories(categories);
        } catch (error) {
            console.error('Erreur lors du chargement des catégories:', error);
        }
    }
    
    renderCategories(categories) {
        const container = document.getElementById('categories-grid');
        if (!container) return;
        
        container.innerHTML = categories.map(category => `
            <div class="category-card">
                <div class="category-card__icon">
                    <svg fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M19 11H5m14 0a2 2 0 012 2v6a2 2 0 01-2 2H5a2 2 0 01-2-2v-6a2 2 0 012-2m14 0V9a2 2 0 00-2-2M5 11V9a2 2 0 012-2m0 0V5a2 2 0 012-2h6a2 2 0 012 2v2M7 7h10"></path>
                    </svg>
                </div>
                <h3 class="category-card__title">${category.name}</h3>
                <p class="category-card__description">${category.description || ''}</p>
            </div>
        `).join('');
    }
    
    async loadFeaturedProducts() {
        try {
            const products = await this.api.getProducts({ limit: 3 });
            this.renderFeaturedProducts(products);
        } catch (error) {
            console.error('Erreur lors du chargement des produits à la une:', error);
        }
    }
    
    renderFeaturedProducts(products) {
        const container = document.getElementById('featured-products');
        if (!container) return;
        
        container.innerHTML = products.map(product => `
            <div class="product-card">
                <div class="product-card__image">
                    <img src="${product.images?.[0] || 'assets/img/placeholder.jpg'}" 
                         alt="${product.name}" 
                         class="product-card__img" 
                         loading="lazy">
                    ${!product.available ? '<span class="product-card__badge">Indisponible</span>' : ''}
                </div>
                <div class="product-card__content">
                    <h3 class="product-card__title">${product.name}</h3>
                    <div class="product-card__price">${this.formatPrice(product.price)} FCFA</div>
                    <div class="product-card__artisan">Par ${product.artisan}</div>
                    <div class="product-card__rating">
                        <div class="product-card__stars">
                            ${this.renderStars(product.average_rating || 0)}
                        </div>
                        <span class="product-card__rating-text">${product.average_rating?.toFixed(1) || '0'} / 5</span>
                    </div>
                    <div class="product-card__actions">
                        <button class="product-card__favorite" data-product-id="${product.id}">
                            <svg fill="none" stroke="currentColor" viewBox="0 0 24 24">
                                <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4.318 6.318a4.5 4.5 0 000 6.364L12 20.364l7.682-7.682a4.5 4.5 0 00-6.364-6.364L12 7.636l-1.318-1.318a4.5 4.5 0 00-6.364 0z"></path>
                            </svg>
                        </button>
                        <a href="produit.html?id=${product.id}" class="btn btn--primary product-card__view">
                            Voir le produit
                        </a>
                    </div>
                </div>
            </div>
        `).join('');
        
        // Ajouter les événements pour les favoris
        this.addFavoriteEvents();
    }
    
    renderStars(rating) {
        const fullStars = Math.floor(rating);
        const hasHalfStar = rating % 1 >= 0.5;
        const emptyStars = 5 - fullStars - (hasHalfStar ? 1 : 0);
        
        let stars = '';
        
        // Étoiles pleines
        for (let i = 0; i < fullStars; i++) {
            stars += '<svg class="product-card__star" fill="currentColor" viewBox="0 0 24 24"><path d="M11.049 2.927c.3-.921 1.603-.921 1.902 0l1.519 4.674a1 1 0 00.95.69h4.915c.969 0 1.371 1.24.588 1.81l-3.976 2.888a1 1 0 00-.363 1.118l1.518 4.674c.3.922-.755 1.688-1.538 1.118l-3.976-2.888a1 1 0 00-1.176 0l-3.976 2.888c-.783.57-1.838-.197-1.538-1.118l1.518-4.674a1 1 0 00-.363-1.118l-3.976-2.888c-.784-.57-.38-1.81.588-1.81h4.914a1 1 0 00.951-.69l1.519-4.674z"></path></svg>';
        }
        
        // Demi-étoile
        if (hasHalfStar) {
            stars += '<svg class="product-card__star" fill="currentColor" viewBox="0 0 24 24"><path d="M11.049 2.927c.3-.921 1.603-.921 1.902 0l1.519 4.674a1 1 0 00.95.69h4.915c.969 0 1.371 1.24.588 1.81l-3.976 2.888a1 1 0 00-.363 1.118l1.518 4.674c.3.922-.755 1.688-1.538 1.118l-3.976-2.888a1 1 0 00-1.176 0l-3.976 2.888c-.783.57-1.838-.197-1.538-1.118l1.518-4.674a1 1 0 00-.363-1.118l-3.976-2.888c-.784-.57-.38-1.81.588-1.81h4.914a1 1 0 00.951-.69l1.519-4.674z"></path></svg>';
        }
        
        // Étoiles vides
        for (let i = 0; i < emptyStars; i++) {
            stars += '<svg class="product-card__star product-card__star--empty" fill="currentColor" viewBox="0 0 24 24"><path d="M11.049 2.927c.3-.921 1.603-.921 1.902 0l1.519 4.674a1 1 0 00.95.69h4.915c.969 0 1.371 1.24.588 1.81l-3.976 2.888a1 1 0 00-.363 1.118l1.518 4.674c.3.922-.755 1.688-1.538 1.118l-3.976-2.888a1 1 0 00-1.176 0l-3.976 2.888c-.783.57-1.838-.197-1.538-1.118l1.518-4.674a1 1 0 00-.363-1.118l-3.976-2.888c-.784-.57-.38-1.81.588-1.81h4.914a1 1 0 00.951-.69l1.519-4.674z"></path></svg>';
        }
        
        return stars;
    }
    
    async loadStats() {
        try {
            const [artisans, products] = await Promise.all([
                this.api.getArtisans(),
                this.api.getProducts()
            ]);
            
            // Compter les régions uniques
            const regions = new Set(artisans.map(artisan => artisan.region));
            
            document.getElementById('artisans-count').textContent = artisans.length;
            document.getElementById('products-count').textContent = products.length;
            document.getElementById('regions-count').textContent = regions.size;
        } catch (error) {
            console.error('Erreur lors du chargement des statistiques:', error);
        }
    }
    
    addFavoriteEvents() {
        const favoriteButtons = document.querySelectorAll('.product-card__favorite');
        favoriteButtons.forEach(button => {
            button.addEventListener('click', (e) => {
                e.preventDefault();
                const productId = button.dataset.productId;
                this.favorites.toggleFavorite(productId);
                this.updateFavoriteButton(button, productId);
            });
        });
    }
    
    updateFavoriteButton(button, productId) {
        const isFavorite = this.favorites.isFavorite(productId);
        button.classList.toggle('product-card__favorite--active', isFavorite);
    }
    
    updateFavoritesCount() {
        const count = this.favorites.getCount();
        const countElement = document.getElementById('favorites-count');
        if (countElement) {
            countElement.textContent = count;
        }
    }
    
    formatPrice(price) {
        return new Intl.NumberFormat('fr-FR').format(price);
    }
    
    getCurrentPage() {
        const path = window.location.pathname;
        if (path.includes('produits.html')) return 'produits';
        if (path.includes('artisans.html')) return 'artisans';
        if (path.includes('produit.html')) return 'produit';
        if (path.includes('contact.html')) return 'contact';
        if (path.includes('favoris.html')) return 'favoris';
        return 'index';
    }
    
    showError(message) {
        console.error(message);
        // Ici on pourrait afficher une notification d'erreur
    }
}

// Initialiser l'application quand le DOM est prêt
document.addEventListener('DOMContentLoaded', () => {
    new App();
});

// Exporter pour utilisation dans d'autres modules si nécessaire
window.App = App;




