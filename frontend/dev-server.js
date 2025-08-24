#!/usr/bin/env node

/**
 * Development server for Artisanat Sénégalais frontend
 * Provides live reload and development features
 */

const http = require('http');
const fs = require('fs');
const path = require('path');
const url = require('url');

class DevServer {
    constructor() {
        this.port = process.env.PORT || 8000;
        this.host = process.env.HOST || 'localhost';
        this.rootDir = process.cwd();
        this.mimeTypes = {
            '.html': 'text/html',
            '.css': 'text/css',
            '.js': 'application/javascript',
            '.json': 'application/json',
            '.png': 'image/png',
            '.jpg': 'image/jpeg',
            '.jpeg': 'image/jpeg',
            '.gif': 'image/gif',
            '.svg': 'image/svg+xml',
            '.ico': 'image/x-icon',
            '.woff': 'font/woff',
            '.woff2': 'font/woff2',
            '.ttf': 'font/ttf',
            '.eot': 'application/vnd.ms-fontobject',
            '.otf': 'font/otf',
            '.xml': 'application/xml',
            '.txt': 'text/plain'
        };
        
        this.server = null;
        this.clients = new Set();
    }
    
    start() {
        this.server = http.createServer((req, res) => {
            this.handleRequest(req, res);
        });
        
        this.server.listen(this.port, this.host, () => {
            console.log(`🚀 Development server started at http://${this.host}:${this.port}`);
            console.log(`📁 Serving files from: ${this.rootDir}`);
            console.log(`🔧 Live reload enabled`);
            console.log(`📱 PWA features available`);
            console.log(`🌐 Press Ctrl+C to stop the server`);
        });
        
        // Handle graceful shutdown
        process.on('SIGINT', () => {
            console.log('\n🛑 Shutting down development server...');
            this.server.close(() => {
                console.log('✅ Server stopped');
                process.exit(0);
            });
        });
    }
    
    handleRequest(req, res) {
        const parsedUrl = url.parse(req.url);
        let pathname = parsedUrl.pathname;
        
        // Default to index.html for root
        if (pathname === '/') {
            pathname = '/index.html';
        }
        
        // Handle API proxy (forward to Django backend)
        if (pathname.startsWith('/api/')) {
            this.proxyToBackend(req, res);
            return;
        }
        
        // Handle static files
        const filePath = path.join(this.rootDir, pathname);
        
        // Security check - prevent directory traversal
        if (!filePath.startsWith(this.rootDir)) {
            this.sendError(res, 403, 'Forbidden');
            return;
        }
        
        fs.stat(filePath, (err, stats) => {
            if (err) {
                if (err.code === 'ENOENT') {
                    // File not found, try with .html extension
                    const htmlPath = filePath + '.html';
                    fs.stat(htmlPath, (htmlErr, htmlStats) => {
                        if (htmlErr) {
                            this.sendError(res, 404, 'File not found');
                        } else {
                            this.serveFile(res, htmlPath, htmlStats);
                        }
                    });
                } else {
                    this.sendError(res, 500, 'Internal server error');
                }
                return;
            }
            
            if (stats.isDirectory()) {
                // Directory requested, try index.html
                const indexPath = path.join(filePath, 'index.html');
                fs.stat(indexPath, (indexErr, indexStats) => {
                    if (indexErr) {
                        this.sendError(res, 404, 'Directory index not found');
                    } else {
                        this.serveFile(res, indexPath, indexStats);
                    }
                });
            } else {
                this.serveFile(res, filePath, stats);
            }
        });
    }
    
