/**
 * Module d'internationalisation pour gérer les langues FR/EN
 */

export class I18n {
    constructor(defaultLanguage = 'fr', supportedLanguages = ['fr', 'en']) {
        this.defaultLanguage = defaultLanguage;
        this.supportedLanguages = supportedLanguages;
        this.currentLanguage = this.getStoredLanguage() || defaultLanguage;
        this.translations = {};
        this.fallbackLanguage = 'fr';
    }
    
    /**
     * Initialise le module d'internationalisation
     */
    async init() {
        try {
            // Charger les traductions
            await this.loadTranslations();
            
            // Appliquer la langue actuelle
            this.setLanguage(this.currentLanguage);
            
            // Écouter les changements de langue
            this.setupLanguageSwitcher();
            
            console.log(`I18n initialisé avec la langue: ${this.currentLanguage}`);
        } catch (error) {
            console.error('Erreur lors de l\'initialisation de l\'I18n:', error);
            // Utiliser la langue par défaut en cas d'erreur
            this.setLanguage(this.fallbackLanguage);
        }
    }
    
    /**
     * Charge les fichiers de traduction
     */
    async loadTranslations() {
        try {
            // Charger les traductions pour toutes les langues supportées
            const promises = this.supportedLanguages.map(async (lang) => {
                try {
                    const response = await fetch(`assets/i18n/${lang}.json`);
                    if (response.ok) {
                        this.translations[lang] = await response.json();
                    } else {
                        console.warn(`Impossible de charger les traductions pour ${lang}`);
                    }
                } catch (error) {
                    console.warn(`Erreur lors du chargement des traductions pour ${lang}:`, error);
                }
            });
            
            await Promise.all(promises);
            
            // Vérifier que la langue par défaut est chargée
            if (!this.translations[this.fallbackLanguage]) {
                // Utiliser des traductions de fallback intégrées
                this.translations[this.fallbackLanguage] = this.getFallbackTranslations();
            }
            
        } catch (error) {
            console.error('Erreur lors du chargement des traductions:', error);
            // Utiliser les traductions de fallback
            this.translations[this.fallbackLanguage] = this.getFallbackTranslations();
        }
    }
    
