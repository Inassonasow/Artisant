import { API } from '../api.js';
import { Favorites } from '../ui/favorites.js';
import { showToast } from '../ui/toast.js';

class ArtisansPage {
    constructor() {
        this.api = new API();
        this.favorites = new Favorites();
        this.currentPage = 1;
        this.currentFilters = {};
        this.artisans = [];
        
        this.init();
    }
    
    async init() {
        this.setupEventListeners();
        this.loadArtisans();
        this.updateFavoritesCount();
    }
    
    setupEventListeners() {
        // Search input
        const searchInput = document.getElementById('search-input');
        if (searchInput) {
            searchInput.addEventListener('input', this.debounce(() => {
                this.currentFilters.q = searchInput.value.trim();
                this.currentPage = 1;
                this.loadArtisans();
            }, 300));
        }
        
        // Region filter
        const regionFilter = document.getElementById('region-filter');
        if (regionFilter) {
            regionFilter.addEventListener('change', () => {
                this.currentFilters.region = regionFilter.value || undefined;
                this.currentPage = 1;
                this.loadArtisans();
            });
        }
        
        // Specialty filter
        const specialtyFilter = document.getElementById('specialty-filter');
        if (specialtyFilter) {
            specialtyFilter.addEventListener('change', () => {
                this.currentFilters.specialty = specialtyFilter.value || undefined;
                this.currentPage = 1;
                this.loadArtisans();
            });
        }
        
        // Sort select
        const sortSelect = document.getElementById('sort-select');
        if (sortSelect) {
            sortSelect.addEventListener('change', () => {
                this.currentFilters.ordering = sortSelect.value;
                this.currentPage = 1;
                this.loadArtisans();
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
    
    async loadArtisans() {
        this.showLoading(true);
        this.hideEmptyState();
        
        try {
            const params = {
                page: this.currentPage,
                ...this.currentFilters
            };
            
            const response = await this.api.getArtisans(params);
            this.artisans = response.results || response;
            this.totalCount = response.count || this.artisans.length;
            
            this.renderArtisans();
            this.updateArtisansCount();
            this.renderPagination(response);
            
        } catch (error) {
            console.error('Erreur lors du chargement des artisans:', error);
            this.showEmptyState();
            showToast('Erreur lors du chargement des artisans', 'error');
        } finally {
            this.showLoading(false);
        }
    }
    
    renderArtisans() {
        const artisansGrid = document.getElementById('artisans-grid');
        if (!artisansGrid) return;
        
        if (this.artisans.length === 0) {
            this.showEmptyState();
            return;
        }
        
        artisansGrid.innerHTML = this.artisans.map(artisan => this.renderArtisanCard(artisan)).join('');
        
        // Add event listeners to artisan cards
        this.setupArtisanEventListeners();
    }
    
    renderArtisanCard(artisan) {
        return `
            <article class="artisan-card" data-artisan-id="${artisan.id}">
                <div class="artisan-card__image">
                    <img src="${artisan.image || '/assets/images/placeholder-artisan.jpg'}" 
                         alt="${artisan.name}" 
                         loading="lazy">
                </div>
                
                <div class="artisan-card__content">
                    <h3 class="artisan-card__title">
                        <a href="artisan.html?id=${artisan.id}">${artisan.name}</a>
                    </h3>
                    
                    <p class="artisan-card__description">${artisan.bio || 'Aucune description disponible'}</p>
                    
                    <div class="artisan-card__meta">
                        <span class="artisan-card__region">${artisan.region || 'Région non spécifiée'}</span>
                        <span class="artisan-card__specialty">${artisan.specialty || 'Spécialité non spécifiée'}</span>
                    </div>
                    
                    <div class="artisan-card__stats">
                        <div class="stat">
                            <span class="stat__label">Expérience</span>
                            <span class="stat__value">${artisan.experience_years || 0} ans</span>
                        </div>
                        <div class="stat">
                            <span class="stat__label">Produits</span>
                            <span class="stat__value">${artisan.products_count || 0}</span>
                        </div>
                    </div>
                    
                    <div class="artisan-card__footer">
                        <a href="artisan.html?id=${artisan.id}" class="btn btn--outline">Voir le profil</a>
                        <a href="products.html?artisan=${artisan.id}" class="btn btn--primary">Voir les produits</a>
                    </div>
                </div>
            </article>
        `;
    }
    
    setupArtisanEventListeners() {
        const artisanCards = document.querySelectorAll('.artisan-card');
        artisanCards.forEach(card => {
            const artisanId = card.dataset.artisanId;
            
            // Add click event for the entire card
            card.addEventListener('click', (e) => {
                if (!e.target.closest('a') && !e.target.closest('button')) {
                    window.location.href = `artisan.html?id=${artisanId}`;
                }
            });
        });
    }
    
    renderPagination(response) {
        const pagination = document.getElementById('pagination');
        if (!pagination || !response.count) return;
        
        const totalPages = Math.ceil(response.count / 12); // 12 artisans per page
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
                this.loadArtisans();
                window.scrollTo({ top: 0, behavior: 'smooth' });
            });
        });
        
        const prevBtn = document.querySelector('.pagination__prev');
        const nextBtn = document.querySelector('.pagination__next');
        
        if (prevBtn) {
            prevBtn.addEventListener('click', () => {
                if (this.currentPage > 1) {
                    this.currentPage--;
                    this.loadArtisans();
                    window.scrollTo({ top: 0, behavior: 'smooth' });
                }
            });
        }
        
        if (nextBtn) {
            nextBtn.addEventListener('click', () => {
                this.currentPage++;
                this.loadArtisans();
                window.scrollTo({ top: 0, behavior: 'smooth' });
            });
        }
    }
    
