import { API } from '../api.js';
import { Favorites } from '../ui/favorites.js';
import { showToast } from '../ui/toast.js';

class ProductPage {
    constructor() {
        this.api = new API();
        this.favorites = new Favorites();
        this.product = null;
        this.artisan = null;
        this.testimonials = [];
        this.relatedProducts = [];
        this.currentImageIndex = 0;
        
        this.init();
    }
    
    async init() {
        const productId = this.getProductIdFromUrl();
        if (!productId) {
            this.showError('ID du produit non trouvé');
            return;
        }
        
        await this.loadProduct(productId);
        this.setupEventListeners();
        this.updateFavoritesCount();
    }
    
    getProductIdFromUrl() {
        const urlParams = new URLSearchParams(window.location.search);
        return urlParams.get('id');
    }
    
    async loadProduct(productId) {
        try {
            this.showLoading(true);
            
            // Load product details
            this.product = await this.api.getProduct(productId);
            
            // Load artisan info
            if (this.product.artisan) {
                this.artisan = await this.api.getArtisan(this.product.artisan);
            }
            
            // Load testimonials
            this.testimonials = await this.api.getProductTestimonials(productId);
            
            // Load related products
            this.relatedProducts = await this.api.getProducts({
                category: this.product.category?.id,
                limit: 4,
                exclude: productId
            });
            
            this.renderPage();
            
        } catch (error) {
            console.error('Erreur lors du chargement du produit:', error);
            this.showError('Erreur lors du chargement du produit');
        } finally {
            this.showLoading(false);
        }
    }
    
    renderPage() {
        this.updatePageTitle();
        this.renderProductInfo();
        this.renderArtisanInfo();
        this.renderTestimonials();
        this.renderRelatedProducts();
        this.setupImageGallery();
    }
    
    updatePageTitle() {
        if (this.product) {
            document.title = `${this.product.name} - Plateforme Artisanat Sénégalais`;
            
            // Update breadcrumb
            const productNameElement = document.getElementById('product-name');
            if (productNameElement) {
                productNameElement.textContent = this.product.name;
            }
        }
    }
    
    renderProductInfo() {
        if (!this.product) return;
        
        // Update main product info
        const titleElement = document.getElementById('product-title');
        const categoryElement = document.getElementById('product-category');
        const artisanElement = document.getElementById('product-artisan');
        const priceElement = document.getElementById('product-price');
        const availabilityElement = document.getElementById('product-availability');
        const descriptionElement = document.getElementById('product-description');
        
        if (titleElement) titleElement.textContent = this.product.name;
        if (categoryElement) categoryElement.textContent = this.product.category?.name || 'Catégorie';
        if (artisanElement) artisanElement.textContent = this.product.artisan?.name || 'Artisan';
        if (priceElement) priceElement.textContent = this.formatPrice(this.product.price);
        if (availabilityElement) {
            availabilityElement.textContent = this.product.available ? 'Disponible' : 'Non disponible';
            availabilityElement.className = `availability ${this.product.available ? 'available' : 'unavailable'}`;
        }
        if (descriptionElement) descriptionElement.textContent = this.product.description;
        
        // Update rating
        this.renderRating();
        
        // Update product details
        this.renderProductDetails();
        
        // Update favorite button
        this.updateFavoriteButton();
        
        // Update main image
        this.updateMainImage();
    }
    
    renderRating() {
        const ratingElement = document.getElementById('product-rating');
        const ratingCountElement = document.getElementById('rating-count');
        
        if (!ratingElement) return;
        
        const rating = this.product.average_rating || 0;
        const count = this.testimonials.length;
        
        ratingElement.innerHTML = this.generateRatingStars(rating);
        
        if (ratingCountElement) {
            ratingCountElement.textContent = `(${count} avis)`;
        }
    }
    
    generateRatingStars(rating) {
        let stars = '';
        const fullStars = Math.floor(rating);
        const hasHalfStar = rating % 1 >= 0.5;
        
        for (let i = 0; i < 5; i++) {
            if (i < fullStars) {
                stars += '<svg class="icon icon--star-filled" aria-hidden="true"><use href="#star"></use></svg>';
            } else if (i === fullStars && hasHalfStar) {
                stars += '<svg class="icon icon--star-half" aria-hidden="true"><use href="#star"></use></svg>';
            } else {
                stars += '<svg class="icon icon--star" aria-hidden="true"><use href="#star"></use></svg>';
            }
        }
        
        return stars;
    }
    
    renderProductDetails() {
        const detailsElement = document.getElementById('product-details');
        if (!detailsElement) return;
        
        const details = [
            { label: 'Matériaux', value: this.product.materials || 'Non spécifié' },
            { label: 'Dimensions', value: this.product.dimensions || 'Non spécifiées' },
            { label: 'Poids', value: this.product.weight || 'Non spécifié' },
            { label: 'Couleur', value: this.product.color || 'Non spécifiée' },
            { label: 'Style', value: this.product.style || 'Non spécifié' }
        ];
        
        detailsElement.innerHTML = details.map(detail => 
            `<li><strong>${detail.label}:</strong> ${detail.value}</li>`
        ).join('');
    }
    
