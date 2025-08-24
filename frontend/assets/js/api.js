/**
 * Module API pour gérer les communications avec le backend Django
 */

export class API {
    constructor(baseURL) {
        this.baseURL = baseURL;
        this.defaultHeaders = {
            'Content-Type': 'application/json',
        };
    }
    
    /**
     * Effectue une requête HTTP
     */
    async request(endpoint, options = {}) {
        const url = `${this.baseURL}${endpoint}`;
        const config = {
            method: 'GET',
            headers: { ...this.defaultHeaders, ...options.headers },
            ...options
        };
        
        try {
            const response = await fetch(url, config);
            
            if (!response.ok) {
                throw new Error(`HTTP error! status: ${response.status}`);
            }
            
            // Vérifier si la réponse contient du JSON
            const contentType = response.headers.get('content-type');
            if (contentType && contentType.includes('application/json')) {
                return await response.json();
            }
            
            return await response.text();
        } catch (error) {
            console.error('API request failed:', error);
            throw error;
        }
    }
    
    /**
     * Récupère les catégories
     */
    async getCategories() {
        try {
            const response = await this.request('/categories/');
            return response.results || response;
        } catch (error) {
            console.error('Erreur lors de la récupération des catégories:', error);
            return [];
        }
    }
    
    /**
     * Récupère une catégorie par ID
     */
    async getCategory(id) {
        try {
            return await this.request(`/categories/${id}/`);
        } catch (error) {
            console.error(`Erreur lors de la récupération de la catégorie ${id}:`, error);
            return null;
        }
    }
    
    /**
     * Récupère les artisans
     */
    async getArtisans(params = {}) {
        try {
            const queryString = this.buildQueryString(params);
            const response = await this.request(`/artisans/${queryString}`);
            return response.results || response;
        } catch (error) {
            console.error('Erreur lors de la récupération des artisans:', error);
            return [];
        }
    }
    
    /**
     * Récupère un artisan par ID
     */
    async getArtisan(id) {
        try {
            return await this.request(`/artisans/${id}/`);
        } catch (error) {
            console.error(`Erreur lors de la récupération de l'artisan ${id}:`, error);
            return null;
        }
    }
    
    /**
     * Récupère les produits d'un artisan
     */
    async getArtisanProducts(artisanId) {
        try {
            const response = await this.request(`/artisans/${artisanId}/products/`);
            return response.results || response;
        } catch (error) {
            console.error(`Erreur lors de la récupération des produits de l'artisan ${artisanId}:`, error);
            return [];
        }
    }
    
    /**
     * Récupère les produits
     */
    async getProducts(params = {}) {
        try {
            const queryString = this.buildQueryString(params);
            const response = await this.request(`/products/${queryString}`);
            return response.results || response;
        } catch (error) {
            console.error('Erreur lors de la récupération des produits:', error);
            return [];
        }
    }
    
    /**
     * Récupère un produit par ID
     */
    async getProduct(id) {
        try {
            return await this.request(`/products/${id}/`);
        } catch (error) {
            console.error(`Erreur lors de la récupération du produit ${id}:`, error);
            return null;
        }
    }
    
    /**
     * Récupère les témoignages d'un produit
     */
    async getProductTestimonials(productId) {
        try {
            const response = await this.request(`/products/${productId}/testimonials/`);
            return response.results || response;
        } catch (error) {
            console.error(`Erreur lors de la récupération des témoignages du produit ${productId}:`, error);
            return [];
        }
    }
    
    /**
     * Ajoute un témoignage à un produit
     */
    async addTestimonial(productId, testimonialData) {
        try {
            return await this.request(`/products/${productId}/add_testimonial/`, {
                method: 'POST',
                body: JSON.stringify(testimonialData)
            });
        } catch (error) {
            console.error(`Erreur lors de l'ajout du témoignage au produit ${productId}:`, error);
            throw error;
        }
    }
    
    /**
     * Envoie une demande de contact
     */
    async sendInquiry(inquiryData) {
        try {
            return await this.request('/inquiries/', {
                method: 'POST',
                body: JSON.stringify(inquiryData)
            });
        } catch (error) {
            console.error('Erreur lors de l\'envoi de la demande:', error);
            throw error;
        }
    }
    
