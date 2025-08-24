import { API } from '../api.js';
import { Favorites } from '../ui/favorites.js';
import { showToast } from '../ui/toast.js';

class ProductsPage {
    constructor() {
        this.api = new API();
        this.favorites = new Favorites();
        this.currentPage = 1;
        this.currentFilters = {};
        this.products = [];
        this.categories = [];
        
        this.init();
    }
    
    async init() {
        await this.loadCategories();
        this.setupEventListeners();
        this.loadProducts();
        this.updateFavoritesCount();
    }
    
    async loadCategories() {
        try {
            this.categories = await this.api.getCategories();
            this.populateCategoryFilter();
        } catch (error) {
            console.error('Erreur lors du chargement des catégories:', error);
        }
    }
    
    populateCategoryFilter() {
        const categoryFilter = document.getElementById('category-filter');
        if (!categoryFilter) return;
        
        this.categories.forEach(category => {
            const option = document.createElement('option');
            option.value = category.id;
            option.textContent = category.name;
            categoryFilter.appendChild(option);
        });
    }
    
    setupEventListeners() {
        // Search input
        const searchInput = document.getElementById('search-input');
        if (searchInput) {
            searchInput.addEventListener('input', this.debounce(() => {
                this.currentFilters.q = searchInput.value.trim();
                this.currentPage = 1;
                this.loadProducts();
            }, 300));
        }
        
        // Category filter
        const categoryFilter = document.getElementById('category-filter');
        if (categoryFilter) {
            categoryFilter.addEventListener('change', () => {
                this.currentFilters.category = categoryFilter.value || undefined;
                this.currentPage = 1;
                this.loadProducts();
            });
        }
        
        // Price filters
        const priceMin = document.getElementById('price-min');
        const priceMax = document.getElementById('price-max');
        
        if (priceMin) {
            priceMin.addEventListener('change', () => {
                this.currentFilters.price_min = priceMin.value || undefined;
                this.currentPage = 1;
                this.loadProducts();
            });
        }
        
        if (priceMax) {
            priceMax.addEventListener('change', () => {
                this.currentFilters.price_max = priceMax.value || undefined;
                this.currentPage = 1;
                this.loadProducts();
            });
        }
        
        // Availability filter
        const availabilityFilter = document.getElementById('availability-filter');
        if (availabilityFilter) {
            availabilityFilter.addEventListener('change', () => {
                this.currentFilters.available = availabilityFilter.value || undefined;
                this.currentPage = 1;
                this.loadProducts();
            });
        }
        
        // Sort select
        const sortSelect = document.getElementById('sort-select');
        if (sortSelect) {
            sortSelect.addEventListener('change', () => {
                this.currentFilters.ordering = sortSelect.value;
                this.currentPage = 1;
                this.loadProducts();
            });
        }
        
        // Clear filters
        const clearFiltersBtn = document.getElementById('clear-filters');
        if (clearFiltersBtn) {
            clearFiltersBtn.addEventListener('click', () => {
                this.clearFilters();
            });
        }
        
        // View toggles
        const viewToggles = document.querySelectorAll('.view-toggle');
        viewToggles.forEach(toggle => {
            toggle.addEventListener('click', () => {
                this.toggleView(toggle);
            });
        });
        
        // Reset search
        const resetSearchBtn = document.getElementById('reset-search');
        if (resetSearchBtn) {
            resetSearchBtn.addEventListener('click', () => {
                this.clearFilters();
            });
        }
    }
    
    async loadProducts() {
        this.showLoading(true);
        this.hideEmptyState();
        
        try {
            const params = {
                page: this.currentPage,
                ...this.currentFilters
            };
            
            const response = await this.api.getProducts(params);
            this.products = response.results || response;
            this.totalCount = response.count || this.products.length;
            
            this.renderProducts();
            this.updateProductsCount();
            this.renderPagination(response);
            
        } catch (error) {
            console.error('Erreur lors du chargement des produits:', error);
            this.showEmptyState();
            showToast('Erreur lors du chargement des produits', 'error');
        } finally {
            this.showLoading(false);
        }
    }
    
    renderProducts() {
        const productsGrid = document.getElementById('products-grid');
        if (!productsGrid) return;
        
        if (this.products.length === 0) {
            this.showEmptyState();
            return;
        }
        
        productsGrid.innerHTML = this.products.map(product => this.renderProductCard(product)).join('');
        
        // Add event listeners to favorite buttons
        this.setupProductEventListeners();
    }
    
