#!/usr/bin/env python
"""
Script pour créer des données de démo pour Artisanat Sénégalais
Usage: python create_data.py
"""

import os
import django

# Configuration Django
os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'artisanat_api.settings')
django.setup()

from apps.core.models import Category, Artisan, Product, Testimonial

def create_categories():
    """Créer les catégories de base"""
    print("Création des catégories...")
    
    categories_data = [
        {
            'name': 'Bijoux traditionnels',
            'slug': 'bijoux-traditionnels',
            'description': 'Bijoux artisanaux en or, argent et pierres précieuses du Sénégal'
        },
        {
            'name': 'Textiles et tissus',
            'slug': 'textiles-et-tissus',
            'description': 'Boubou, pagne, tissus traditionnels et vêtements artisanaux'
        },
        {
            'name': 'Poterie et céramique',
            'slug': 'poterie-et-ceramique',
            'description': 'Vases, pots et objets décoratifs en terre cuite'
        },
        {
            'name': 'Sculpture sur bois',
            'slug': 'sculpture-sur-bois',
            'description': 'Statuettes, masques et objets décoratifs sculptés'
        },
        {
            'name': 'Cuir et maroquinerie',
            'slug': 'cuir-et-maroquinerie',
            'description': 'Sacs, sandales et accessoires en cuir traditionnel'
        }
    ]
    
    created_categories = []
    for cat_data in categories_data:
        category, created = Category.objects.get_or_create(
            slug=cat_data['slug'],
            defaults=cat_data
        )
        if created:
            print(f"✅ Catégorie créée : {category.name}")
        else:
            print(f"ℹ️  Catégorie existante : {category.name}")
        created_categories.append(category)
    
    return created_categories

def create_artisans(categories):
    """Créer les artisans"""
    print("\nCréation des artisans...")
    
    artisans_data = [
        {
            'name': 'Mamadou Diallo',
            'email': 'mamadou.diallo@email.com',
            'phone': '+221 77 123 45 67',
            'bio': 'Maître bijoutier traditionnel avec 25 ans d\'expérience dans l\'art du filigrane',
            'region': 'DAKAR',
            'latitude': '14.7167',
            'longitude': '-17.4677',
            'social_links': {
                'facebook': 'https://facebook.com/mamadou.diallo',
                'instagram': 'https://instagram.com/mamadou_diallo_art'
            },
            'specialties': [categories[0]]  # Bijoux traditionnels
        },
        {
            'name': 'Fatou Sall',
            'email': 'fatou.sall@email.com',
            'phone': '+221 76 234 56 78',
            'bio': 'Artisane textile spécialisée dans la confection de boubous traditionnels',
            'region': 'SAINT_LOUIS',
            'latitude': '16.0333',
            'longitude': '-16.5000',
            'social_links': {
                'instagram': 'https://instagram.com/fatou_sall_textiles'
            },
            'specialties': [categories[1]]  # Textiles et tissus
        },
        {
            'name': 'Ousmane Ba',
            'email': 'ousmane.ba@email.com',
            'phone': '+221 75 345 67 89',
            'bio': 'Sculpteur sur bois renommé, créateur de masques et statuettes traditionnelles',
            'region': 'THIES',
            'latitude': '14.7833',
            'longitude': '-16.9333',
            'social_links': {
                'facebook': 'https://facebook.com/ousmane.ba',
                'website': 'https://ousmane-ba-sculpture.com'
            },
            'specialties': [categories[3]]  # Sculpture sur bois
        }
    ]
    
    created_artisans = []
    for art_data in artisans_data:
        specialties = art_data.pop('specialties')
        artisan, created = Artisan.objects.get_or_create(
            email=art_data['email'],
            defaults=art_data
        )
        artisan.specialties.set(specialties)
        
        if created:
            print(f"✅ Artisan créé : {artisan.name}")
        else:
            print(f"ℹ️  Artisan existant : {artisan.name}")
        created_artisans.append(artisan)
    
    return created_artisans