    /**
     * Recherche de produits avec filtres
     */
    async searchProducts(query, filters = {}) {
        try {
            const params = { q: query, ...filters };
            const queryString = this.buildQueryString(params);
            const response = await this.request(`/products/${queryString}`);
            return response.results || response;
        } catch (error) {
            console.error('Erreur lors de la recherche de produits:', error);
            return [];
        }
    }
    
    /**
     * Récupère les produits par catégorie
     */
    async getProductsByCategory(categoryId, params = {}) {
        try {
            const paramsWithCategory = { category: categoryId, ...params };
            const queryString = this.buildQueryString(paramsWithCategory);
            const response = await this.request(`/products/${queryString}`);
            return response.results || response;
        } catch (error) {
            console.error(`Erreur lors de la récupération des produits de la catégorie ${categoryId}:`, error);
            return [];
        }
    }
    
    /**
     * Récupère les produits par artisan
     */
    async getProductsByArtisan(artisanId, params = {}) {
        try {
            const paramsWithArtisan = { artisan: artisanId, ...params };
            const queryString = this.buildQueryString(paramsWithArtisan);
            const response = await this.request(`/products/${queryString}`);
            return response.results || response;
        } catch (error) {
            console.error(`Erreur lors de la récupération des produits de l'artisan ${artisanId}:`, error);
            return [];
        }
    }
    
    /**
     * Récupère les produits avec pagination
     */
    async getProductsPaginated(page = 1, pageSize = 12, filters = {}) {
        try {
            const params = { page, page_size: pageSize, ...filters };
            const queryString = this.buildQueryString(params);
            const response = await this.request(`/products/${queryString}`);
            return {
                products: response.results || [],
                pagination: {
                    count: response.count || 0,
                    next: response.next,
                    previous: response.previous,
                    currentPage: page,
                    totalPages: Math.ceil((response.count || 0) / pageSize)
                }
            };
        } catch (error) {
            console.error('Erreur lors de la récupération des produits paginés:', error);
            return { products: [], pagination: {} };
        }
    }
    
    /**
     * Construit une chaîne de requête à partir des paramètres
     */
    buildQueryString(params) {
        const searchParams = new URLSearchParams();
        
        Object.entries(params).forEach(([key, value]) => {
            if (value !== null && value !== undefined && value !== '') {
                if (Array.isArray(value)) {
                    value.forEach(v => searchParams.append(key, v));
                } else {
                    searchParams.append(key, value);
                }
            }
        });
        
        const queryString = searchParams.toString();
        return queryString ? `?${queryString}` : '';
    }
    
    /**
     * Gère les erreurs de l'API
     */
    handleError(error, context = '') {
        let message = 'Une erreur est survenue';
        
        if (error.name === 'TypeError' && error.message.includes('fetch')) {
            message = 'Impossible de se connecter au serveur. Vérifiez votre connexion internet.';
        } else if (error.message.includes('HTTP error! status: 404')) {
            message = 'La ressource demandée n\'a pas été trouvée.';
        } else if (error.message.includes('HTTP error! status: 500')) {
            message = 'Erreur interne du serveur. Veuillez réessayer plus tard.';
        } else if (error.message.includes('HTTP error! status: 400')) {
            message = 'Données invalides. Vérifiez vos informations.';
        }
        
        console.error(`Erreur API ${context}:`, error);
        
        // Ici on pourrait déclencher une notification d'erreur
        this.showErrorNotification(message);
        
        return message;
    }
    
    /**
     * Affiche une notification d'erreur
     */
    showErrorNotification(message) {
        // Créer une notification d'erreur
        const notification = document.createElement('div');
        notification.className = 'toast toast--error toast--show';
        notification.innerHTML = `
            <div class="toast__header">
                <span class="toast__title">Erreur</span>
                <button class="toast__close">&times;</button>
            </div>
            <div class="toast__message">${message}</div>
        `;
        
        // Ajouter au DOM
        document.body.appendChild(notification);
        
        // Supprimer après 5 secondes
        setTimeout(() => {
            notification.remove();
        }, 5000);
        
        // Gérer la fermeture manuelle
        const closeButton = notification.querySelector('.toast__close');
        closeButton.addEventListener('click', () => {
            notification.remove();
        });
    }
    
    /**
     * Vérifie si l'API est accessible
     */
    async checkHealth() {
        try {
            await this.request('/categories/');
            return true;
        } catch (error) {
            console.error('API non accessible:', error);
            return false;
        }
    }
}




