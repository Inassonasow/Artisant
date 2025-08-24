from rest_framework import viewsets, status, filters
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.permissions import AllowAny
# from django_filters.rest_framework import DjangoFilterBackend  # Temporairement commenté
from .models import Category, Artisan, Product, Testimonial, Inquiry
from .serializers import (
    CategorySerializer, ArtisanSerializer, ProductListSerializer,
    ProductDetailSerializer, TestimonialSerializer, InquirySerializer,
    TestimonialCreateSerializer
)
# from .filters import ProductFilter  # Temporairement commenté


class CategoryViewSet(viewsets.ReadOnlyModelViewSet):
    """API pour les catégories"""
    queryset = Category.objects.all()
    serializer_class = CategorySerializer
    permission_classes = [AllowAny]
    lookup_field = 'pk'


class ArtisanViewSet(viewsets.ReadOnlyModelViewSet):
    """API pour les artisans"""
    queryset = Artisan.objects.all()
    serializer_class = ArtisanSerializer
    permission_classes = [AllowAny]
    lookup_field = 'pk'
    
    @action(detail=True, methods=['get'])
    def products(self, request, pk=None):
        """Récupérer les produits d'un artisan"""
        artisan = self.get_object()
        products = artisan.products.all()
        serializer = ProductListSerializer(products, many=True)
        return Response(serializer.data)


class ProductViewSet(viewsets.ReadOnlyModelViewSet):
    """API pour les produits"""
    queryset = Product.objects.all()
    permission_classes = [AllowAny]
    filter_backends = [filters.SearchFilter, filters.OrderingFilter]  # DjangoFilterBackend temporairement retiré
    # filterset_class = ProductFilter  # Temporairement commenté
    search_fields = ['name', 'description', 'materials']
    ordering_fields = ['price', 'created_at', 'name']
    ordering = ['-created_at']
    lookup_field = 'pk'
    
    def get_serializer_class(self):
        """Choisir le bon sérialiseur selon l'action"""
        if self.action == 'retrieve':
            return ProductDetailSerializer
        return ProductListSerializer
    
    @action(detail=True, methods=['get'])
    def testimonials(self, request, pk=None):
        """Récupérer les témoignages d'un produit"""
        product = self.get_object()
        testimonials = product.testimonials.all()
        serializer = TestimonialSerializer(testimonials, many=True)
        return Response(serializer.data)
    
    @action(detail=True, methods=['post'])
    def add_testimonial(self, request, pk=None):
        """Ajouter un témoignage à un produit"""
        product = self.get_object()
        serializer = TestimonialCreateSerializer(data=request.data)
        
        if serializer.is_valid():
            testimonial = serializer.save(product=product)
            return Response(
                TestimonialSerializer(testimonial).data,
                status=status.HTTP_201_CREATED
            )
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)


class InquiryViewSet(viewsets.ModelViewSet):
    """API pour les demandes de contact"""
    queryset = Inquiry.objects.all()
    serializer_class = InquirySerializer
    permission_classes = [AllowAny]
    http_method_names = ['post', 'get']  # Seulement POST et GET
    
    def create(self, request, *args, **kwargs):
        """Créer une nouvelle demande"""
        serializer = self.get_serializer(data=request.data)
        if serializer.is_valid():
            inquiry = serializer.save()
            return Response(
                InquirySerializer(inquiry).data,
                status=status.HTTP_201_CREATED
            )
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)




