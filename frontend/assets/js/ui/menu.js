/**
 * Module de gestion du menu mobile
 */

export class Menu {
    constructor() {
        this.burger = document.getElementById('nav-burger');
        this.menu = document.getElementById('nav-menu');
        this.isOpen = false;
        
        this.init();
    }
    
    init() {
        if (!this.burger || !this.menu) {
            console.warn('Éléments du menu non trouvés');
            return;
        }
        
        this.bindEvents();
        this.setupAccessibility();
    }
    
    bindEvents() {
        // Toggle du menu
        this.burger.addEventListener('click', () => {
            this.toggle();
        });
        
        // Fermer le menu en cliquant sur un lien
        const menuLinks = this.menu.querySelectorAll('a');
        menuLinks.forEach(link => {
            link.addEventListener('click', () => {
                this.close();
            });
        });
        
        // Fermer le menu en cliquant à l'extérieur
        document.addEventListener('click', (e) => {
            if (!this.burger.contains(e.target) && !this.menu.contains(e.target)) {
                this.close();
            }
        });
        
        // Fermer le menu avec la touche Escape
        document.addEventListener('keydown', (e) => {
            if (e.key === 'Escape' && this.isOpen) {
                this.close();
            }
        });
    }
    
    setupAccessibility() {
        // Gérer le focus pour l'accessibilité
        const focusableElements = this.menu.querySelectorAll(
            'a, button, input, textarea, select, [tabindex]:not([tabindex="-1"])'
        );
        
        const firstElement = focusableElements[0];
        const lastElement = focusableElements[focusableElements.length - 1];
        
        // Gérer la navigation au clavier
        this.menu.addEventListener('keydown', (e) => {
            if (e.key === 'Tab') {
                if (e.shiftKey) {
                    // Shift + Tab
                    if (document.activeElement === firstElement) {
                        e.preventDefault();
                        lastElement.focus();
                    }
                } else {
                    // Tab
                    if (document.activeElement === lastElement) {
                        e.preventDefault();
                        firstElement.focus();
                    }
                }
            }
        });
    }
    
    toggle() {
        if (this.isOpen) {
            this.close();
        } else {
            this.open();
        }
    }
    
    open() {
        this.isOpen = true;
        this.burger.setAttribute('aria-expanded', 'true');
        this.menu.classList.add('nav__menu--open');
        this.burger.classList.add('nav__burger--open');
        
        // Animer les lignes du burger
        this.animateBurgerLines();
        
        // Empêcher le scroll du body
        document.body.style.overflow = 'hidden';
        
        // Focus sur le premier élément du menu
        const firstFocusable = this.menu.querySelector('a, button');
        if (firstFocusable) {
            firstFocusable.focus();
        }
        
        // Émettre un événement personnalisé
        this.emitEvent('menu:opened');
    }
    
    close() {
        this.isOpen = false;
        this.burger.setAttribute('aria-expanded', 'false');
        this.menu.classList.remove('nav__menu--open');
        this.burger.classList.remove('nav__burger--open');
        
        // Réinitialiser les lignes du burger
        this.resetBurgerLines();
        
        // Restaurer le scroll du body
        document.body.style.overflow = '';
        
        // Remettre le focus sur le burger
        this.burger.focus();
        
        // Émettre un événement personnalisé
        this.emitEvent('menu:closed');
    }
    
    animateBurgerLines() {
        const lines = this.burger.querySelectorAll('.nav__burger-line');
        
        lines.forEach((line, index) => {
            line.style.transition = 'transform 0.3s ease-in-out';
            
            if (index === 0) {
                // Première ligne -> rotation de 45°
                line.style.transform = 'rotate(45deg) translate(5px, 5px)';
            } else if (index === 1) {
                // Deuxième ligne -> invisible
                line.style.opacity = '0';
            } else if (index === 2) {
                // Troisième ligne -> rotation de -45°
                line.style.transform = 'rotate(-45deg) translate(7px, -6px)';
            }
        });
    }
    
    resetBurgerLines() {
        const lines = this.burger.querySelectorAll('.nav__burger-line');
        
        lines.forEach((line, index) => {
            line.style.transition = 'all 0.3s ease-in-out';
            line.style.transform = '';
            line.style.opacity = '';
        });
    }
    
    emitEvent(eventName, detail = {}) {
        const event = new CustomEvent(eventName, {
            detail,
            bubbles: true
        });
        document.dispatchEvent(event);
    }
    
    // Méthodes publiques
    isMenuOpen() {
        return this.isOpen;
    }
    
    // Méthode pour fermer le menu depuis l'extérieur
    forceClose() {
        if (this.isOpen) {
            this.close();
        }
    }
}




