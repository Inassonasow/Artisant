// ===== GESTION DES PRODUITS D'ARTISANAT SÉNÉGALAIS =====

import { produitsSenegal, categoriesSenegal } from './data/artisanat-senegal.js';

class ProductsManager {
    constructor() {
        this.products = produitsSenegal;
        this.filteredProducts = [...this.products];
        this.currentCategory = 'all';
        this.currentSort = 'name';
        this.currentPage = 1;
        this.productsPerPage = 8;
        
        this.init();
    }

    init() {
        this.bindEvents();
        this.renderProducts();
        this.updateFilters();
    }

    bindEvents() {
        // Filtres par catégorie
        document.querySelectorAll('.filter-btn').forEach(btn => {
            btn.addEventListener('click', (e) => {
                this.filterByCategory(e.target.dataset.category);
            });
        });

        // Recherche
        const searchInput = document.getElementById('search-input');
        const searchBtn = document.getElementById('search-btn');
        
        if (searchInput) {
            searchInput.addEventListener('input', (e) => {
                this.searchProducts(e.target.value);
            });
        }
        
        if (searchBtn) {
            searchBtn.addEventListener('click', () => {
                this.searchProducts(searchInput.value);
            });
        }

        // Tri
        const sortSelect = document.getElementById('sort-select');
        if (sortSelect) {
            sortSelect.addEventListener('change', (e) => {
                this.sortProducts(e.target.value);
            });
        }

        // Boutons favoris
        document.addEventListener('click', (e) => {
            if (e.target.classList.contains('add-to-favorites')) {
                this.toggleFavorite(e.target.dataset.productId);
            }
        });

        // Pagination
        document.addEventListener('click', (e) => {
            if (e.target.classList.contains('pagination__page')) {
                this.goToPage(parseInt(e.target.textContent));
            }
            
            if (e.target.classList.contains('pagination__btn--next')) {
                this.nextPage();
            }
            
            if (e.target.classList.contains('pagination__btn--prev')) {
                this.previousPage();
            }
        });
    }

    filterByCategory(category) {
        this.currentCategory = category;
        this.currentPage = 1;
        
        // Mise à jour des boutons de filtre
        document.querySelectorAll('.filter-btn').forEach(btn => {
            btn.classList.remove('active');
            if (btn.dataset.category === category) {
                btn.classList.add('active');
            }
        });

        // Filtrage des produits
        if (category === 'all') {
            this.filteredProducts = [...this.products];
        } else {
            this.filteredProducts = this.products.filter(product => 
                product.category.toLowerCase() === category
            );
        }

        this.renderProducts();
        this.updatePagination();
    }

    searchProducts(query) {
        if (!query.trim()) {
            this.filteredProducts = [...this.products];
        } else {
            const searchTerm = query.toLowerCase();
            this.filteredProducts = this.products.filter(product => 
                product.name.toLowerCase().includes(searchTerm) ||
                product.description.toLowerCase().includes(searchTerm) ||
                product.category.toLowerCase().includes(searchTerm) ||
                product.artisan.toLowerCase().includes(searchTerm)
            );
        }

        this.currentPage = 1;
        this.renderProducts();
        this.updatePagination();
    }

    sortProducts(sortType) {
        this.currentSort = sortType;
        
        switch (sortType) {
            case 'name':
                this.filteredProducts.sort((a, b) => a.name.localeCompare(b.name));
                break;
            case 'price-low':
                this.filteredProducts.sort((a, b) => a.price - b.price);
                break;
            case 'price-high':
                this.filteredProducts.sort((a, b) => b.price - a.price);
                break;
            case 'rating':
                this.filteredProducts.sort((a, b) => b.rating - a.rating);
                break;
            case 'newest':
                this.filteredProducts.sort((a, b) => new Date(b.date) - new Date(a.date));
                break;
        }

        this.renderProducts();
    }

    renderProducts() {
        const productsGrid = document.getElementById('products-grid');
        if (!productsGrid) return;

        const startIndex = (this.currentPage - 1) * this.productsPerPage;
        const endIndex = startIndex + this.productsPerPage;
        const productsToShow = this.filteredProducts.slice(startIndex, endIndex);

        if (productsToShow.length === 0) {
            productsGrid.innerHTML = `
                <div class="no-products">
                    <h3>Aucun produit trouvé</h3>
                    <p>Essayez de modifier vos critères de recherche ou de filtre.</p>
                </div>
            `;
            return;
        }

        productsGrid.innerHTML = productsToShow.map(product => this.createProductCard(product)).join('');
        this.updateFilters();
    }

