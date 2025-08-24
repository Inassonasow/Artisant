from django.urls import path, include
from rest_framework.routers import DefaultRouter
from .views import CategoryViewSet, ArtisanViewSet, ProductViewSet, InquiryViewSet

app_name = 'api'

router = DefaultRouter()
router.register(r'categories', CategoryViewSet)
router.register(r'artisans', ArtisanViewSet)
router.register(r'products', ProductViewSet)
router.register(r'inquiries', InquiryViewSet)

urlpatterns = [
    path('', include(router.urls)),
]