    updateFavoriteButton() {
        const favoriteBtn = document.getElementById('add-to-favorites');
        if (!favoriteBtn) return;
        
        const isFavorite = this.favorites.isFavorite(this.product.id);
        
        if (isFavorite) {
            favoriteBtn.innerHTML = `
                <svg class="icon" aria-hidden="true">
                    <use href="#heart"></use>
                </svg>
                Retirer des favoris
            `;
            favoriteBtn.classList.add('btn--outline--active');
        } else {
            favoriteBtn.innerHTML = `
                <svg class="icon" aria-hidden="true">
                    <use href="#heart"></use>
                </svg>
                Ajouter aux favoris
            `;
            favoriteBtn.classList.remove('btn--outline--active');
        }
    }
    
    updateMainImage() {
        const mainImage = document.getElementById('main-image');
        if (!mainImage || !this.product.image) return;
        
        mainImage.src = this.product.image;
        mainImage.alt = this.product.name;
    }
    
    setupImageGallery() {
        if (!this.product.image) return;
        
        const thumbsContainer = document.getElementById('gallery-thumbs');
        if (!thumbsContainer) return;
        
        // For now, we'll use the same image for all thumbnails
        // In a real app, you'd have multiple images
        const images = [this.product.image];
        
        thumbsContainer.innerHTML = images.map((image, index) => `
            <button class="gallery-thumb ${index === 0 ? 'active' : ''}" 
                    data-index="${index}"
                    aria-label="Voir l'image ${index + 1}">
                <img src="${image}" alt="${this.product.name} - Vue ${index + 1}">
            </button>
        `).join('');
        
        // Add click events to thumbnails
        const thumbs = thumbsContainer.querySelectorAll('.gallery-thumb');
        thumbs.forEach(thumb => {
            thumb.addEventListener('click', () => {
                this.showImage(parseInt(thumb.dataset.index));
            });
        });
    }
    
    showImage(index) {
        this.currentImageIndex = index;
        
        // Update main image
        const mainImage = document.getElementById('main-image');
        if (mainImage) {
            mainImage.src = this.product.image;
        }
        
        // Update active thumbnail
        const thumbs = document.querySelectorAll('.gallery-thumb');
        thumbs.forEach((thumb, i) => {
            thumb.classList.toggle('active', i === index);
        });
    }
    
    renderArtisanInfo() {
        if (!this.artisan) return;
        
        const artisanCard = document.getElementById('artisan-card');
        if (!artisanCard) return;
        
        artisanCard.innerHTML = `
            <div class="artisan-card__image">
                <img src="${this.artisan.image || '/assets/images/placeholder-artisan.jpg'}" 
                     alt="${this.artisan.name}">
            </div>
            
            <div class="artisan-card__content">
                <h3>${this.artisan.name}</h3>
                <p class="artisan-card__bio">${this.artisan.bio || 'Aucune biographie disponible'}</p>
                
                <div class="artisan-card__details">
                    <div class="detail">
                        <span class="detail__label">Région:</span>
                        <span class="detail__value">${this.artisan.region || 'Non spécifiée'}</span>
                    </div>
                    
                    <div class="detail">
                        <span class="detail__label">Spécialité:</span>
                        <span class="detail__value">${this.artisan.specialty || 'Non spécifiée'}</span>
                    </div>
                    
                    <div class="detail">
                        <span class="detail__label">Expérience:</span>
                        <span class="detail__value">${this.artisan.experience_years || 0} ans</span>
                    </div>
                </div>
                
                <div class="artisan-card__actions">
                    <a href="artisan.html?id=${this.artisan.id}" class="btn btn--outline">Voir le profil complet</a>
                    <a href="products.html?artisan=${this.artisan.id}" class="btn btn--primary">Voir tous les produits</a>
                </div>
            </div>
        `;
    }
    
    renderTestimonials() {
        const testimonialsList = document.getElementById('testimonials-list');
        if (!testimonialsList) return;
        
        if (this.testimonials.length === 0) {
            testimonialsList.innerHTML = `
                <div class="empty-testimonials">
                    <p>Aucun avis pour ce produit. Soyez le premier à partager votre expérience !</p>
                </div>
            `;
            return;
        }
        
        testimonialsList.innerHTML = this.testimonials.map(testimonial => `
            <div class="testimonial-item">
                <div class="testimonial-header">
                    <h4>${testimonial.name}</h4>
                    <div class="testimonial-rating">
                        ${this.generateRatingStars(testimonial.rating)}
                    </div>
                </div>
                <p class="testimonial-comment">${testimonial.comment}</p>
                <span class="testimonial-date">${this.formatDate(testimonial.created_at)}</span>
            </div>
        `).join('');
    }
    
    renderRelatedProducts() {
        const relatedGrid = document.getElementById('related-products');
        if (!relatedGrid || this.relatedProducts.length === 0) return;
        
        relatedGrid.innerHTML = this.relatedProducts.map(product => `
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
                    </div>
                </div>
            </article>
        `).join('');
    }
    