    /**
     * Retourne les traductions de fallback intégrées
     */
    getFallbackTranslations() {
        return {
            common: {
                loading: 'Chargement...',
                error: 'Erreur',
                success: 'Succès',
                cancel: 'Annuler',
                save: 'Sauvegarder',
                delete: 'Supprimer',
                edit: 'Modifier',
                view: 'Voir',
                close: 'Fermer',
                back: 'Retour',
                next: 'Suivant',
                previous: 'Précédent',
                search: 'Rechercher',
                filter: 'Filtrer',
                sort: 'Trier',
                price: 'Prix',
                category: 'Catégorie',
                artisan: 'Artisan',
                rating: 'Note',
                favorites: 'Favoris',
                contact: 'Contact',
                about: 'À propos'
            },
            navigation: {
                home: 'Accueil',
                products: 'Produits',
                artisans: 'Artisans',
                categories: 'Catégories',
                favorites: 'Mes Favoris',
                contact: 'Contact'
            },
            home: {
                hero: {
                    title: 'Découvrez l\'Excellence de l\'Artisanat Sénégalais',
                    subtitle: 'Une plateforme dédiée à la valorisation des savoir-faire traditionnels',
                    description: 'Découvrez des créations uniques, authentiques et chargées d\'histoire.',
                    cta_artisans: 'Découvrir les artisans',
                    cta_products: 'Parcourir les produits'
                },
                categories: {
                    title: 'Nos Catégories',
                    description: 'Explorez la diversité de l\'artisanat sénégalais'
                },
                featured: {
                    title: 'Produits à la Une',
                    description: 'Découvrez nos créations les plus populaires',
                    view_all: 'Voir tous les produits'
                },
                mission: {
                    title: 'Notre Mission',
                    description: 'Valoriser et promouvoir l\'artisanat sénégalais en créant un pont entre les artisans talentueux et les amateurs d\'art authentique.',
                    stats: {
                        artisans: 'Artisans',
                        products: 'Produits',
                        regions: 'Régions'
                    }
                }
            },
            products: {
                title: 'Nos Produits',
                description: 'Découvrez notre collection d\'artisanat sénégalais',
                filters: {
                    search: 'Rechercher...',
                    category: 'Catégorie',
                    price_min: 'Prix minimum',
                    price_max: 'Prix maximum',
                    artisan: 'Artisan',
                    available: 'Disponible uniquement',
                    apply: 'Appliquer les filtres',
                    clear: 'Effacer'
                },
                sort: {
                    price_asc: 'Prix croissant',
                    price_desc: 'Prix décroissant',
                    newest: 'Plus récents',
                    oldest: 'Plus anciens',
                    name_asc: 'Nom A-Z',
                    name_desc: 'Nom Z-A'
                },
                card: {
                    view_product: 'Voir le produit',
                    add_favorites: 'Ajouter aux favoris',
                    remove_favorites: 'Retirer des favoris',
                    unavailable: 'Indisponible',
                    made_by: 'Créé par',
                    rating: 'Note'
                },
                empty: {
                    title: 'Aucun produit trouvé',
                    description: 'Essayez de modifier vos critères de recherche'
                }
            },
            artisans: {
                title: 'Nos Artisans',
                description: 'Découvrez les talents derrière nos créations',
                card: {
                    view_profile: 'Voir le profil',
                    view_products: 'Voir les produits',
                    specialties: 'Spécialités',
                    region: 'Région'
                },
                profile: {
                    contact: 'Contact',
                    bio: 'Biographie',
                    specialties: 'Spécialités',
                    products: 'Produits',
                    social_media: 'Réseaux sociaux'
                }
            },
            contact: {
                title: 'Contactez-nous',
                description: 'Nous sommes là pour vous aider',
                form: {
                    name: 'Nom complet',
                    email: 'Email',
                    phone: 'Téléphone',
                    subject: 'Sujet',
                    message: 'Message',
                    product: 'Produit concerné (optionnel)',
                    submit: 'Envoyer le message',
                    success: 'Message envoyé avec succès !',
                    error: 'Erreur lors de l\'envoi du message'
                },
                info: {
                    address: 'Adresse',
                    phone: 'Téléphone',
                    email: 'Email',
                    hours: 'Heures d\'ouverture'
                }
            },
            favorites: {
                title: 'Mes Favoris',
                description: 'Vos produits préférés',
                empty: {
                    title: 'Aucun favori',
                    description: 'Ajoutez des produits à vos favoris pour les retrouver ici',
                    cta: 'Découvrir nos produits'
                },
                actions: {
                    clear_all: 'Effacer tous les favoris',
                    export: 'Exporter',
                    import: 'Importer'
                }
            }
        };
    }
    
    /**
     * Change la langue actuelle
     */
    setLanguage(language) {
        if (!this.supportedLanguages.includes(language)) {
            console.warn(`Langue non supportée: ${language}`);
            language = this.fallbackLanguage;
        }
        
        this.currentLanguage = language;
        this.storeLanguage(language);
        
        // Appliquer les traductions
        this.applyTranslations();
        
        // Mettre à jour l'interface
        this.updateLanguageSwitcher();
        
        // Émettre un événement
        this.emitEvent('language:changed', { language });
        
        // Mettre à jour les attributs HTML
        document.documentElement.lang = language;
        document.documentElement.setAttribute('data-language', language);
    }
    
    /**
     * Applique les traductions à l'interface
     */
    applyTranslations() {
        const elements = document.querySelectorAll('[data-i18n]');
        
        elements.forEach(element => {
            const key = element.dataset.i18n;
            const translation = this.t(key);
            
            if (translation) {
                if (element.tagName === 'INPUT' || element.tagName === 'TEXTAREA') {
                    element.placeholder = translation;
                } else {
                    element.textContent = translation;
                }
            }
        });
        
        // Traduire les attributs
        const elementsWithAttrs = document.querySelectorAll('[data-i18n-attr]');
        elementsWithAttrs.forEach(element => {
            const attrData = element.dataset.i18nAttr;
            try {
                const { attr, key } = JSON.parse(attrData);
                const translation = this.t(key);
                
                if (translation) {
                    element.setAttribute(attr, translation);
                }
            } catch (error) {
                console.warn('Format invalide pour data-i18n-attr:', attrData);
            }
        });
    }
    
    /**
     * Traduit une clé
     */
    t(key, params = {}) {
        const keys = key.split('.');
        let translation = this.translations[this.currentLanguage];
        
        // Naviguer dans l'objet de traductions
        for (const k of keys) {
            if (translation && translation[k] !== undefined) {
                translation = translation[k];
            } else {
                // Essayer la langue de fallback
                let fallbackTranslation = this.translations[this.fallbackLanguage];
                for (const fk of keys) {
                    if (fallbackTranslation && fallbackTranslation[fk] !== undefined) {
                        fallbackTranslation = fallbackTranslation[fk];
                    } else {
                        fallbackTranslation = key; // Retourner la clé si pas de traduction
                        break;
                    }
                }
                translation = fallbackTranslation;
                break;
            }
        }
        
        // Si la traduction est une chaîne, remplacer les paramètres
        if (typeof translation === 'string') {
            Object.entries(params).forEach(([param, value]) => {
                translation = translation.replace(`{{${param}}}`, value);
            });
        }
        
        return translation || key;
    }
    