    createProductCard(product) {
        const isFavorite = this.isFavorite(product.id);
        const favoriteClass = isFavorite ? 'favorited' : '';
        const favoriteText = isFavorite ? 'Retirer des Favoris' : 'Ajouter aux Favoris';
        const favoriteIcon = isFavorite ? '💔' : '❤️';

        return `
            <article class="product-card" data-category="${product.category.toLowerCase()}">
                <div class="product-card__image">
                    <img src="${product.image}" alt="${product.name}" class="product-card__img">
                    ${product.badge ? `<div class="product-card__badge">${product.badge}</div>` : ''}
                </div>
                <div class="product-card__content">
                    <span class="product-card__category">${this.getCategoryIcon(product.category)} ${product.category}</span>
                    <h3 class="product-card__title">${product.name}</h3>
                    <div class="product-card__rating">
                        ${'⭐'.repeat(Math.floor(product.rating))} <span>(${product.reviews} avis)</span>
                    </div>
                    <p class="product-card__price">${this.formatPrice(product.price)} ${product.currency}</p>
                    <p class="product-card__description">${product.description}</p>
                    <div class="product-card__details">
                        <span class="detail-item">📍 ${product.origin}</span>
                        <span class="detail-item">👨‍🎨 ${product.artisan}</span>
                        ${product.dimensions ? `<span class="detail-item">📏 ${product.dimensions}</span>` : ''}
                    </div>
                    <div class="product-card__actions">
                        <a href="product.html?id=${product.id}" class="product-card__btn product-card__btn--primary">Voir Détails</a>
                        <button class="product-card__btn product-card__btn--secondary add-to-favorites ${favoriteClass}" 
                                data-product-id="${product.id}">
                            ${favoriteIcon} ${favoriteText}
                        </button>
                    </div>
                </div>
            </article>
        `;
    }

    getCategoryIcon(category) {
        const icons = {
            'Tisserands': '🧵',
            'Bijoutiers': '💍',
            'Sculpteurs': '🗿',
            'Potiers': '🏺',
            'Cordonniers': '👞',
            'Charpentiers': '🪑',
            'Vanniers': '🧺'
        };
        return icons[category] || '🎨';
    }

    formatPrice(price) {
        return price.toLocaleString('fr-FR');
    }

    toggleFavorite(productId) {
        const favorites = JSON.parse(localStorage.getItem('favorites') || '[]');
        const index = favorites.indexOf(productId);
        
        if (index > -1) {
            favorites.splice(index, 1);
        } else {
            favorites.push(productId);
        }
        
        localStorage.setItem('favorites', JSON.stringify(favorites));
        this.updateFavoritesCount();
        this.renderProducts(); // Re-render pour mettre à jour l'état des boutons
    }

    isFavorite(productId) {
        const favorites = JSON.parse(localStorage.getItem('favorites') || '[]');
        return favorites.includes(productId);
    }

    updateFavoritesCount() {
        const favorites = JSON.parse(localStorage.getItem('favorites') || '[]');
        const countElement = document.getElementById('favorites-count');
        if (countElement) {
            countElement.textContent = favorites.length;
        }
    }

    updateFilters() {
        const categoryCounts = {};
        this.products.forEach(product => {
            const category = product.category;
            categoryCounts[category] = (categoryCounts[category] || 0) + 1;
        });

        // Mise à jour des compteurs sur les boutons de filtre
        document.querySelectorAll('.filter-btn').forEach(btn => {
            const category = btn.dataset.category;
            if (category !== 'all') {
                const count = categoryCounts[category] || 0;
                btn.textContent = `${btn.textContent.split(' ')[0]} ${btn.textContent.split(' ')[1]} (${count})`;
            }
        });
    }

    updatePagination() {
        const totalPages = Math.ceil(this.filteredProducts.length / this.productsPerPage);
        const pagination = document.querySelector('.pagination');
        
        if (!pagination) return;

        const prevBtn = pagination.querySelector('.pagination__btn--prev');
        const nextBtn = pagination.querySelector('.pagination__btn--next');
        const pagesContainer = pagination.querySelector('.pagination__pages');

        // Mise à jour des boutons précédent/suivant
        prevBtn.disabled = this.currentPage === 1;
        nextBtn.disabled = this.currentPage === totalPages;

        // Mise à jour des pages
        pagesContainer.innerHTML = '';
        for (let i = 1; i <= totalPages; i++) {
            const pageBtn = document.createElement('button');
            pageBtn.className = `pagination__page ${i === this.currentPage ? 'active' : ''}`;
            pageBtn.textContent = i;
            pagesContainer.appendChild(pageBtn);
        }
    }

    goToPage(page) {
        this.currentPage = page;
        this.renderProducts();
        this.updatePagination();
        window.scrollTo({ top: 0, behavior: 'smooth' });
    }

    nextPage() {
        const totalPages = Math.ceil(this.filteredProducts.length / this.productsPerPage);
        if (this.currentPage < totalPages) {
            this.goToPage(this.currentPage + 1);
        }
    }

    previousPage() {
        if (this.currentPage > 1) {
            this.goToPage(this.currentPage - 1);
        }
    }

    // Méthode pour charger des produits depuis l'API
    async loadProductsFromAPI() {
        try {
            const response = await fetch('http://localhost:8001/api/products/');
            if (response.ok) {
                const data = await response.json();
                this.products = data.results || data;
                this.filteredProducts = [...this.products];
                this.renderProducts();
                this.updatePagination();
            }
        } catch (error) {
            console.log('Utilisation des données locales :', error.message);
        }
    }
}

// Initialisation quand le DOM est chargé
document.addEventListener('DOMContentLoaded', () => {
    const productsManager = new ProductsManager();
    
    // Mise à jour du compteur de favoris
    productsManager.updateFavoritesCount();
    
    // Tentative de chargement depuis l'API
    productsManager.loadProductsFromAPI();
});

// Export pour utilisation dans d'autres modules
export default ProductsManager;
