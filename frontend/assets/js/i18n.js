class I18n {
    constructor() {
        this.currentLocale = 'fr';
        this.fallbackLocale = 'fr';
        this.translations = {};
        this.loadedLocales = new Set();
        this.init();
    }
    
    async init() {
        // Detect user's preferred language
        this.detectUserLanguage();
        
        // Load default locale
        await this.loadLocale(this.currentLocale);
        
        // Apply translations to the page
        this.applyTranslations();
        
        // Setup language switcher if it exists
        this.setupLanguageSwitcher();
    }
    
    detectUserLanguage() {
        // Check localStorage first
        const savedLocale = localStorage.getItem('preferred-locale');
        if (savedLocale && this.isValidLocale(savedLocale)) {
            this.currentLocale = savedLocale;
            return;
        }
        
        // Check browser language
        const browserLang = navigator.language || navigator.userLanguage;
        if (browserLang) {
            const shortLang = browserLang.split('-')[0];
            if (this.isValidLocale(shortLang)) {
                this.currentLocale = shortLang;
                return;
            }
        }
        
        // Default to French
        this.currentLocale = this.fallbackLocale;
    }
    
    isValidLocale(locale) {
        return ['fr', 'en'].includes(locale);
    }
    
    async loadLocale(locale) {
        if (this.loadedLocales.has(locale)) {
            return;
        }
        
        try {
            const response = await fetch(`/assets/i18n/${locale}.json`);
            if (!response.ok) {
                throw new Error(`Failed to load locale: ${response.statusText}`);
            }
            
            this.translations[locale] = await response.json();
            this.loadedLocales.add(locale);
            
            console.log(`Locale ${locale} loaded successfully`);
            
        } catch (error) {
            console.error(`Error loading locale ${locale}:`, error);
            
            // Fallback to default locale if not already loaded
            if (locale !== this.fallbackLocale && !this.loadedLocales.has(this.fallbackLocale)) {
                await this.loadLocale(this.fallbackLocale);
            }
        }
    }
    
    async changeLocale(locale) {
        if (!this.isValidLocale(locale) || locale === this.currentLocale) {
            return;
        }
        
        // Load new locale if not already loaded
        if (!this.loadedLocales.has(locale)) {
            await this.loadLocale(locale);
        }
        
        // Update current locale
        this.currentLocale = locale;
        
        // Save to localStorage
        localStorage.setItem('preferred-locale', locale);
        
        // Update document language
        document.documentElement.lang = locale;
        
        // Apply new translations
        this.applyTranslations();
        
        // Dispatch custom event
        window.dispatchEvent(new CustomEvent('localeChanged', { detail: { locale } }));
        
        console.log(`Locale changed to ${locale}`);
    }
    
    get(key, params = {}) {
        const keys = key.split('.');
        let value = this.translations[this.currentLocale];
        
        // Navigate through nested keys
        for (const k of keys) {
            if (value && typeof value === 'object' && k in value) {
                value = value[k];
            } else {
                // Fallback to fallback locale
                value = this.getFallbackValue(keys);
                break;
            }
        }
        
        // If still no value, return the key
        if (typeof value !== 'string') {
            console.warn(`Translation key not found: ${key}`);
            return key;
        }
        
        // Replace parameters
        return this.replaceParams(value, params);
    }
    
    getFallbackValue(keys) {
        let value = this.translations[this.fallbackLocale];
        
        for (const k of keys) {
            if (value && typeof value === 'object' && k in value) {
                value = value[k];
            } else {
                return null;
            }
        }
        
        return value;
    }
    
    replaceParams(text, params) {
        return text.replace(/\{(\w+)\}/g, (match, key) => {
            return params[key] !== undefined ? params[key] : match;
        });
    }
    
    applyTranslations() {
        // Find all elements with data-i18n attribute
        const elements = document.querySelectorAll('[data-i18n]');
        
        elements.forEach(element => {
            const key = element.getAttribute('data-i18n');
            const params = this.parseParams(element);
            
            if (key) {
                const translation = this.get(key, params);
                
                // Apply translation based on element type
                if (element.tagName === 'INPUT' || element.tagName === 'TEXTAREA') {
                    if (element.hasAttribute('placeholder')) {
                        element.placeholder = translation;
                    } else {
                        element.value = translation;
                    }
                } else if (element.tagName === 'IMG') {
                    element.alt = translation;
                } else if (element.tagName === 'META') {
                    element.content = translation;
                } else {
                    element.textContent = translation;
                }
            }
        });
        
        // Update page title if it has data-i18n
        const titleElement = document.querySelector('title[data-i18n]');
        if (titleElement) {
            const key = titleElement.getAttribute('data-i18n');
            if (key) {
                document.title = this.get(key);
            }
        }
        
        // Update meta description if it has data-i18n
        const metaDesc = document.querySelector('meta[name="description"][data-i18n]');
        if (metaDesc) {
            const key = metaDesc.getAttribute('data-i18n');
            if (key) {
                metaDesc.content = this.get(key);
            }
        }
    }
    
    parseParams(element) {
        const params = {};
        
        // Check for data-i18n-params attribute
        const paramsAttr = element.getAttribute('data-i18n-params');
        if (paramsAttr) {
            try {
                Object.assign(params, JSON.parse(paramsAttr));
            } catch (error) {
                console.error('Invalid data-i18n-params:', paramsAttr);
            }
        }
        
        // Check for individual data attributes
        for (const attr of element.attributes) {
            if (attr.name.startsWith('data-i18n-param-')) {
                const key = attr.name.replace('data-i18n-param-', '');
                params[key] = attr.value;
            }
        }
        
        return params;
    }
    
    setupLanguageSwitcher() {
        const languageSwitcher = document.querySelector('.language-switcher');
        if (!languageSwitcher) return;
        
        // Create language options
        const languages = [
            { code: 'fr', name: 'Français', flag: '🇫🇷' },
            { code: 'en', name: 'English', flag: '🇬🇧' }
        ];
        
        languageSwitcher.innerHTML = languages.map(lang => `
            <button class="language-option ${lang.code === this.currentLocale ? 'active' : ''}" 
                    data-locale="${lang.code}"
                    aria-label="Switch to ${lang.name}">
                <span class="language-flag">${lang.flag}</span>
                <span class="language-name">${lang.name}</span>
            </button>
        `).join('');
        
        // Add event listeners
        const languageOptions = languageSwitcher.querySelectorAll('.language-option');
        languageOptions.forEach(option => {
            option.addEventListener('click', () => {
                const locale = option.dataset.locale;
                this.changeLocale(locale);
                
                // Update active state
                languageOptions.forEach(opt => opt.classList.remove('active'));
                option.classList.add('active');
            });
        });
    }
    
    // Get current locale
    getCurrentLocale() {
        return this.currentLocale;
    }
    
    // Get available locales
    getAvailableLocales() {
        return Array.from(this.loadedLocales);
    }
    
    // Check if locale is loaded
    isLocaleLoaded(locale) {
        return this.loadedLocales.has(locale);
    }
    
    // Format date according to current locale
    formatDate(date, options = {}) {
        const defaultOptions = {
            year: 'numeric',
            month: 'long',
            day: 'numeric'
        };
        
        const localeOptions = {
            fr: 'fr-FR',
            en: 'en-US'
        };
        
        const locale = localeOptions[this.currentLocale] || localeOptions[this.fallbackLocale];
        
        return new Intl.DateTimeFormat(locale, { ...defaultOptions, ...options }).format(date);
    }
    
    // Format number according to current locale
    formatNumber(number, options = {}) {
        const localeOptions = {
            fr: 'fr-FR',
            en: 'en-US'
        };
        
        const locale = localeOptions[this.currentLocale] || localeOptions[this.fallbackLocale];
        
        return new Intl.NumberFormat(locale, options).format(number);
    }
    
    // Format currency according to current locale
    formatCurrency(amount, currency = 'XOF', options = {}) {
        const localeOptions = {
            fr: 'fr-FR',
            en: 'en-US'
        };
        
        const locale = localeOptions[this.currentLocale] || localeOptions[this.fallbackLocale];
        
        const defaultOptions = {
            style: 'currency',
            currency: currency,
            minimumFractionDigits: 0
        };
        
        return new Intl.NumberFormat(locale, { ...defaultOptions, ...options }).format(amount);
    }
}

// Create global instance
const i18n = new I18n();

// Export for use in other modules
export { i18n };

// Export convenience function
export const t = (key, params) => i18n.get(key, params);

// Auto-initialize when DOM is loaded
document.addEventListener('DOMContentLoaded', () => {
    // I18n is already initialized in constructor
});

