class PWA {
    constructor() {
        this.swRegistration = null;
        this.updateAvailable = false;
        this.init();
    }
    
    async init() {
        if ('serviceWorker' in navigator) {
            try {
                await this.registerServiceWorker();
                this.setupUpdateHandling();
                this.setupInstallPrompt();
            } catch (error) {
                console.error('PWA initialization failed:', error);
            }
        }
    }
    
    async registerServiceWorker() {
        try {
            this.swRegistration = await navigator.serviceWorker.register('/sw.js', {
                scope: '/'
            });
            
            console.log('Service Worker registered successfully:', this.swRegistration);
            
            // Handle updates
            this.swRegistration.addEventListener('updatefound', () => {
                const newWorker = this.swRegistration.installing;
                newWorker.addEventListener('statechange', () => {
                    if (newWorker.state === 'installed' && navigator.serviceWorker.controller) {
                        this.updateAvailable = true;
                        this.showUpdateNotification();
                    }
                });
            });
            
        } catch (error) {
            console.error('Service Worker registration failed:', error);
            throw error;
        }
    }
    
    setupUpdateHandling() {
        // Handle controller change (new SW activated)
        navigator.serviceWorker.addEventListener('controllerchange', () => {
            console.log('New Service Worker activated');
            this.updateAvailable = false;
            
            // Reload page to use new SW
            if (this.updateAvailable) {
                window.location.reload();
            }
        });
        
        // Handle message from SW
        navigator.serviceWorker.addEventListener('message', (event) => {
            if (event.data && event.data.type === 'SKIP_WAITING') {
                this.skipWaiting();
            }
        });
    }
    
    setupInstallPrompt() {
        let deferredPrompt;
        
        window.addEventListener('beforeinstallprompt', (e) => {
            e.preventDefault();
            deferredPrompt = e;
            
            // Show install button or banner
            this.showInstallPrompt();
        });
        
        // Handle successful installation
        window.addEventListener('appinstalled', () => {
            console.log('PWA installed successfully');
            this.hideInstallPrompt();
        });
    }
    
    showUpdateNotification() {
        // Create update notification
        const notification = document.createElement('div');
        notification.className = 'pwa-update-notification';
        notification.innerHTML = `
            <div class="pwa-update-content">
                <p>Une nouvelle version est disponible !</p>
                <div class="pwa-update-actions">
                    <button class="btn btn--primary" id="pwa-update-now">
                        Mettre à jour maintenant
                    </button>
                    <button class="btn btn--outline" id="pwa-update-later">
                        Plus tard
                    </button>
                </div>
            </div>
        `;
        
        // Add styles
        this.addUpdateNotificationStyles();
        
        // Add to page
        document.body.appendChild(notification);
        
        // Add event listeners
        document.getElementById('pwa-update-now').addEventListener('click', () => {
            this.updateNow();
        });
        
        document.getElementById('pwa-update-later').addEventListener('click', () => {
            this.hideUpdateNotification();
        });
        
        // Auto-hide after 10 seconds
        setTimeout(() => {
            this.hideUpdateNotification();
        }, 10000);
    }
    
    hideUpdateNotification() {
        const notification = document.querySelector('.pwa-update-notification');
        if (notification) {
            notification.remove();
        }
    }
    
    showInstallPrompt() {
        // Create install prompt
        const prompt = document.createElement('div');
        prompt.className = 'pwa-install-prompt';
        prompt.innerHTML = `
            <div class="pwa-install-content">
                <div class="pwa-install-icon">
                    <svg width="48" height="48" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                        <path d="M12 2L2 7l10 5 10-5-10-5zM2 17l10 5 10-5M2 12l10 5 10-5"></path>
                    </svg>
                </div>
                <div class="pwa-install-text">
                    <h3>Installer l'application</h3>
                    <p>Installez Artisanat Sénégalais sur votre appareil pour un accès rapide et hors ligne</p>
                </div>
                <div class="pwa-install-actions">
                    <button class="btn btn--primary" id="pwa-install">
                        Installer
                    </button>
                    <button class="btn btn--outline" id="pwa-install-dismiss">
                        Plus tard
                    </button>
                </div>
            </div>
        `;
        
        // Add styles
        this.addInstallPromptStyles();
        
        // Add to page
        document.body.appendChild(prompt);
        
        // Add event listeners
        document.getElementById('pwa-install').addEventListener('click', () => {
            this.installApp();
        });
        
        document.getElementById('pwa-install-dismiss').addEventListener('click', () => {
            this.hideInstallPrompt();
        });
        
        // Auto-hide after 15 seconds
        setTimeout(() => {
            this.hideInstallPrompt();
        }, 15000);
    }
    
    hideInstallPrompt() {
        const prompt = document.querySelector('.pwa-install-prompt');
        if (prompt) {
            prompt.remove();
        }
    }
    
