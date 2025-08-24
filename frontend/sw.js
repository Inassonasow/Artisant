const CACHE_NAME = 'artisanat-senegal-v1';
const STATIC_CACHE = 'static-v1';
const DYNAMIC_CACHE = 'dynamic-v1';

// Files to cache immediately
const STATIC_FILES = [
    '/',
    '/index.html',
    '/pages/products.html',
    '/pages/artisans.html',
    '/pages/contact.html',
    '/pages/product.html',
    '/pages/favoris.html',
    '/assets/css/base.css',
    '/assets/css/layout.css',
    '/assets/css/components.css',
    '/assets/css/dark.css',
    '/assets/js/main.js',
    '/assets/js/api.js',
    '/assets/js/ui/menu.js',
    '/assets/js/ui/theme-toggle.js',
    '/assets/js/ui/favorites.js',
    '/assets/js/pages/products.js',
    '/assets/js/pages/artisans.js',
    '/assets/js/pages/contact.js',
    '/assets/js/pages/product.js',
    '/assets/js/pages/favoris.js',
    '/assets/i18n/fr.json',
    '/assets/i18n/en.json',
    'https://rsms.me/inter/inter.css',
    'https://unpkg.com/heroicons@2.0.18/24/outline/esm/index.js'
];

// Install event - cache static files
self.addEventListener('install', (event) => {
    event.waitUntil(
        caches.open(STATIC_CACHE)
            .then((cache) => {
                console.log('Caching static files');
                return cache.addAll(STATIC_FILES);
            })
            .catch((error) => {
                console.error('Error caching static files:', error);
            })
    );
    
    // Force the waiting service worker to become the active service worker
    self.skipWaiting();
});

// Activate event - clean up old caches
self.addEventListener('activate', (event) => {
    event.waitUntil(
        caches.keys()
            .then((cacheNames) => {
                return Promise.all(
                    cacheNames.map((cacheName) => {
                        if (cacheName !== STATIC_CACHE && cacheName !== DYNAMIC_CACHE) {
                            console.log('Deleting old cache:', cacheName);
                            return caches.delete(cacheName);
                        }
                    })
                );
            })
            .then(() => {
                // Take control of all clients
                return self.clients.claim();
            })
    );
});

// Fetch event - serve from cache or network
self.addEventListener('fetch', (event) => {
    const { request } = event;
    const url = new URL(request.url);
    
    // Skip non-GET requests
    if (request.method !== 'GET') {
        return;
    }
    
    // Skip non-HTTP(S) requests
    if (!url.protocol.startsWith('http')) {
        return;
    }
    
    // Handle different types of requests
    if (isStaticFile(request)) {
        event.respondWith(serveStaticFile(request));
    } else if (isAPIRequest(request)) {
        event.respondWith(serveAPIRequest(request));
    } else if (isHTMLRequest(request)) {
        event.respondWith(serveHTMLRequest(request));
    } else {
        event.respondWith(serveDynamicRequest(request));
    }
});

// Check if request is for a static file
function isStaticFile(request) {
    const url = new URL(request.url);
    return url.pathname.startsWith('/assets/') ||
           url.pathname.includes('.css') ||
           url.pathname.includes('.js') ||
           url.pathname.includes('.json') ||
           url.pathname.includes('.woff') ||
           url.pathname.includes('.woff2');
}

// Check if request is for API
function isAPIRequest(request) {
    const url = new URL(request.url);
    return url.pathname.startsWith('/api/');
}

// Check if request is for HTML page
function isHTMLRequest(request) {
    const url = new URL(request.url);
    return url.pathname.endsWith('.html') || url.pathname === '/';
}

// Serve static files from cache
async function serveStaticFile(request) {
    try {
        const cache = await caches.open(STATIC_CACHE);
        const cachedResponse = await cache.match(request);
        
        if (cachedResponse) {
            return cachedResponse;
        }
        
        // Try to fetch from network and cache
        const networkResponse = await fetch(request);
        if (networkResponse.ok) {
            cache.put(request, networkResponse.clone());
        }
        return networkResponse;
        
    } catch (error) {
        console.error('Error serving static file:', error);
        return new Response('Static file not available offline', { status: 503 });
    }
}