    toggleView(clickedToggle) {
        const viewToggles = document.querySelectorAll('.view-toggle');
        const artisansGrid = document.getElementById('artisans-grid');
        
        viewToggles.forEach(toggle => toggle.classList.remove('active'));
        clickedToggle.classList.add('active');
        
        if (clickedToggle.classList.contains('view-toggle--list')) {
            artisansGrid.classList.add('artisans__grid--list');
        } else {
            artisansGrid.classList.remove('artisans__grid--list');
        }
    }
    
    clearFilters() {
        this.currentFilters = {};
        this.currentPage = 1;
        
        // Reset form inputs
        const searchInput = document.getElementById('search-input');
        const regionFilter = document.getElementById('region-filter');
        const specialtyFilter = document.getElementById('specialty-filter');
        const sortSelect = document.getElementById('sort-select');
        
        if (searchInput) searchInput.value = '';
        if (regionFilter) regionFilter.value = '';
        if (specialtyFilter) specialtyFilter.value = '';
        if (sortSelect) sortSelect.value = 'name';
        
        this.loadArtisans();
    }
    
    showLoading(show) {
        const loading = document.getElementById('loading');
        if (loading) {
            loading.style.display = show ? 'flex' : 'none';
        }
    }
    
    showEmptyState() {
        const emptyState = document.getElementById('empty-state');
        const artisansGrid = document.getElementById('artisans-grid');
        const pagination = document.getElementById('pagination');
        
        if (emptyState) emptyState.style.display = 'flex';
        if (artisansGrid) artisansGrid.style.display = 'none';
        if (pagination) pagination.style.display = 'none';
    }
    
    hideEmptyState() {
        const emptyState = document.getElementById('empty-state');
        const artisansGrid = document.getElementById('artisans-grid');
        
        if (emptyState) emptyState.style.display = 'none';
        if (artisansGrid) artisansGrid.style.display = 'grid';
    }
    
    updateArtisansCount() {
        const countElement = document.getElementById('artisans-count');
        if (countElement) {
            countElement.textContent = `${this.totalCount} artisan${this.totalCount > 1 ? 's' : ''} trouvé${this.totalCount > 1 ? 's' : ''}`;
        }
    }
    
    updateFavoritesCount() {
        const countElement = document.querySelector('.favorites-count');
        if (countElement) {
            const count = this.favorites.getFavorites().length;
            countElement.textContent = count;
        }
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
    new ArtisansPage();
});

