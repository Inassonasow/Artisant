import django_filters
from .models import Product
from django.db import models


class ProductFilter(django_filters.FilterSet):
    """Filtres pour les produits"""
    q = django_filters.CharFilter(method='search_filter', label='Recherche')
    category = django_filters.NumberFilter(field_name='category__id', label='Catégorie')
    price_min = django_filters.NumberFilter(field_name='price', lookup_expr='gte', label='Prix minimum')
    price_max = django_filters.NumberFilter(field_name='price', lookup_expr='lte', label='Prix maximum')
    artisan = django_filters.NumberFilter(field_name='artisan__id', label='Artisan')
    available = django_filters.BooleanFilter(field_name='available', label='Disponible')
    
    class Meta:
        model = Product
        fields = ['category', 'artisan', 'available']
    
    def search_filter(self, queryset, name, value):
        """Filtre de recherche sur le nom et la description"""
        if value:
            return queryset.filter(
                models.Q(name__icontains=value) |
                models.Q(description__icontains=value) |
                models.Q(materials__icontains=value)
            )
        return queryset




