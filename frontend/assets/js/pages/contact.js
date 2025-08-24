import { API } from '../api.js';
import { Favorites } from '../ui/favorites.js';
import { showToast } from '../ui/toast.js';

class ContactPage {
    constructor() {
        this.api = new API();
        this.favorites = new Favorites();
        this.init();
    }
    
    init() {
        this.setupEventListeners();
        this.updateFavoritesCount();
    }
    
    setupEventListeners() {
        // Contact form
        const contactForm = document.getElementById('contact-form');
        if (contactForm) {
            contactForm.addEventListener('submit', (e) => {
                e.preventDefault();
                this.handleContactForm(e.target);
            });
        }
        
        // Form validation
        this.setupFormValidation();
    }
    
    setupFormValidation() {
        const form = document.getElementById('contact-form');
        if (!form) return;
        
        const inputs = form.querySelectorAll('input, textarea, select');
        inputs.forEach(input => {
            input.addEventListener('blur', () => {
                this.validateField(input);
            });
            
            input.addEventListener('input', () => {
                this.clearFieldError(input);
            });
        });
    }
    
    validateField(field) {
        const value = field.value.trim();
        let isValid = true;
        let errorMessage = '';
        
        // Required validation
        if (field.hasAttribute('required') && !value) {
            isValid = false;
            errorMessage = 'Ce champ est obligatoire';
        }
        
        // Email validation
        if (field.type === 'email' && value) {
            const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
            if (!emailRegex.test(value)) {
                isValid = false;
                errorMessage = 'Veuillez entrer une adresse email valide';
            }
        }
        
        // Phone validation
        if (field.type === 'tel' && value) {
            const phoneRegex = /^[\+]?[0-9\s\-\(\)]{8,}$/;
            if (!phoneRegex.test(value)) {
                isValid = false;
                errorMessage = 'Veuillez entrer un numéro de téléphone valide';
            }
        }
        
        // Message length validation
        if (field.tagName === 'TEXTAREA' && value) {
            if (value.length < 10) {
                isValid = false;
                errorMessage = 'Le message doit contenir au moins 10 caractères';
            }
        }
        
        if (!isValid) {
            this.showFieldError(field, errorMessage);
        } else {
            this.clearFieldError(field);
        }
        
        return isValid;
    }
    
    showFieldError(field, message) {
        this.clearFieldError(field);
        
        const errorDiv = document.createElement('div');
        errorDiv.className = 'form__error';
        errorDiv.textContent = message;
        errorDiv.id = `${field.id}-error`;
        
        field.parentNode.appendChild(errorDiv);
        field.classList.add('form__input--error');
    }
    
    clearFieldError(field) {
        const errorDiv = field.parentNode.querySelector(`#${field.id}-error`);
        if (errorDiv) {
            errorDiv.remove();
        }
        field.classList.remove('form__input--error');
    }
    
    async handleContactForm(form) {
        // Validate all fields
        const fields = form.querySelectorAll('input, textarea, select');
        let isFormValid = true;
        
        fields.forEach(field => {
            if (!this.validateField(field)) {
                isFormValid = false;
            }
        });
        
        if (!isFormValid) {
            showToast('Veuillez corriger les erreurs dans le formulaire', 'error');
            return;
        }
        
        // Collect form data
        const formData = new FormData(form);
        const contactData = {
            name: formData.get('name'),
            email: formData.get('email'),
            phone: formData.get('phone') || '',
            subject: formData.get('subject'),
            message: formData.get('message')
        };
        
        try {
            // Show loading state
            this.setFormLoading(true);
            
            // Send contact request
            await this.api.createInquiry(contactData);
            
            // Show success message
            showToast('Votre message a été envoyé avec succès !', 'success');
            
            // Reset form
            form.reset();
            
            // Clear any remaining errors
            fields.forEach(field => {
                this.clearFieldError(field);
            });
            
        } catch (error) {
            console.error('Erreur lors de l\'envoi du message:', error);
            showToast('Erreur lors de l\'envoi du message. Veuillez réessayer.', 'error');
        } finally {
            this.setFormLoading(false);
        }
    }
    
    setFormLoading(loading) {
        const submitBtn = document.querySelector('#contact-form .btn--primary');
        if (submitBtn) {
            if (loading) {
                submitBtn.disabled = true;
                submitBtn.innerHTML = `
                    <svg class="icon icon--spinner" aria-hidden="true">
                        <use href="#arrow-path"></use>
                    </svg>
                    Envoi en cours...
                `;
            } else {
                submitBtn.disabled = false;
                submitBtn.innerHTML = 'Envoyer le message';
            }
        }
    }
    
    updateFavoritesCount() {
        const countElement = document.querySelector('.favorites-count');
        if (countElement) {
            const count = this.favorites.getFavorites().length;
            countElement.textContent = count;
        }
    }
}

// Initialize the page when DOM is loaded
document.addEventListener('DOMContentLoaded', () => {
    new ContactPage();
});