    setupEventListeners() {
        // Favorite button
        const favoriteBtn = document.getElementById('add-to-favorites');
        if (favoriteBtn) {
            favoriteBtn.addEventListener('click', () => {
                this.toggleFavorite();
            });
        }
        
        // Contact artisan button
        const contactBtn = document.getElementById('contact-artisan');
        if (contactBtn) {
            contactBtn.addEventListener('click', () => {
                this.contactArtisan();
            });
        }
        
        // Add testimonial button
        const addTestimonialBtn = document.getElementById('add-testimonial');
        if (addTestimonialBtn) {
            addTestimonialBtn.addEventListener('click', () => {
                this.showTestimonialForm();
            });
        }
        
        // Testimonial form
        const testimonialForm = document.getElementById('add-testimonial-form');
        if (testimonialForm) {
            testimonialForm.addEventListener('submit', (e) => {
                e.preventDefault();
                this.handleTestimonialForm(e.target);
            });
        }
        
        // Cancel testimonial button
        const cancelBtn = document.getElementById('cancel-testimonial');
        if (cancelBtn) {
            cancelBtn.addEventListener('click', () => {
                this.hideTestimonialForm();
            });
        }
        
        // Rating input
        this.setupRatingInput();
    }
    
    setupRatingInput() {
        const ratingInput = document.getElementById('rating-input');
        if (!ratingInput) return;
        
        ratingInput.innerHTML = Array.from({ length: 5 }, (_, i) => `
            <button type="button" class="rating-star" data-rating="${i + 1}" aria-label="Note ${i + 1}">
                <svg class="icon" aria-hidden="true">
                    <use href="#star"></use>
                </svg>
            </button>
        `).join('');
        
        let selectedRating = 0;
        
        ratingInput.addEventListener('click', (e) => {
            if (e.target.closest('.rating-star')) {
                const star = e.target.closest('.rating-star');
                selectedRating = parseInt(star.dataset.rating);
                this.updateRatingInput(selectedRating);
            }
        });
    }
    
    updateRatingInput(rating) {
        const stars = document.querySelectorAll('.rating-input .rating-star');
        stars.forEach((star, index) => {
            if (index < rating) {
                star.classList.add('active');
            } else {
                star.classList.remove('active');
            }
        });
    }
    
    toggleFavorite() {
        if (!this.product) return;
        
        const isFavorite = this.favorites.isFavorite(this.product.id);
        
        if (isFavorite) {
            this.favorites.removeFavorite(this.product.id);
            showToast('Produit retiré des favoris', 'info');
        } else {
            this.favorites.addFavorite(this.product.id);
            showToast('Produit ajouté aux favoris', 'success');
        }
        
        this.updateFavoriteButton();
        this.updateFavoritesCount();
    }
    
    contactArtisan() {
        if (!this.artisan) return;
        
        // Redirect to contact page with artisan info
        const contactUrl = `contact.html?artisan=${this.artisan.id}&subject=Demande concernant ${this.product.name}`;
        window.location.href = contactUrl;
    }
    
    showTestimonialForm() {
        const form = document.getElementById('testimonial-form');
        if (form) {
            form.style.display = 'block';
        }
    }
    
    hideTestimonialForm() {
        const form = document.getElementById('testimonial-form');
        if (form) {
            form.style.display = 'none';
            form.reset();
        }
    }
    
    async handleTestimonialForm(form) {
        if (!this.product) return;
        
        const formData = new FormData(form);
        const testimonialData = {
            name: formData.get('name'),
            rating: parseInt(document.querySelector('.rating-input .rating-star.active')?.dataset.rating || 5),
            comment: formData.get('comment')
        };
        
        try {
            await this.api.addProductTestimonial(this.product.id, testimonialData);
            
            showToast('Votre avis a été ajouté avec succès !', 'success');
            
            // Reload testimonials
            this.testimonials = await this.api.getProductTestimonials(this.product.id);
            this.renderTestimonials();
            this.renderRating();
            
            // Hide form
            this.hideTestimonialForm();
            
        } catch (error) {
            console.error('Erreur lors de l\'ajout du témoignage:', error);
            showToast('Erreur lors de l\'ajout du témoignage', 'error');
        }
    }
    
    showLoading(show) {
        // Implement loading state if needed
    }
    
    showError(message) {
        const mainContent = document.getElementById('main-content');
        if (mainContent) {
            mainContent.innerHTML = `
                <div class="error-state">
                    <h2>Erreur</h2>
                    <p>${message}</p>
                    <a href="products.html" class="btn btn--primary">Retour aux produits</a>
                </div>
            `;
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
    
    formatDate(dateString) {
        const date = new Date(dateString);
        return date.toLocaleDateString('fr-FR', {
            year: 'numeric',
            month: 'long',
            day: 'numeric'
        });
    }
}

// Initialize the page when DOM is loaded
document.addEventListener('DOMContentLoaded', () => {
    new ProductPage();
});