// Serve API requests with network-first strategy
async function serveAPIRequest(request) {
    try {
        // Try network first
        const networkResponse = await fetch(request);
        if (networkResponse.ok) {
            // Cache successful API responses
            const cache = await caches.open(DYNAMIC_CACHE);
            cache.put(request, networkResponse.clone());
            return networkResponse;
        }
        throw new Error('Network response not ok');
        
    } catch (error) {
        // Fallback to cache
        const cache = await caches.open(DYNAMIC_CACHE);
        const cachedResponse = await cache.match(request);
        
        if (cachedResponse) {
            return cachedResponse;
        }
        
        // Return offline response
        return new Response(JSON.stringify({
            error: 'API not available offline',
            message: 'Please check your connection and try again'
        }), {
            status: 503,
            headers: { 'Content-Type': 'application/json' }
        });
    }
}

// Serve HTML requests with cache-first strategy
async function serveHTMLRequest(request) {
    try {
        const cache = await caches.open(STATIC_CACHE);
        const cachedResponse = await cache.match(request);
        
        if (cachedResponse) {
            // Try to update cache in background
            fetch(request)
                .then((response) => {
                    if (response.ok) {
                        cache.put(request, response);
                    }
                })
                .catch(() => {
                    // Ignore background update errors
                });
            
            return cachedResponse;
        }
        
        // Fallback to network
        const networkResponse = await fetch(request);
        if (networkResponse.ok) {
            cache.put(request, networkResponse.clone());
        }
        return networkResponse;
        
    } catch (error) {
        console.error('Error serving HTML request:', error);
        return new Response('Page not available offline', { status: 503 });
    }
}

// Serve dynamic requests with network-first strategy
async function serveDynamicRequest(request) {
    try {
        // Try network first
        const networkResponse = await fetch(request);
        if (networkResponse.ok) {
            // Cache successful responses
            const cache = await caches.open(DYNAMIC_CACHE);
            cache.put(request, networkResponse.clone());
            return networkResponse;
        }
        throw new Error('Network response not ok');
        
    } catch (error) {
        // Fallback to cache
        const cache = await caches.open(DYNAMIC_CACHE);
        const cachedResponse = await cache.match(request);
        
        if (cachedResponse) {
            return cachedResponse;
        }
        
        // Return offline response
        return new Response('Content not available offline', { status: 503 });
    }
}

// Background sync for offline actions
self.addEventListener('sync', (event) => {
    if (event.tag === 'background-sync') {
        event.waitUntil(doBackgroundSync());
    }
});

// Handle background sync
async function doBackgroundSync() {
    try {
        // Get pending actions from IndexedDB
        const pendingActions = await getPendingActions();
        
        for (const action of pendingActions) {
            try {
                await processPendingAction(action);
                await removePendingAction(action.id);
            } catch (error) {
                console.error('Error processing pending action:', error);
            }
        }
    } catch (error) {
        console.error('Background sync error:', error);
    }
}

// Get pending actions from IndexedDB
async function getPendingActions() {
    // This would be implemented with IndexedDB
    // For now, return empty array
    return [];
}

// Process a pending action
async function processPendingAction(action) {
    // This would process different types of actions
    // like form submissions, API calls, etc.
    console.log('Processing pending action:', action);
}

// Remove a processed action
async function removePendingAction(actionId) {
    // This would remove the action from IndexedDB
    console.log('Removing processed action:', actionId);
}

// Push notification handling
self.addEventListener('push', (event) => {
    if (event.data) {
        const data = event.data.json();
        const options = {
            body: data.body || 'New notification from Artisanat Sénégalais',
            icon: '/assets/images/icon-192x192.png',
            badge: '/assets/images/badge-72x72.png',
            vibrate: [100, 50, 100],
            data: {
                url: data.url || '/'
            }
        };
        
        event.waitUntil(
            self.registration.showNotification(data.title || 'Artisanat Sénégalais', options)
        );
    }
});

// Notification click handling
self.addEventListener('notificationclick', (event) => {
    event.notification.close();
    
    event.waitUntil(
        clients.openWindow(event.notification.data.url)
    );
});

// Message handling for communication with main thread
self.addEventListener('message', (event) => {
    if (event.data && event.data.type === 'SKIP_WAITING') {
        self.skipWaiting();
    }
    
    if (event.data && event.data.type === 'GET_VERSION') {
        event.ports[0].postMessage({ version: CACHE_NAME });
    }
});

// Error handling
self.addEventListener('error', (event) => {
    console.error('Service Worker error:', event.error);
});

// Unhandled rejection handling
self.addEventListener('unhandledrejection', (event) => {
    console.error('Service Worker unhandled rejection:', event.reason);
});

