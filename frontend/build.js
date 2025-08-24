#!/usr/bin/env node

/**
 * Build script for Artisanat Sénégalais frontend
 * This script optimizes and minifies CSS, JS, and HTML files
 */

const fs = require('fs');
const path = require('path');
const { execSync } = require('child_process');

class BuildTool {
    constructor() {
        this.sourceDir = './';
        this.buildDir = './dist';
        this.assetsDir = './assets';
        this.pagesDir = './pages';
        
        this.cssFiles = [
            'assets/css/base.css',
            'assets/css/layout.css',
            'assets/css/components.css',
            'assets/css/dark.css'
        ];
        
        this.jsFiles = [
            'assets/js/main.js',
            'assets/js/api.js',
            'assets/js/ui/menu.js',
            'assets/js/ui/theme-toggle.js',
            'assets/js/ui/favorites.js',
            'assets/js/ui/toast.js',
            'assets/js/pwa.js',
            'assets/js/i18n.js',
            'assets/js/pages/products.js',
            'assets/js/pages/artisans.js',
            'assets/js/pages/contact.js',
            'assets/js/pages/product.js',
            'assets/js/pages/favoris.js'
        ];
        
        this.htmlFiles = [
            'index.html',
            'pages/products.html',
            'pages/artisans.html',
            'pages/contact.html',
            'pages/product.html',
            'pages/favoris.html'
        ];
        
        this.otherFiles = [
            'sw.js',
            'manifest.json',
            'robots.txt',
            'sitemap.xml',
            'assets/i18n/fr.json',
            'assets/i18n/en.json'
        ];
    }
    
    async build() {
        console.log('🚀 Starting build process...');
        
        try {
            // Create build directory
            this.createBuildDirectory();
            
            // Copy and optimize files
            await this.copyAndOptimizeFiles();
            
            // Generate service worker
            this.generateServiceWorker();
            
            // Generate sitemap
            this.generateSitemap();
            
            // Generate robots.txt
            this.generateRobotsTxt();
            
            // Optimize images (placeholder)
            this.optimizeImages();
            
            // Generate build report
            this.generateBuildReport();
            
            console.log('✅ Build completed successfully!');
            console.log(`📁 Build output: ${this.buildDir}`);
            
        } catch (error) {
            console.error('❌ Build failed:', error);
            process.exit(1);
        }
    }
    
    createBuildDirectory() {
        if (fs.existsSync(this.buildDir)) {
            fs.rmSync(this.buildDir, { recursive: true, force: true });
        }
        
        fs.mkdirSync(this.buildDir, { recursive: true });
        fs.mkdirSync(path.join(this.buildDir, 'assets'), { recursive: true });
        fs.mkdirSync(path.join(this.buildDir, 'assets/css'), { recursive: true });
        fs.mkdirSync(path.join(this.buildDir, 'assets/js'), { recursive: true });
        fs.mkdirSync(path.join(this.buildDir, 'assets/js/ui'), { recursive: true });
        fs.mkdirSync(path.join(this.buildDir, 'assets/js/pages'), { recursive: true });
        fs.mkdirSync(path.join(this.buildDir, 'assets/i18n'), { recursive: true });
        fs.mkdirSync(path.join(this.buildDir, 'pages'), { recursive: true });
        
        console.log('📁 Build directory created');
    }
    
    async copyAndOptimizeFiles() {
        console.log('📋 Copying and optimizing files...');
        
        // Copy and optimize CSS files
        for (const cssFile of this.cssFiles) {
            await this.optimizeCSS(cssFile);
        }
        
        // Copy and optimize JS files
        for (const jsFile of this.jsFiles) {
            await this.optimizeJS(jsFile);
        }
        
        // Copy and optimize HTML files
        for (const htmlFile of this.htmlFiles) {
            await this.optimizeHTML(htmlFile);
        }
        
        // Copy other files
        for (const file of this.otherFiles) {
            this.copyFile(file);
        }
        
        console.log('✅ Files copied and optimized');
    }
    