    renderProductCard(product) {
        const isFavorite = this.favorites.isFavorite(product.id);
        
        return `
            <article class="product-card" data-product-id="${product.id}">
                <div class="product-card__image">
                    <img src="${product.image || '/assets/images/placeholder.jpg'}" 
                         alt="${product.name}" 
                         loading="lazy">
                    <button class="product-card__favorite ${isFavorite ? 'active' : ''}" 
                            data-product-id="${product.id}"
                            aria-label="${isFavorite ? 'Retirer des favoris' : 'Ajouter aux favoris'}">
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
    }
    
    setupProductEventListeners() {
        const favoriteButtons = document.querySelectorAll('.product-card__favorite');
        favoriteButtons.forEach(button => {
            button.addEventListener('click', (e) => {
                e.preventDefault();
                const productId = button.dataset.productId;
                this.toggleFavorite(productId, button);
            });
        });
    }
    
    toggleFavorite(productId, button) {
        const isFavorite = this.favorites.isFavorite(productId);
        
        if (isFavorite) {
            this.favorites.removeFavorite(productId);
            button.classList.remove('active');
            button.setAttribute('aria-label', 'Ajouter aux favoris');
        } else {
            this.favorites.addFavorite(productId);
            button.classList.add('active');
            button.setAttribute('aria-label', 'Retirer des favoris');
        }
        
        this.updateFavoritesCount();
    }
    
    renderPagination(response) {
        const pagination = document.getElementById('pagination');
        if (!pagination || !response.count) return;
        
        const totalPages = Math.ceil(response.count / 12); // 12 products per page
        if (totalPages <= 1) {
            pagination.style.display = 'none';
            return;
        }
        
        pagination.style.display = 'flex';
        
        // Previous button
        const prevBtn = pagination.querySelector('.pagination__prev');
        prevBtn.disabled = this.currentPage === 1;
        
        // Next button
        const nextBtn = pagination.querySelector('.pagination__next');
        nextBtn.disabled = this.currentPage === totalPages;
        
        // Page numbers
        const pagesContainer = pagination.querySelector('.pagination__pages');
        pagesContainer.innerHTML = this.generatePageNumbers(this.currentPage, totalPages);
        
        // Add event listeners
        this.setupPaginationEventListeners();
    }
    
    generatePageNumbers(currentPage, totalPages) {
        let pages = '';
        const maxVisible = 5;
        
        let start = Math.max(1, currentPage - Math.floor(maxVisible / 2));
        let end = Math.min(totalPages, start + maxVisible - 1);
        
        if (end - start + 1 < maxVisible) {
            start = Math.max(1, end - maxVisible + 1);
        }
        
        for (let i = start; i <= end; i++) {
            pages += `
                <button class="pagination__page ${i === currentPage ? 'active' : ''}" 
                        data-page="${i}">
                    ${i}
                </button>
            `;
        }
        
        return pages;
    }
    
    setupPaginationEventListeners() {
        const pageButtons = document.querySelectorAll('.pagination__page');
        pageButtons.forEach(button => {
            button.addEventListener('click', () => {
                this.currentPage = parseInt(button.dataset.page);
                this.loadProducts();
                window.scrollTo({ top: 0, behavior: 'smooth' });
            });
        });
        
        const prevBtn = document.querySelector('.pagination__prev');
        const nextBtn = document.querySelector('.pagination__next');
        
        if (prevBtn) {
            prevBtn.addEventListener('click', () => {
                if (this.currentPage > 1) {
                    this.currentPage--;
                    this.loadProducts();
                    window.scrollTo({ top: 0, behavior: 'smooth' });
                }
            });
        }
        
        if (nextBtn) {
            nextBtn.addEventListener('click', () => {
                this.currentPage++;
                this.loadProducts();
                window.scrollTo({ top: 0, behavior: 'smooth' });
            });
        }
    }
    
    toggleView(clickedToggle) {
        const viewToggles = document.querySelectorAll('.view-toggle');
        const productsGrid = document.getElementById('products-grid');
        
        viewToggles.forEach(toggle => toggle.classList.remove('active'));
        clickedToggle.classList.add('active');
        
        if (clickedToggle.classList.contains('view-toggle--list')) {
            productsGrid.classList.add('products__grid--list');
        } else {
            productsGrid.classList.remove('products__grid--list');
        }
    }
    
    clearFilters() {
        this.currentFilters = {};
        this.currentPage = 1;
        
        // Reset form inputs
        const searchInput = document.getElementById('search-input');
        const categoryFilter = document.getElementById('category-filter');
        const priceMin = document.getElementById('price-min');
        const priceMax = document.getElementById('price-max');
        const availabilityFilter = document.getElementById('availability-filter');
        const sortSelect = document.getElementById('sort-select');
        
        if (searchInput) searchInput.value = '';
        if (categoryFilter) categoryFilter.value = '';
        if (priceMin) priceMin.value = '';
        if (priceMax) priceMax.value = '';
        if (availabilityFilter) availabilityFilter.value = '';
        if (sortSelect) sortSelect.value = 'created_at';
        
        this.loadProducts();
    }
    
    showLoading(show) {
        const loading = document.getElementById('loading');
        if (loading) {
            loading.style.display = show ? 'flex' : 'none';
        }
    }
    
    showEmptyState() {
        const emptyState = document.getElementById('empty-state');
        const productsGrid = document.getElementById('products-grid');
        const pagination = document.getElementById('pagination');
        
        if (emptyState) emptyState.style.display = 'flex';
        if (productsGrid) productsGrid.style.display = 'none';
        if (pagination) pagination.style.display = 'none';
    }
    
    hideEmptyState() {
        const emptyState = document.getElementById('empty-state');
        const productsGrid = document.getElementById('products-grid');
        
        if (emptyState) emptyState.style.display = 'none';
        if (productsGrid) productsGrid.style.display = 'grid';
    }
    
    updateProductsCount() {
        const countElement = document.getElementById('products-count');
        if (countElement) {
            countElement.textContent = `${this.totalCount} produit${this.totalCount > 1 ? 's' : ''} trouvé${this.totalCount > 1 ? 's' : ''}`;
        }
    }
    
    updateFavoritesCount() {
        const countElement = document.querySelector('.favorites-count');
        if (countElement) {
            const count = this.favorites.getFavorites().length;
            countElement.textContent = count;
        }
    }
    
    formatPrice(price) {
        return new Intl.NumberFormat('fr-FR', {
            style: 'currency',
            currency: 'XOF',
            minimumFractionDigits: 0
        }).format(price);
    }
    
    debounce(func, wait) {
        let timeout;
        return function executedFunction(...args) {
            const later = () => {
                clearTimeout(timeout);
                func(...args);
            };
            clearTimeout(timeout);
            timeout = setTimeout(later, wait);
        };
    }
}

// Initialize the page when DOM is loaded
document.addEventListener('DOMContentLoaded', () => {
    new ProductsPage();
});

