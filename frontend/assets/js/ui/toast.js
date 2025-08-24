class Toast {
    constructor() {
        this.toasts = [];
        this.container = null;
        this.init();
    }
    
    init() {
        this.createContainer();
        this.setupStyles();
    }
    
    createContainer() {
        this.container = document.createElement('div');
        this.container.id = 'toast-container';
        this.container.className = 'toast-container';
        document.body.appendChild(this.container);
    }
    
    setupStyles() {
        if (!document.getElementById('toast-styles')) {
            const style = document.createElement('style');
            style.id = 'toast-styles';
            style.textContent = `
                .toast-container {
                    position: fixed;
                    top: 20px;
                    right: 20px;
                    z-index: 10000;
                    display: flex;
                    flex-direction: column;
                    gap: 10px;
                    max-width: 400px;
                }
                
                .toast {
                    background: var(--color-background);
                    color: var(--color-text);
                    border: 1px solid var(--color-border);
                    border-radius: 8px;
                    padding: 16px 20px;
                    box-shadow: 0 4px 12px rgba(0, 0, 0, 0.15);
                    display: flex;
                    align-items: center;
                    gap: 12px;
                    transform: translateX(100%);
                    opacity: 0;
                    transition: all 0.3s ease;
                    max-width: 100%;
                    word-wrap: break-word;
                }
                
                .toast.show {
                    transform: translateX(0);
                    opacity: 1;
                }
                
                .toast.hide {
                    transform: translateX(100%);
                    opacity: 0;
                }
                
                .toast--success {
                    border-left: 4px solid var(--color-success);
                }
                
                .toast--error {
                    border-left: 4px solid var(--color-error);
                }
                
                .toast--warning {
                    border-left: 4px solid var(--color-warning);
                }
                
                .toast--info {
                    border-left: 4px solid var(--color-info);
                }
                
                .toast__icon {
                    flex-shrink: 0;
                    width: 20px;
                    height: 20px;
                }
                
                .toast__content {
                    flex: 1;
                    min-width: 0;
                }
                
                .toast__title {
                    font-weight: 600;
                    margin: 0 0 4px 0;
                    font-size: 14px;
                }
                
                .toast__message {
                    margin: 0;
                    font-size: 13px;
                    line-height: 1.4;
                    opacity: 0.9;
                }
                
                .toast__close {
                    background: none;
                    border: none;
                    color: var(--color-text);
                    cursor: pointer;
                    padding: 4px;
                    border-radius: 4px;
                    opacity: 0.6;
                    transition: opacity 0.2s ease;
                    flex-shrink: 0;
                }
                
                .toast__close:hover {
                    opacity: 1;
                    background: var(--color-background-hover);
                }
                
                .toast__progress {
                    position: absolute;
                    bottom: 0;
                    left: 0;
                    height: 3px;
                    background: var(--color-primary);
                    border-radius: 0 0 8px 8px;
                    transition: width linear;
                }
                
                @media (max-width: 768px) {
                    .toast-container {
                        top: 10px;
                        right: 10px;
                        left: 10px;
                        max-width: none;
                    }
                    
                    .toast {
                        padding: 14px 16px;
                    }
                }
            `;
            document.head.appendChild(style);
        }
    }
    
    show(message, type = 'info', options = {}) {
        const toast = this.createToast(message, type, options);
        this.toasts.push(toast);
        this.container.appendChild(toast);
        
        // Trigger animation
        requestAnimationFrame(() => {
            toast.classList.add('show');
        });
        
        // Auto-hide after duration
        const duration = options.duration || this.getDefaultDuration(type);
        if (duration > 0) {
            this.autoHide(toast, duration);
        }
        
        // Add progress bar if duration > 0
        if (duration > 0) {
            this.addProgressBar(toast, duration);
        }
        
        return toast;
    }
    
    createToast(message, type, options) {
        const toast = document.createElement('div');
        toast.className = `toast toast--${type}`;
        
        const icon = this.getIcon(type);
        const title = options.title || this.getDefaultTitle(type);
        
        toast.innerHTML = `
            <div class="toast__icon">
                ${icon}
            </div>
            <div class="toast__content">
                ${title ? `<div class="toast__title">${title}</div>` : ''}
                <div class="toast__message">${message}</div>
            </div>
            <button class="toast__close" aria-label="Close notification">
                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                    <line x1="18" y1="6" x2="6" y2="18"></line>
                    <line x1="6" y1="6" x2="18" y2="18"></line>
                </svg>
            </button>
        `;
        
        // Add close button functionality
        const closeBtn = toast.querySelector('.toast__close');
        closeBtn.addEventListener('click', () => {
            this.hide(toast);
        });
        
        // Add click to dismiss if enabled
        if (options.clickToDismiss !== false) {
            toast.addEventListener('click', (e) => {
                if (e.target !== closeBtn && !closeBtn.contains(e.target)) {
                    this.hide(toast);
                }
            });
        }
        
        return toast;
    }
    
    getIcon(type) {
        const icons = {
            success: `<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14"></path>
                <polyline points="22,4 12,14.01 9,11.01"></polyline>
            </svg>`,
            error: `<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <circle cx="12" cy="12" r="10"></circle>
                <line x1="15" y1="9" x2="9" y2="15"></line>
                <line x1="9" y1="9" x2="15" y2="15"></line>
            </svg>`,
            warning: `<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <path d="M10.29 3.86L1.82 18a2 2 0 0 0 1.71 3h16.94a2 2 0 0 0 1.71-3L13.71 3.86a2 2 0 0 0-3.42 0z"></path>
                <line x1="12" y1="9" x2="12" y2="13"></line>
                <line x1="12" y1="17" x2="12.01" y2="17"></line>
            </svg>`,
            info: `<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <circle cx="12" cy="12" r="10"></circle>
                <line x1="12" y1="16" x2="12" y2="12"></line>
                <line x1="12" y1="8" x2="12.01" y2="8"></line>
            </svg>`
        };
        
        return icons[type] || icons.info;
    }
    
    getDefaultTitle(type) {
        const titles = {
            success: 'Success',
            error: 'Error',
            warning: 'Warning',
            info: 'Information'
        };
        
        return titles[type] || titles.info;
    }
    
    getDefaultDuration(type) {
        const durations = {
            success: 4000,
            error: 6000,
            warning: 5000,
            info: 4000
        };
        
        return durations[type] || durations.info;
    }
    
    autoHide(toast, duration) {
        setTimeout(() => {
            if (toast.parentNode) {
                this.hide(toast);
            }
        }, duration);
    }
    
    addProgressBar(toast, duration) {
        const progress = document.createElement('div');
        progress.className = 'toast__progress';
        progress.style.width = '100%';
        toast.appendChild(progress);
        
        // Animate progress bar
        requestAnimationFrame(() => {
            progress.style.transition = `width ${duration}ms linear`;
            progress.style.width = '0%';
        });
    }
    
    hide(toast) {
        toast.classList.add('hide');
        
        setTimeout(() => {
            if (toast.parentNode) {
                toast.parentNode.removeChild(toast);
                this.toasts = this.toasts.filter(t => t !== toast);
            }
        }, 300);
    }
    
    hideAll() {
        this.toasts.forEach(toast => {
            this.hide(toast);
        });
    }
    
    // Convenience methods
    success(message, options = {}) {
        return this.show(message, 'success', options);
    }
    
    error(message, options = {}) {
        return this.show(message, 'error', options);
    }
    
    warning(message, options = {}) {
        return this.show(message, 'warning', options);
    }
    
    info(message, options = {}) {
        return this.show(message, 'info', options);
    }
}

// Create global instance
const toast = new Toast();

// Export function for use in other modules
export function showToast(message, type = 'info', options = {}) {
    return toast.show(message, type, options);
}

// Export convenience functions
export const showSuccess = (message, options) => toast.success(message, options);
export const showError = (message, options) => toast.error(message, options);
export const showWarning = (message, options) => toast.warning(message, options);
export const showInfo = (message, options) => toast.info(message, options);

// Export toast instance for advanced usage
export { toast };

