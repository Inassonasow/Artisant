from django.db import models
from django.urls import reverse
from django.utils.text import slugify
from django.core.validators import MinValueValidator, MaxValueValidator
from decimal import Decimal


class Category(models.Model):
    """Catégorie de produits artisanaux"""
    name = models.CharField(max_length=100, verbose_name="Nom")
    slug = models.SlugField(max_length=100, unique=True, verbose_name="Slug")
    description = models.TextField(blank=True, verbose_name="Description")
    # image = models.ImageField(upload_to='categories/', blank=True, null=True, verbose_name="Image")  # Temporairement commenté
    created_at = models.DateTimeField(auto_now_add=True, verbose_name="Date de création")
    
    class Meta:
        verbose_name = "Catégorie"
        verbose_name_plural = "Catégories"
        ordering = ['name']
    
    def __str__(self):
        return self.name
    
    def save(self, *args, **kwargs):
        if not self.slug:
            self.slug = slugify(self.name)
        super().save(*args, **kwargs)
    
    def get_absolute_url(self):
        return reverse('api:category-detail', kwargs={'pk': self.pk})


class Artisan(models.Model):
    """Artisan sénégalais"""
    REGIONS = [
        ('DAKAR', 'Dakar'),
        ('THIES', 'Thiès'),
        ('SAINT_LOUIS', 'Saint-Louis'),
        ('LOUGA', 'Louga'),
        ('FATICK', 'Fatick'),
        ('KAOLACK', 'Kaolack'),
        ('TAMBACOUNDA', 'Tambacounda'),
        ('KOLDA', 'Kolda'),
        ('ZIGUINCHOR', 'Ziguinchor'),
        ('KEDOUGOU', 'Kédougou'),
        ('MATAM', 'Matam'),
        ('KAFFRINE', 'Kaffrine'),
    ]
    
    name = models.CharField(max_length=200, verbose_name="Nom complet")
    email = models.EmailField(verbose_name="Email")
    phone = models.CharField(max_length=20, blank=True, verbose_name="Téléphone")
    bio = models.TextField(verbose_name="Biographie")
    # avatar = models.ImageField(upload_to='artisans/', blank=True, null=True, verbose_name="Photo de profil")  # Temporairement commenté
    region = models.CharField(max_length=20, choices=REGIONS, verbose_name="Région")
    latitude = models.DecimalField(max_digits=9, decimal_places=6, blank=True, null=True, verbose_name="Latitude")
    longitude = models.DecimalField(max_digits=9, decimal_places=6, blank=True, null=True, verbose_name="Longitude")
    social_links = models.JSONField(default=dict, blank=True, verbose_name="Liens réseaux sociaux")
    specialties = models.ManyToManyField(Category, blank=True, verbose_name="Spécialités")
    created_at = models.DateTimeField(auto_now_add=True, verbose_name="Date de création")
    
    class Meta:
        verbose_name = "Artisan"
        verbose_name_plural = "Artisans"
        ordering = ['name']
    
    def __str__(self):
        return self.name
    
    def get_absolute_url(self):
        return reverse('api:artisan-detail', kwargs={'pk': self.pk})


class Product(models.Model):
    """Produit artisanal"""
    name = models.CharField(max_length=200, verbose_name="Nom")
    slug = models.SlugField(max_length=200, unique=True, verbose_name="Slug")
    description = models.TextField(verbose_name="Description")
    price = models.DecimalField(max_digits=10, decimal_places=2, verbose_name="Prix (FCFA)")
    images = models.JSONField(default=list, verbose_name="Images")
    materials = models.TextField(verbose_name="Matériaux utilisés")
    made_time = models.CharField(max_length=100, verbose_name="Temps de fabrication")
    available = models.BooleanField(default=True, verbose_name="Disponible")
    category = models.ForeignKey(Category, on_delete=models.CASCADE, related_name='products', verbose_name="Catégorie")
    artisan = models.ForeignKey(Artisan, on_delete=models.CASCADE, related_name='products', verbose_name="Artisan")
    created_at = models.DateTimeField(auto_now_add=True, verbose_name="Date de création")
    
    class Meta:
        verbose_name = "Produit"
        verbose_name_plural = "Produits"
        ordering = ['-created_at']
    
    def __str__(self):
        return self.name
    
    def save(self, *args, **kwargs):
        if not self.slug:
            self.slug = slugify(self.name)
        super().save(*args, **kwargs)
    
    def get_absolute_url(self):
        return reverse('api:product-detail', kwargs={'pk': self.pk})
    
    @property
    def average_rating(self):
        """Note moyenne des témoignages"""
        testimonials = self.testimonials.all()
        if testimonials:
            return sum(t.rating for t in testimonials) / len(testimonials)
        return 0


class Testimonial(models.Model):
    """Témoignage/avis sur un produit"""
    product = models.ForeignKey(Product, on_delete=models.CASCADE, related_name='testimonials', verbose_name="Produit")
    author_name = models.CharField(max_length=100, verbose_name="Nom de l'auteur")
    rating = models.IntegerField(
        validators=[MinValueValidator(1), MaxValueValidator(5)],
        verbose_name="Note (1-5)"
    )
    content = models.TextField(verbose_name="Contenu")
    created_at = models.DateTimeField(auto_now_add=True, verbose_name="Date de création")
    
    class Meta:
        verbose_name = "Témoignage"
        verbose_name_plural = "Témoignages"
        ordering = ['-created_at']
    
    def __str__(self):
        return f"{self.author_name} - {self.product.name} ({self.rating}/5)"


class Inquiry(models.Model):
    """Demande de contact/commande"""
    STATUS_CHOICES = [
        ('NEW', 'Nouvelle'),
        ('SEEN', 'Vue'),
        ('ANSWERED', 'Répondue'),
    ]
    
    product = models.ForeignKey(Product, on_delete=models.SET_NULL, null=True, blank=True, related_name='inquiries', verbose_name="Produit concerné")
    name = models.CharField(max_length=100, verbose_name="Nom complet")
    email = models.EmailField(verbose_name="Email")
    phone = models.CharField(max_length=20, blank=True, verbose_name="Téléphone")
    message = models.TextField(verbose_name="Message")
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default='NEW', verbose_name="Statut")
    created_at = models.DateTimeField(auto_now_add=True, verbose_name="Date de création")
    
    class Meta:
        verbose_name = "Demande"
        verbose_name_plural = "Demandes"
        ordering = ['-created_at']
    
    def __str__(self):
        return f"{self.name} - {self.created_at.strftime('%d/%m/%Y')}"




