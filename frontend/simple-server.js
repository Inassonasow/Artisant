const http = require('http');
const fs = require('fs');
const path = require('path');
const url = require('url');

const PORT = 8000;

// Types MIME pour les fichiers
const mimeTypes = {
    '.html': 'text/html',
    '.css': 'text/css',
    '.js': 'application/javascript',
    '.json': 'application/json',
    '.png': 'image/png',
    '.jpg': 'image/jpeg',
    '.gif': 'image/gif',
    '.svg': 'image/svg+xml',
    '.ico': 'image/x-icon'
};

const server = http.createServer((req, res) => {
    // Parser l'URL
    const parsedUrl = url.parse(req.url);
    let pathname = parsedUrl.pathname;
    
    // Gérer la racine
    if (pathname === '/') {
        pathname = '/index.html';
    }
    
    // Construire le chemin du fichier
    const filePath = path.join(__dirname, pathname);
    
    // Obtenir l'extension du fichier
    const ext = path.extname(filePath);
    const contentType = mimeTypes[ext] || 'application/octet-stream';
    
    // Lire le fichier
    fs.readFile(filePath, (err, data) => {
        if (err) {
            // Fichier non trouvé
            res.writeHead(404, { 'Content-Type': 'text/html' });
            res.end(`
                <html>
                    <head><title>404 - Fichier non trouvé</title></head>
                    <body>
                        <h1>404 - Fichier non trouvé</h1>
                        <p>Le fichier <strong>${pathname}</strong> n'a pas été trouvé.</p>
                        <p>Chemin demandé : ${filePath}</p>
                        <hr>
                        <p><a href="/">Retour à l'accueil</a></p>
                    </body>
                </html>
            `);
            return;
        }
        
        // Fichier trouvé
        res.writeHead(200, { 
            'Content-Type': contentType,
            'Cache-Control': 'no-cache'
        });
        res.end(data);
    });
});

server.listen(PORT, () => {
    console.log(`🚀 Serveur démarré sur http://localhost:${PORT}`);
    console.log(`📁 Dossier racine : ${__dirname}`);
    console.log(`🎨 CSS disponible sur : http://localhost:${PORT}/assets/css/`);
    console.log(`📄 Testez : http://localhost:${PORT}/simple-test.html`);
});

// Gestion des erreurs
server.on('error', (err) => {
    console.error('❌ Erreur du serveur :', err);
});
