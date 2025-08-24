from django.contrib import admin
from .models import Category, Artisan, Product, Testimonial, Inquiry


@admin.register(Category)
class CategoryAdmin(admin.ModelAdmin):
    list_display = ['name', 'slug', 'created_at']
    list_filter = ['created_at']
    search_fields = ['name', 'description']
    prepopulated_fields = {'slug': ('name',)}


@admin.register(Artisan)
class ArtisanAdmin(admin.ModelAdmin):
    list_display = ['name', 'region', 'email', 'phone', 'created_at']
    list_filter = ['region', 'created_at']
    search_fields = ['name', 'email', 'bio']
    filter_horizontal = ['specialties']
    readonly_fields = ['created_at']


@admin.register(Product)
class ProductAdmin(admin.ModelAdmin):
    list_display = ['name', 'category', 'artisan', 'price', 'available', 'created_at']
    list_filter = ['category', 'available', 'created_at']
    search_fields = ['name', 'description', 'materials']
    list_editable = ['available']
    prepopulated_fields = {'slug': ('name',)}
    readonly_fields = ['created_at']


@admin.register(Testimonial)
class TestimonialAdmin(admin.ModelAdmin):
    list_display = ['author_name', 'product', 'rating', 'created_at']
    list_filter = ['rating', 'created_at']
    search_fields = ['author_name', 'content', 'product__name']
    readonly_fields = ['created_at']


@admin.register(Inquiry)
class InquiryAdmin(admin.ModelAdmin):
    list_display = ['name', 'email', 'product', 'status', 'created_at']
    list_filter = ['status', 'created_at']
    search_fields = ['name', 'email', 'message']
    readonly_fields = ['created_at']
    list_editable = ['status']