def create_products(categories, artisans):
    """Créer les produits"""
    print("\nCréation des produits...")
    
    products_data = [
        {
            'name': 'Collier en or filigrane',
            'slug': 'collier-or-filigrane',
            'description': 'Collier traditionnel en or 18 carats avec motifs filigrane, pièce unique',
            'price': '150000.00',
            'images': ['products/collier-or-filigrane-1.jpg', 'products/collier-or-filigrane-2.jpg'],
            'materials': 'Or 18 carats, filigrane traditionnel, fermoir en or',
            'made_time': '1-2 semaines',
            'available': True,
            'category': categories[0],  # Bijoux traditionnels
            'artisan': artisans[0]  # Mamadou Diallo
        },
        {
            'name': 'Boubou traditionnel',
            'slug': 'boubou-traditionnel',
            'description': 'Boubou en wax authentique, brodé à la main avec motifs traditionnels',
            'price': '45000.00',
            'images': ['products/boubou-wax-1.jpg', 'products/boubou-wax-2.jpg'],
            'materials': 'Tissu wax 100% coton, fil de coton, boutons traditionnels',
            'made_time': '1-2 semaines',
            'available': True,
            'category': categories[1],  # Textiles et tissus
            'artisan': artisans[1]  # Fatou Sall
        },
        {
            'name': 'Masque traditionnel',
            'slug': 'masque-traditionnel',
            'description': 'Masque sculpté en bois d\'acajou, représentant un esprit protecteur',
            'price': '75000.00',
            'images': ['products/masque-bois-1.jpg', 'products/masque-bois-2.jpg'],
            'materials': 'Bois d\'acajou, pigments naturels, vernis écologique',
            'made_time': '2-3 semaines',
            'available': True,
            'category': categories[3],  # Sculpture sur bois
            'artisan': artisans[2]  # Ousmane Ba
        }
    ]
    
    created_products = []
    for prod_data in products_data:
        product, created = Product.objects.get_or_create(
            slug=prod_data['slug'],
            defaults=prod_data
        )
        
        if created:
            print(f"✅ Produit créé : {product.name}")
        else:
            print(f"ℹ️  Produit existant : {product.name}")
        created_products.append(product)
    
    return created_products

def create_testimonials(products):
    """Créer les témoignages"""
    print("\nCréation des témoignages...")
    
    testimonials_data = [
        {
            'product': products[0],
            'author_name': 'Marie Dupont',
            'rating': 5,
            'content': 'Le collier en or filigrane est magnifique ! La qualité du travail est exceptionnelle. Je recommande vivement cet artisan.'
        },
        {
            'product': products[1],
            'author_name': 'Jean-Luc Martin',
            'rating': 4,
            'content': 'Le boubou traditionnel est parfait pour les cérémonies. Les finitions sont soignées et le tissu est de qualité.'
        },
        {
            'product': products[2],
            'author_name': 'Sophie Bernard',
            'rating': 5,
            'content': 'Le masque en bois est une œuvre d\'art ! Chaque détail est sculpté avec précision. Un vrai chef-d\'œuvre !'
        }
    ]
    
    for test_data in testimonials_data:
        testimonial, created = Testimonial.objects.get_or_create(
            product=test_data['product'],
            author_name=test_data['author_name'],
            defaults=test_data
        )
        
        if created:
            print(f"✅ Témoignage créé : {testimonial.author_name} pour {testimonial.product.name}")
        else:
            print(f"ℹ️  Témoignage existant : {testimonial.author_name} pour {testimonial.product.name}")

def main():
    """Fonction principale"""
    print("🚀 Création des données de démo pour Artisanat Sénégalais...\n")
    
    try:
        # Créer les catégories
        categories = create_categories()
        
        # Créer les artisans
        artisans = create_artisans(categories)
        
        # Créer les produits
        products = create_products(categories, artisans)
        
        # Créer les témoignages
        create_testimonials(products)
        
        print("\n🎉 Toutes les données ont été créées avec succès !")
        print(f"📊 Résumé : {len(categories)} catégories, {len(artisans)} artisans, {len(products)} produits")
        
    except Exception as e:
        print(f"\n❌ Erreur lors de la création des données : {e}")
        import traceback
        traceback.print_exc()

if __name__ == '__main__':
    main()