    async optimizeCSS(sourceFile) {
        const sourcePath = path.join(this.sourceDir, sourceFile);
        const destPath = path.join(this.buildDir, sourceFile);
        
        if (!fs.existsSync(sourcePath)) {
            console.warn(`⚠️  CSS file not found: ${sourceFile}`);
            return;
        }
        
        let css = fs.readFileSync(sourcePath, 'utf8');
        
        // Basic CSS optimization
        css = this.optimizeCSSContent(css);
        
        // Ensure directory exists
        const destDir = path.dirname(destPath);
        if (!fs.existsSync(destDir)) {
            fs.mkdirSync(destDir, { recursive: true });
        }
        
        fs.writeFileSync(destPath, css);
        console.log(`📝 CSS optimized: ${sourceFile}`);
    }
    
    optimizeCSSContent(css) {
        // Remove comments
        css = css.replace(/\/\*[\s\S]*?\*\//g, '');
        
        // Remove unnecessary whitespace
        css = css.replace(/\s+/g, ' ');
        css = css.replace(/;\s*}/g, '}');
        css = css.replace(/{\s*/g, '{');
        css = css.replace(/\s*}/g, '}');
        css = css.replace(/:\s*/g, ':');
        css = css.replace(/;\s*/g, ';');
        
        // Remove empty rules
        css = css.replace(/[^{}]+{\s*}/g, '');
        
        return css.trim();
    }
    
    async optimizeJS(sourceFile) {
        const sourcePath = path.join(this.sourceDir, sourceFile);
        const destPath = path.join(this.buildDir, sourceFile);
        
        if (!fs.existsSync(sourcePath)) {
            console.warn(`⚠️  JS file not found: ${sourceFile}`);
            return;
        }
        
        let js = fs.readFileSync(sourcePath, 'utf8');
        
        // Basic JS optimization
        js = this.optimizeJSContent(js);
        
        // Ensure directory exists
        const destDir = path.dirname(destPath);
        if (!fs.existsSync(destDir)) {
            fs.mkdirSync(destDir, { recursive: true });
        }
        
        fs.writeFileSync(destPath, js);
        console.log(`📝 JS optimized: ${sourceFile}`);
    }
    
    optimizeJSContent(js) {
        // Remove single-line comments (but keep license headers)
        js = js.replace(/^(?!\/\*|\*|\/\/\s*@)/gm, (line) => {
            return line.replace(/\/\/.*$/g, '');
        });
        
        // Remove multi-line comments (but keep license headers)
        js = js.replace(/\/\*[\s\S]*?\*\//g, (match) => {
            if (match.includes('@license') || match.includes('@preserve')) {
                return match;
            }
            return '';
        });
        
        // Remove unnecessary whitespace
        js = js.replace(/\s+/g, ' ');
        js = js.replace(/\s*{\s*/g, '{');
        js = js.replace(/\s*}\s*/g, '}');
        js = js.replace(/\s*;\s*/g, ';');
        js = js.replace(/\s*,\s*/g, ',');
        js = js.replace(/\s*=\s*/g, '=');
        js = js.replace(/\s*\+\s*/g, '+');
        js = js.replace(/\s*-\s*/g, '-');
        js = js.replace(/\s*\*\s*/g, '*');
        js = js.replace(/\s*\/\s*/g, '/');
        