    serveFile(res, filePath, stats) {
        const ext = path.extname(filePath);
        const mimeType = this.mimeTypes[ext] || 'application/octet-stream';
        
        // Add CORS headers for development
        res.setHeader('Access-Control-Allow-Origin', '*');
        res.setHeader('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, OPTIONS');
        res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');
        
        // Add live reload script for HTML files
        if (mimeType === 'text/html') {
            res.setHeader('Content-Type', mimeType);
            res.setHeader('Content-Length', stats.size);
            
            const stream = fs.createReadStream(filePath);
            let content = '';
            
            stream.on('data', (chunk) => {
                content += chunk;
            });
            
            stream.on('end', () => {
                // Inject live reload script
                const liveReloadScript = this.getLiveReloadScript();
                content = content.replace('</body>', `${liveReloadScript}</body>`);
                
                res.end(content);
            });
            
            stream.on('error', (err) => {
                console.error('Error reading file:', err);
                this.sendError(res, 500, 'Error reading file');
            });
        } else {
            // Serve other files directly
            res.setHeader('Content-Type', mimeType);
            res.setHeader('Content-Length', stats.size);
            
            const stream = fs.createReadStream(filePath);
            stream.pipe(res);
            
            stream.on('error', (err) => {
                console.error('Error reading file:', err);
                this.sendError(res, 500, 'Error reading file');
            });
        }
    }
    
    proxyToBackend(req, res) {
        // For development, you might want to proxy API calls to your Django backend
        // This is a placeholder - implement actual proxy logic as needed
        
        res.writeHead(200, { 'Content-Type': 'application/json' });
        res.end(JSON.stringify({
            message: 'API proxy not configured',
            note: 'Configure your Django backend to run on a different port and update this proxy'
        }));
    }
    
    getLiveReloadScript() {
        return `
            <script>
                (function() {
                    const ws = new WebSocket('ws://${this.host}:${this.port + 1}');
                    
                    ws.onmessage = function(event) {
                        if (event.data === 'reload') {
                            window.location.reload();
                        }
                    };
                    
                    ws.onerror = function(error) {
                        console.log('Live reload WebSocket error:', error);
                    };
                    
                    ws.onclose = function() {
                        console.log('Live reload WebSocket closed');
                    };
                })();
            </script>
        `;
    }
    
    sendError(res, statusCode, message) {
        res.writeHead(statusCode, { 'Content-Type': 'text/html' });
        res.end(`
            <!DOCTYPE html>
            <html>
            <head>
                <title>Error ${statusCode}</title>
                <style>
                    body { font-family: Arial, sans-serif; text-align: center; padding: 50px; }
                    .error { color: #e74c3c; font-size: 72px; margin-bottom: 20px; }
                    .message { color: #2c3e50; font-size: 24px; }
                </style>
            </head>
            <body>
                <div class="error">${statusCode}</div>
                <div class="message">${message}</div>
                <p><a href="/">Return to homepage</a></p>
            </body>
            </html>
        `);
    }
    
    // File watcher for live reload
    watchFiles() {
        const chokidar = require('chokidar');
        
        const watcher = chokidar.watch([
            '**/*.html',
            '**/*.css',
            '**/*.js',
            '**/*.json'
        ], {
            ignored: /(^|[\/\\])\../,
            persistent: true
        });
        
        watcher.on('change', (filePath) => {
            console.log(`🔄 File changed: ${filePath}`);
            this.notifyClients('reload');
        });
        
        watcher.on('add', (filePath) => {
            console.log(`📁 File added: ${filePath}`);
        });
        
        watcher.on('unlink', (filePath) => {
            console.log(`🗑️  File removed: ${filePath}`);
        });
        
        console.log('👀 File watcher started');
    }
    
    notifyClients(message) {
        this.clients.forEach(client => {
            try {
                client.send(message);
            } catch (error) {
                // Remove disconnected clients
                this.clients.delete(client);
            }
        });
    }
}

// Start the server
const devServer = new DevServer();

// Check if chokidar is available for file watching
try {
    require.resolve('chokidar');
    devServer.watchFiles();
} catch (error) {
    console.log('⚠️  chokidar not installed - file watching disabled');
    console.log('   Install with: npm install chokidar');
}

devServer.start();

