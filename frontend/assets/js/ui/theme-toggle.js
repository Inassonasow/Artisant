/**
 * Module de gestion du toggle de thème clair/sombre
 */

export class ThemeToggle {
    constructor() {
        this.button = document.getElementById('theme-toggle');
        this.currentTheme = this.getStoredTheme() || this.getPreferredTheme();
        
        this.init();
    }
    
    init() {
        if (!this.button) {
            console.warn('Bouton de thème non trouvé');
            return;
        }
        
        // Appliquer le thème initial
        this.applyTheme(this.currentTheme);
        
        // Bind des événements
        this.bindEvents();
        
        // Écouter les changements de préférence système
        this.setupSystemThemeListener();
    }
    
    bindEvents() {
        this.button.addEventListener('click', () => {
            this.toggleTheme();
        });
        
        // Gestion des raccourcis clavier
        document.addEventListener('keydown', (e) => {
            // Ctrl/Cmd + Shift + T pour basculer le thème
            if ((e.ctrlKey || e.metaKey) && e.shiftKey && e.key === 'T') {
                e.preventDefault();
                this.toggleTheme();
            }
        });
    }
    
    setupSystemThemeListener() {
        // Vérifier si le navigateur supporte les media queries
        if (window.matchMedia) {
            const mediaQuery = window.matchMedia('(prefers-color-scheme: dark)');
            
            // Écouter les changements de préférence système
            mediaQuery.addEventListener('change', (e) => {
                // Seulement si l'utilisateur n'a pas choisi de thème manuellement
                if (!this.getStoredTheme()) {
                    const newTheme = e.matches ? 'dark' : 'light';
                    this.applyTheme(newTheme);
                    this.currentTheme = newTheme;
                }
            });
        }
    }
    
    toggleTheme() {
        const newTheme = this.currentTheme === 'light' ? 'dark' : 'light';
        this.setTheme(newTheme);
    }
    
    setTheme(theme) {
        this.currentTheme = theme;
        this.applyTheme(theme);
        this.storeTheme(theme);
        
        // Émettre un événement personnalisé
        this.emitEvent('theme:changed', { theme });
        
        // Mettre à jour l'accessibilité
        this.updateAccessibility(theme);
    }
    
    applyTheme(theme) {
        // Supprimer les classes existantes
        document.documentElement.classList.remove('theme-light', 'theme-dark');
        
        // Ajouter la nouvelle classe
        document.documentElement.classList.add(`theme-${theme}`);
        
        // Définir l'attribut data-theme
        document.documentElement.setAttribute('data-theme', theme);
        
        // Mettre à jour l'icône du bouton
        this.updateButtonIcon(theme);
        
        // Mettre à jour les meta tags pour le thème
        this.updateMetaTags(theme);
    }
    
    updateButtonIcon(theme) {
        const sunIcon = this.button.querySelector('.nav__icon--sun');
        const moonIcon = this.button.querySelector('.nav__icon--moon');
        
        if (sunIcon && moonIcon) {
            if (theme === 'dark') {
                sunIcon.style.display = 'block';
                moonIcon.style.display = 'none';
            } else {
                sunIcon.style.display = 'none';
                moonIcon.style.display = 'block';
            }
        }
    }
    
    updateMetaTags(theme) {
        // Mettre à jour la couleur du thème pour les navigateurs mobiles
        const themeColor = theme === 'dark' ? '#111827' : '#ffffff';
        
        let metaThemeColor = document.querySelector('meta[name="theme-color"]');
        if (!metaThemeColor) {
            metaThemeColor = document.createElement('meta');
            metaThemeColor.name = 'theme-color';
            document.head.appendChild(metaThemeColor);
        }
        metaThemeColor.content = themeColor;
        
        // Mettre à jour la couleur de la barre d'adresse sur mobile
        let metaColorScheme = document.querySelector('meta[name="color-scheme"]');
        if (!metaColorScheme) {
            metaColorScheme = document.createElement('meta');
            metaColorScheme.name = 'color-scheme';
            document.head.appendChild(metaColorScheme);
        }
        metaColorScheme.content = theme === 'dark' ? 'dark light' : 'light dark';
    }
    
    updateAccessibility(theme) {
        // Mettre à jour l'aria-label du bouton
        const label = theme === 'dark' 
            ? 'Passer au thème clair' 
            : 'Passer au thème sombre';
        this.button.setAttribute('aria-label', label);
        
        // Annoncer le changement pour les lecteurs d'écran
        this.announceThemeChange(theme);
    }
    
    announceThemeChange(theme) {
        // Créer un élément temporaire pour annoncer le changement
        const announcement = document.createElement('div');
        announcement.setAttribute('aria-live', 'polite');
        announcement.setAttribute('aria-atomic', 'true');
        announcement.className = 'sr-only';
        announcement.textContent = `Thème changé vers le mode ${theme === 'dark' ? 'sombre' : 'clair'}`;
        
        document.body.appendChild(announcement);
        
        // Supprimer après l'annonce
        setTimeout(() => {
            announcement.remove();
        }, 1000);
    }
    
    getPreferredTheme() {
        // Vérifier la préférence système
        if (window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches) {
            return 'dark';
        }
        
        // Vérifier l'heure de la journée
        const hour = new Date().getHours();
        if (hour >= 18 || hour < 6) {
            return 'dark';
        }
        
        return 'light';
    }
    
    getStoredTheme() {
        try {
            return localStorage.getItem('theme');
        } catch (error) {
            console.warn('Impossible d\'accéder au localStorage:', error);
            return null;
        }
    }
    
    storeTheme(theme) {
        try {
            localStorage.setItem('theme', theme);
        } catch (error) {
            console.warn('Impossible de sauvegarder le thème:', error);
        }
    }
    
    emitEvent(eventName, detail = {}) {
        const event = new CustomEvent(eventName, {
            detail,
            bubbles: true
        });
        document.dispatchEvent(event);
    }
    
    // Méthodes publiques
    getCurrentTheme() {
        return this.currentTheme;
    }
    
    isDarkTheme() {
        return this.currentTheme === 'dark';
    }
    
    isLightTheme() {
        return this.currentTheme === 'light';
    }
    
    // Méthode pour forcer un thème depuis l'extérieur
    forceTheme(theme) {
        if (theme === 'light' || theme === 'dark') {
            this.setTheme(theme);
        }
    }
    
    // Méthode pour réinitialiser au thème système
    resetToSystemTheme() {
        const systemTheme = this.getPreferredTheme();
        this.setTheme(systemTheme);
        // Supprimer le thème stocké
        try {
            localStorage.removeItem('theme');
        } catch (error) {
            console.warn('Impossible de supprimer le thème du localStorage:', error);
        }
    }
}