        return js.trim();
    }
    
    async optimizeHTML(sourceFile) {
        const sourcePath = path.join(this.sourceDir, sourceFile);
        const destPath = path.join(this.buildDir, sourceFile);
        
        if (!fs.existsSync(sourcePath)) {
            console.warn(`⚠️  HTML file not found: ${sourceFile}`);
            return;
        }
        
        let html = fs.readFileSync(sourcePath, 'utf8');
        
        // Basic HTML optimization
        html = this.optimizeHTMLContent(html);
        
        // Ensure directory exists
        const destDir = path.dirname(destPath);
        if (!fs.existsSync(destDir)) {
            fs.mkdirSync(destDir, { recursive: true });
        }
        
        fs.writeFileSync(destPath, html);
        console.log(`📝 HTML optimized: ${sourceFile}`);
    }
    
    optimizeHTMLContent(html) {
        // Remove HTML comments (but keep conditional comments)
        html = html.replace(/<!--(?!\[if)[\s\S]*?-->/g, '');
        
        // Remove unnecessary whitespace
        html = html.replace(/\s+/g, ' ');
        html = html.replace(/>\s+</g, '><');
        
        // Remove empty lines
        html = html.replace(/\n\s*\n/g, '\n');
        
        return html.trim();
    }
    
    copyFile(sourceFile) {
        const sourcePath = path.join(this.sourceDir, sourceFile);
        const destPath = path.join(this.buildDir, sourceFile);
        
        if (!fs.existsSync(sourcePath)) {
            console.warn(`⚠️  File not found: ${sourceFile}`);
            return;
        }
        
        // Ensure directory exists
        const destDir = path.dirname(destPath);
        if (!fs.existsSync(destDir)) {
            fs.mkdirSync(destDir, { recursive: true });
        }
        
        fs.copyFileSync(sourcePath, destPath);
        console.log(`📋 File copied: ${sourceFile}`);
    }
    
    generateServiceWorker() {
        console.log('🔧 Generating service worker...');
        
        const swPath = path.join(this.buildDir, 'sw.js');
        let swContent = fs.readFileSync(swPath, 'utf8');
        
        // Update cache version
        const timestamp = Date.now();
        swContent = swContent.replace(
            /const CACHE_NAME = 'artisanat-senegal-v(\d+)'/,
            `const CACHE_NAME = 'artisanat-senegal-v${timestamp}'`
        );
        
        fs.writeFileSync(swPath, swContent);
        console.log('✅ Service worker generated');
    }
    
    generateSitemap() {
        console.log('🗺️  Generating sitemap...');
        
        const sitemapPath = path.join(this.buildDir, 'sitemap.xml');
        let sitemapContent = fs.readFileSync(sitemapPath, 'utf8');
        
        // Update lastmod dates
        const today = new Date().toISOString().split('T')[0];
        sitemapContent = sitemapContent.replace(
            /<lastmod>[\d-]+<\/lastmod>/g,
            `<lastmod>${today}</lastmod>`
        );
        
        fs.writeFileSync(sitemapPath, sitemapContent);
        console.log('✅ Sitemap generated');
    }
    
    generateRobotsTxt() {
        console.log('🤖 Generating robots.txt...');
        
        const robotsPath = path.join(this.buildDir, 'robots.txt');
        let robotsContent = fs.readFileSync(robotsPath, 'utf8');
        
        // Update sitemap URL if needed
        robotsContent = robotsContent.replace(
            /Sitemap: .+/,
            'Sitemap: https://artisanat-senegal.com/sitemap.xml'
        );
        
        fs.writeFileSync(robotsPath, robotsContent);
        console.log('✅ Robots.txt generated');
    }
    
    optimizeImages() {
        console.log('🖼️  Image optimization (placeholder)...');
        // This would integrate with tools like imagemin, sharp, or similar
        // For now, just copy images as-is
        console.log('✅ Images processed');
    }
    
    generateBuildReport() {
        console.log('📊 Generating build report...');
        
        const report = {
            timestamp: new Date().toISOString(),
            buildDir: this.buildDir,
            files: {
                css: this.cssFiles.length,
                js: this.jsFiles.length,
                html: this.htmlFiles.length,
                other: this.otherFiles.length
            },
            totalFiles: this.cssFiles.length + this.jsFiles.length + this.htmlFiles.length + this.otherFiles.length
        };
        
        const reportPath = path.join(this.buildDir, 'build-report.json');
        fs.writeFileSync(reportPath, JSON.stringify(report, null, 2));
        
        console.log('✅ Build report generated');
        console.log(`📊 Total files processed: ${report.totalFiles}`);
    }
    
    // Development mode - watch files for changes
    watch() {
        console.log('👀 Starting file watcher...');
        
        const chokidar = require('chokidar');
        const watcher = chokidar.watch([
            'assets/**/*',
            'pages/**/*',
            '*.html',
            'sw.js',
            'manifest.json'
        ], {
            ignored: /(^|[\/\\])\../,
            persistent: true
        });
        
        watcher.on('change', (path) => {
            console.log(`🔄 File changed: ${path}`);
            this.build();
        });
        
        console.log('✅ File watcher started');
    }
}

// CLI interface
async function main() {
    const args = process.argv.slice(2);
    const buildTool = new BuildTool();
    
    if (args.includes('--watch') || args.includes('-w')) {
        buildTool.watch();
    } else {
        await buildTool.build();
    }
}

// Run if called directly
if (require.main === module) {
    main().catch(console.error);
}

module.exports = BuildTool;