    /**
     * Met à jour le sélecteur de langue
     */
    updateLanguageSwitcher() {
        const switchers = document.querySelectorAll('.language-switcher, [data-language-switcher]');
        
        switchers.forEach(switcher => {
            const currentLangElement = switcher.querySelector('.current-language');
            if (currentLangElement) {
                currentLangElement.textContent = this.getLanguageName(this.currentLanguage);
            }
            
            // Mettre à jour les liens
            const links = switcher.querySelectorAll('a[data-lang]');
            links.forEach(link => {
                const lang = link.dataset.lang;
                link.classList.toggle('active', lang === this.currentLanguage);
                link.setAttribute('aria-current', lang === this.currentLanguage ? 'true' : 'false');
            });
        });
    }
    
    /**
     * Configure le sélecteur de langue
     */
    setupLanguageSwitcher() {
        const switchers = document.querySelectorAll('.language-switcher, [data-language-switcher]');
        
        switchers.forEach(switcher => {
            const links = switcher.querySelectorAll('a[data-lang]');
            
            links.forEach(link => {
                link.addEventListener('click', (e) => {
                    e.preventDefault();
                    const lang = link.dataset.lang;
                    this.setLanguage(lang);
                });
            });
        });
    }
    
    /**
     * Retourne le nom de la langue
     */
    getLanguageName(language) {
        const names = {
            'fr': 'Français',
            'en': 'English'
        };
        return names[language] || language;
    }
    
    /**
     * Retourne la langue stockée
     */
    getStoredLanguage() {
        try {
            return localStorage.getItem('artisanat_language');
        } catch (error) {
            console.warn('Impossible d\'accéder au localStorage pour la langue:', error);
            return null;
        }
    }
    
    /**
     * Stocke la langue
     */
    storeLanguage(language) {
        try {
            localStorage.setItem('artisanat_language', language);
        } catch (error) {
            console.warn('Impossible de sauvegarder la langue:', error);
        }
    }
    
    /**
     * Retourne la langue actuelle
     */
    getCurrentLanguage() {
        return this.currentLanguage;
    }
    
    /**
     * Vérifie si la langue actuelle est la langue par défaut
     */
    isDefaultLanguage() {
        return this.currentLanguage === this.defaultLanguage;
    }
    
    /**
     * Retourne la direction de la langue (LTR/RTL)
     */
    getLanguageDirection() {
        const rtlLanguages = ['ar', 'he', 'fa'];
        return rtlLanguages.includes(this.currentLanguage) ? 'rtl' : 'ltr';
    }
    
    /**
     * Formate une date selon la langue
     */
    formatDate(date, options = {}) {
        const defaultOptions = {
            year: 'numeric',
            month: 'long',
            day: 'numeric'
        };
        
        const locale = this.currentLanguage === 'fr' ? 'fr-FR' : 'en-US';
        return new Intl.DateTimeFormat(locale, { ...defaultOptions, ...options }).format(date);
    }
    
    /**
     * Formate un nombre selon la langue
     */
    formatNumber(number, options = {}) {
        const defaultOptions = {
            minimumFractionDigits: 0,
            maximumFractionDigits: 2
        };
        
        const locale = this.currentLanguage === 'fr' ? 'fr-FR' : 'en-US';
        return new Intl.NumberFormat(locale, { ...defaultOptions, ...options }).format(number);
    }
    
    /**
     * Formate une monnaie selon la langue
     */
    formatCurrency(amount, currency = 'XOF', options = {}) {
        const defaultOptions = {
            style: 'currency',
            currency: currency
        };
        
        const locale = this.currentLanguage === 'fr' ? 'fr-FR' : 'en-US';
        return new Intl.NumberFormat(locale, { ...defaultOptions, ...options }).format(amount);
    }
    
    /**
     * Émet un événement personnalisé
     */
    emitEvent(eventName, detail = {}) {
        const event = new CustomEvent(eventName, {
            detail,
            bubbles: true
        });
        document.dispatchEvent(event);
    }
}




