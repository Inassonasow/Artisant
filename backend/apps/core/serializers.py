from rest_framework import serializers
from .models import Category, Artisan, Product, Testimonial, Inquiry


class CategorySerializer(serializers.ModelSerializer):
    """Sérialiseur pour les catégories"""
    class Meta:
        model = Category
        fields = ['id', 'name', 'slug', 'description', 'created_at']


class ArtisanSerializer(serializers.ModelSerializer):
    """Sérialiseur pour les artisans"""
    region_display = serializers.CharField(source='get_region_display', read_only=True)
    specialties = CategorySerializer(many=True, read_only=True)
    
    class Meta:
        model = Artisan
        fields = [
            'id', 'name', 'email', 'phone', 'bio', 'region', 
            'region_display', 'latitude', 'longitude', 'social_links', 
            'specialties', 'created_at'
        ]


class TestimonialSerializer(serializers.ModelSerializer):
    """Sérialiseur pour les témoignages"""
    class Meta:
        model = Testimonial
        fields = ['id', 'author_name', 'rating', 'content', 'created_at']


class ProductListSerializer(serializers.ModelSerializer):
    """Sérialiseur pour la liste des produits"""
    category = CategorySerializer(read_only=True)
    artisan = serializers.StringRelatedField()
    average_rating = serializers.FloatField(read_only=True)
    
    class Meta:
        model = Product
        fields = [
            'id', 'name', 'slug', 'price', 'images', 'available', 
            'category', 'artisan', 'average_rating', 'created_at'
        ]


class ProductDetailSerializer(serializers.ModelSerializer):
    """Sérialiseur détaillé pour un produit"""
    category = CategorySerializer(read_only=True)
    artisan = ArtisanSerializer(read_only=True)
    testimonials = TestimonialSerializer(many=True, read_only=True)
    average_rating = serializers.FloatField(read_only=True)
    
    class Meta:
        model = Product
        fields = [
            'id', 'name', 'slug', 'description', 'price', 'images', 
            'materials', 'made_time', 'available', 'category', 'artisan',
            'testimonials', 'average_rating', 'created_at'
        ]


class InquirySerializer(serializers.ModelSerializer):
    """Sérialiseur pour les demandes de contact"""
    product_name = serializers.CharField(source='product.name', read_only=True)
    
    class Meta:
        model = Inquiry
        fields = [
            'id', 'product', 'product_name', 'name', 'email', 'phone', 
            'message', 'status', 'created_at'
        ]
        read_only_fields = ['status', 'created_at']


class TestimonialCreateSerializer(serializers.ModelSerializer):
    """Sérialiseur pour créer un témoignage"""
    class Meta:
        model = Testimonial
        fields = ['author_name', 'rating', 'content']
    
    def validate_rating(self, value):
        """Validation de la note"""
        if value < 1 or value > 5:
            raise serializers.ValidationError("La note doit être comprise entre 1 et 5")
        return value