    async installApp() {
        if (window.deferredPrompt) {
            window.deferredPrompt.prompt();
            const { outcome } = await window.deferredPrompt.userChoice;
            
            if (outcome === 'accepted') {
                console.log('User accepted the install prompt');
            } else {
                console.log('User dismissed the install prompt');
            }
            
            window.deferredPrompt = null;
            this.hideInstallPrompt();
        }
    }
    
    async updateNow() {
        if (this.swRegistration && this.swRegistration.waiting) {
            // Send message to waiting SW to skip waiting
            this.swRegistration.waiting.postMessage({ type: 'SKIP_WAITING' });
        }
    }
    
    skipWaiting() {
        if (this.swRegistration && this.swRegistration.waiting) {
            this.swRegistration.waiting.postMessage({ type: 'SKIP_WAITING' });
        }
    }
    
    addUpdateNotificationStyles() {
        if (!document.getElementById('pwa-update-styles')) {
            const style = document.createElement('style');
            style.id = 'pwa-update-styles';
            style.textContent = `
                .pwa-update-notification {
                    position: fixed;
                    top: 20px;
                    right: 20px;
                    background: var(--color-background);
                    border: 1px solid var(--color-primary);
                    border-radius: 8px;
                    padding: 16px;
                    box-shadow: 0 4px 12px rgba(0, 0, 0, 0.15);
                    z-index: 10001;
                    max-width: 300px;
                    animation: slideInRight 0.3s ease;
                }
                
                .pwa-update-content p {
                    margin: 0 0 12px 0;
                    font-weight: 500;
                }
                
                .pwa-update-actions {
                    display: flex;
                    gap: 8px;
                }
                
                .pwa-update-actions .btn {
                    flex: 1;
                    padding: 8px 12px;
                    font-size: 14px;
                }
                
                @keyframes slideInRight {
                    from {
                        transform: translateX(100%);
                        opacity: 0;
                    }
                    to {
                        transform: translateX(0);
                        opacity: 1;
                    }
                }
                
                @media (max-width: 768px) {
                    .pwa-update-notification {
                        top: 10px;
                        right: 10px;
                        left: 10px;
                        max-width: none;
                    }
                }
            `;
            document.head.appendChild(style);
        }
    }
    
    addInstallPromptStyles() {
        if (!document.getElementById('pwa-install-styles')) {
            const style = document.createElement('style');
            style.id = 'pwa-install-styles';
            style.textContent = `
                .pwa-install-prompt {
                    position: fixed;
                    bottom: 20px;
                    left: 20px;
                    right: 20px;
                    background: var(--color-background);
                    border: 1px solid var(--color-border);
                    border-radius: 12px;
                    padding: 20px;
                    box-shadow: 0 8px 24px rgba(0, 0, 0, 0.15);
                    z-index: 10001;
                    animation: slideInUp 0.3s ease;
                }
                
                .pwa-install-content {
                    display: flex;
                    align-items: center;
                    gap: 16px;
                }
                
                .pwa-install-icon {
                    flex-shrink: 0;
                    color: var(--color-primary);
                }
                
                .pwa-install-text {
                    flex: 1;
                    min-width: 0;
                }
                
                .pwa-install-text h3 {
                    margin: 0 0 4px 0;
                    font-size: 16px;
                    font-weight: 600;
                }
                
                .pwa-install-text p {
                    margin: 0;
                    font-size: 14px;
                    opacity: 0.8;
                    line-height: 1.4;
                }
                
                .pwa-install-actions {
                    display: flex;
                    gap: 8px;
                    flex-shrink: 0;
                }
                
                .pwa-install-actions .btn {
                    padding: 8px 16px;
                    font-size: 14px;
                }
                
                @keyframes slideInUp {
                    from {
                        transform: translateY(100%);
                        opacity: 0;
                    }
                    to {
                        transform: translateY(0);
                        opacity: 1;
                    }
                }
                
                @media (max-width: 768px) {
                    .pwa-install-prompt {
                        bottom: 10px;
                        left: 10px;
                        right: 10px;
                    }
                    
                    .pwa-install-content {
                        flex-direction: column;
                        text-align: center;
                    }
                    
                    .pwa-install-actions {
                        width: 100%;
                    }
                }
            `;
            document.head.appendChild(style);
        }
    }
    
    // Check if app is installed
    isInstalled() {
        return window.matchMedia('(display-mode: standalone)').matches ||
               window.navigator.standalone === true;
    }
    
    // Check if app is running offline
    isOffline() {
        return !navigator.onLine;
    }
    
    // Get app version
    async getVersion() {
        if (this.swRegistration) {
            return new Promise((resolve) => {
                const channel = new MessageChannel();
                channel.port1.onmessage = (event) => {
                    resolve(event.data.version);
                };
                this.swRegistration.active.postMessage(
                    { type: 'GET_VERSION' },
                    [channel.port2]
                );
            });
        }
        return null;
    }
}

// Create global instance
const pwa = new PWA();

// Export for use in other modules
export { pwa };

// Auto-initialize when DOM is loaded
document.addEventListener('DOMContentLoaded', () => {
    // PWA is already initialized in constructor
});

