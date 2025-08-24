// ===== ARTISANAT SÉNÉGALAIS AUTHENTIQUE =====

// Catégories d'artisanat traditionnel sénégalais
export const categoriesSenegal = [
    {
        id: 1,
        name: "Tisserands",
        nameWolof: "Raf",
        description: "Les tisserands traditionnels créent des pagnes, des boubous et des tissus colorés avec des motifs géométriques ancestraux.",
        descriptionWolof: "Raf yi ñu defar pagnes, boubous ak tissus yi gëm ci xel yi.",
        icon: "🧵",
        image: "assets/img/categories/tisserands.jpg",
        products: ["Pagnes", "Boubous", "Tissus traditionnels", "Voiles"],
        regions: ["Thiès", "Saint-Louis", "Kaolack", "Fatick"]
    },
    {
        id: 2,
        name: "Cordonniers",
        nameWolof: "Tëgg",
        description: "Les cordonniers fabriquent des sandales traditionnelles, des chaussures en cuir et des accessoires en cuir tanné.",
        descriptionWolof: "Tëgg yi ñu defar sandales traditionnelles, chaussures ci leather ak accessoires.",
        icon: "👞",
        image: "assets/img/categories/cordonniers.jpg",
        products: ["Sandales traditionnelles", "Chaussures en cuir", "Ceintures", "Portefeuilles"],
        regions: ["Dakar", "Thiès", "Saint-Louis", "Ziguinchor"]
    },
    {
        id: 3,
        name: "Charpentiers",
        nameWolof: "Tëgg",
        description: "Les charpentiers construisent des meubles traditionnels, des portes sculptées et des éléments architecturaux en bois précieux.",
        descriptionWolof: "Tëgg yi ñu defar meubles traditionnels, portes sculptées ak éléments architecturaux ci bois précieux.",
        icon: "🪑",
        image: "assets/img/categories/charpentiers.jpg",
        products: ["Meubles traditionnels", "Portes sculptées", "Fenêtres", "Escaliers"],
        regions: ["Casamance", "Thiès", "Saint-Louis", "Kaolack"]
    },
    {
        id: 4,
        name: "Vanniers",
        nameWolof: "Tëgg",
        description: "Les vanniers tressent des paniers, des chapeaux et des objets utilitaires avec des fibres naturelles locales.",
        descriptionWolof: "Tëgg yi ñu defar paniers, chapeaux ak objets utilitaires ci fibres naturelles.",
        icon: "🧺",
        image: "assets/img/categories/vanniers.jpg",
        products: ["Paniers traditionnels", "Chapeaux", "Corbeilles", "Objets décoratifs"],
        regions: ["Casamance", "Thiès", "Fatick", "Kaolack"]
    },
    {
        id: 5,
        name: "Bijoutiers",
        nameWolof: "Tëgg",
        description: "Les bijoutiers créent des parures en or, argent et bronze avec des techniques ancestrales transmises de génération en génération.",
        descriptionWolof: "Tëgg yi ñu defar parures ci or, argent ak bronze ak techniques ancestrales.",
        icon: "💍",
        image: "assets/img/categories/bijoutiers.jpg",
        products: ["Bagues traditionnelles", "Colliers", "Bracelets", "Boucles d'oreilles"],
        regions: ["Dakar", "Thiès", "Saint-Louis", "Kaolack"]
    },
    {
        id: 6,
        name: "Potiers",
        nameWolof: "Tëgg",
        description: "Les potiers façonnent des vases, des jarres et des objets utilitaires en terre cuite selon des méthodes traditionnelles.",
        descriptionWolof: "Tëgg yi ñu defar vases, jarres ak objets utilitaires ci terre cuite.",
        icon: "🏺",
        image: "assets/img/categories/potiers.jpg",
        products: ["Vases traditionnels", "Jarres", "Assiettes", "Objets décoratifs"],
        regions: ["Thiès", "Fatick", "Kaolack", "Saint-Louis"]
    },
    {
        id: 7,
        name: "Sculpteurs",
        nameWolof: "Tëgg",
        description: "Les sculpteurs créent des masques, des statuettes et des objets rituels en bois avec des motifs symboliques ancestraux.",
        descriptionWolof: "Tëgg yi ñu defar masques, statuettes ak objets rituels ci bois.",
        icon: "🗿",
        image: "assets/img/categories/sculpteurs.jpg",
        products: ["Masques traditionnels", "Statuettes", "Objets rituels", "Sculptures"],
        regions: ["Casamance", "Thiès", "Saint-Louis", "Kaolack"]
    }
];

// Artisans sénégalais authentiques
export const artisansSenegal = [
    {
        id: 1,
        name: "Mamadou Diallo",
        specialty: "Tisserand",
        specialtyWolof: "Raf",
        region: "Thiès",
        regionWolof: "Cees",
        description: "Maître tisserand depuis 35 ans, Mamadou perpétue la tradition du tissage des pagnes colorés avec des motifs géométriques ancestraux. Ses créations sont reconnues dans toute l'Afrique de l'Ouest.",
        descriptionWolof: "Raf bu gëm ci 35 ans, Mamadou dëfëndë tradition du tissage des pagnes colorés ak motifs géométriques. Sa créations ñu gëm ci Afrique de l'Ouest.",
        avatar: "assets/img/artisans/mamadou-diallo.jpg",
        experience: "35 ans",
        products: ["Pagnes traditionnels", "Boubous", "Tissus cérémoniels"],
        techniques: ["Tissage à la main", "Motifs géométriques", "Teinture naturelle"],
        awards: ["Médaille d'Or de l'Artisanat 2018", "Prix du Patrimoine Culturel 2020"],
        contact: {
            phone: "+221 77 123 45 67",
            email: "mamadou.diallo@artisanat.sn",
            address: "Quartier Artisanal, Thiès, Sénégal"
        }
    },
    {
        id: 2,
        name: "Fatou Sall",
        specialty: "Bijoutière",
        specialtyWolof: "Tëgg",
        region: "Saint-Louis",
        regionWolof: "Ndar",
        description: "Fatou est une bijoutière renommée qui crée des parures traditionnelles en or et argent. Elle maîtrise les techniques ancestrales de la bijouterie sénégalaise et crée des pièces uniques.",
        descriptionWolof: "Fatou bijoutière bu gëm yi ñu defar parures traditionnelles ci or ak argent. Mu gëm techniques ancestrales de bijouterie sénégalaise.",
        avatar: "assets/img/artisans/fatou-sall.jpg",
        experience: "28 ans",
        products: ["Bagues traditionnelles", "Colliers", "Bracelets", "Boucles d'oreilles"],
        techniques: ["Filigrane", "Repoussé", "Gravure traditionnelle"],
        awards: ["Prix de l'Excellence Artisanale 2019", "Médaille d'Argent du Patrimoine 2021"],
        contact: {
            phone: "+221 76 987 65 43",
            email: "fatou.sall@artisanat.sn",
            address: "Centre Artisanal, Saint-Louis, Sénégal"
        }
    },
    {
        id: 3,
        name: "Ibrahima Ndiaye",
        specialty: "Sculpteur",
        specialtyWolof: "Tëgg",
        region: "Casamance",
        regionWolof: "Kassamansa",
        description: "Ibrahima est un sculpteur traditionnel qui crée des masques et des statuettes rituels. Ses œuvres sont inspirées des traditions animistes de la Casamance et sont recherchées par les collectionneurs.",
        descriptionWolof: "Ibrahima sculpteur traditionnel bu defar masques ak statuettes rituels. Sa œuvres ñu gëm ci traditions animistes de Kassamansa.",
        avatar: "assets/img/artisans/ibrahima-ndiaye.jpg",
        experience: "42 ans",
        products: ["Masques traditionnels", "Statuettes rituelles", "Objets sacrés"],
        techniques: ["Sculpture sur bois", "Motifs symboliques", "Patine traditionnelle"],
        awards: ["Prix du Patrimoine Culturel 2017", "Médaille d'Or de l'Artisanat 2022"],
        contact: {
            phone: "+221 77 456 78 90",
            email: "ibrahima.ndiaye@artisanat.sn",
            address: "Village Traditionnel, Casamance, Sénégal"
        }
    }
];

// Produits d'artisanat sénégalais
export const produitsSenegal = [
    {
        id: 1,
        name: "Pagne Traditionnel Mandjak",
        nameWolof: "Pagne Mandjak",
        category: "Tisserands",
        artisan: "Mamadou Diallo",
        description: "Pagne traditionnel mandjak aux motifs géométriques complexes, tissé à la main avec des fils de coton teints naturellement. Chaque motif raconte une histoire ancestrale.",
        descriptionWolof: "Pagne traditionnel mandjak ak motifs géométriques complexes, ñu defar ci la main ak fils de coton teints naturellement.",
        price: 45000,
        currency: "FCFA",
        image: "assets/img/products/pagne-mandjak.jpg",
        images: [
            "assets/img/products/pagne-mandjak-1.jpg",
            "assets/img/products/pagne-mandjak-2.jpg",
            "assets/img/products/pagne-mandjak-3.jpg"
        ],
        materials: ["Coton 100%", "Teinture naturelle", "Tissage manuel"],
        dimensions: "2m x 1.2m",
        weight: "800g",
        origin: "Thiès, Sénégal",
        technique: "Tissage traditionnel à la main",
        history: "Le pagne mandjak est un tissu sacré utilisé lors des cérémonies importantes. Chaque famille a ses propres motifs transmis de génération en génération.",
        care: "Lavage à la main, séchage à l'ombre, repassage à basse température",
        availability: "En stock",
        rating: 4.9,
        reviews: 127
    },
    {
        id: 2,
        name: "Bague Traditionnelle en Or",
        nameWolof: "Bague Or",
        category: "Bijoutiers",
        artisan: "Fatou Sall",
        description: "Bague traditionnelle sénégalaise en or 18 carats, ornée de motifs géométriques ancestraux. Créée selon les techniques traditionnelles de la bijouterie sénégalaise.",
        descriptionWolof: "Bague traditionnelle sénégalaise ci or 18 carats, ak motifs géométriques ancestraux. Ñu defar ak techniques traditionnelles.",
        price: 125000,
        currency: "FCFA",
        image: "assets/img/products/bague-or.jpg",
        images: [
            "assets/img/products/bague-or-1.jpg",
            "assets/img/products/bague-or-2.jpg",
            "assets/img/products/bague-or-3.jpg"
        ],
        materials: ["Or 18 carats", "Technique filigrane", "Gravure manuelle"],
        dimensions: "Taille 18",
        weight: "12g",
        origin: "Saint-Louis, Sénégal",
        technique: "Filigrane et gravure traditionnelle",
        history: "Cette bague suit le style traditionnel des bijoux sénégalais, portés lors des cérémonies de mariage et des événements importants.",
        care: "Nettoyage doux avec un chiffon, éviter les produits chimiques",
        availability: "En stock",
        rating: 4.8,
        reviews: 89
    },
    {
        id: 3,
        name: "Masque Traditionnel Diola",
        nameWolof: "Masque Diola",
        category: "Sculpteurs",
        artisan: "Ibrahima Ndiaye",
        description: "Masque traditionnel diola sculpté dans du bois sacré, utilisé lors des cérémonies d'initiation. Chaque détail est porteur de signification spirituelle.",
        descriptionWolof: "Masque traditionnel diola ñu defar ci bois sacré, ñu jëfandikoo ci cérémonies d'initiation. Chaque détail am na signification spirituelle.",
        price: 85000,
        currency: "FCFA",
        image: "assets/img/products/masque-diola.jpg",
        images: [
            "assets/img/products/masque-diola-1.jpg",
            "assets/img/products/masque-diola-2.jpg",
            "assets/img/products/masque-diola-3.jpg"
        ],
        materials: ["Bois sacré", "Pigments naturels", "Fibres végétales"],
        dimensions: "45cm x 25cm",
        weight: "1.2kg",
        origin: "Casamance, Sénégal",
        technique: "Sculpture traditionnelle sur bois",
        history: "Ce masque est utilisé lors des cérémonies d'initiation des jeunes hommes dans la communauté diola. Il représente les esprits ancestraux.",
        care: "Exposition à l'ombre, éviter l'humidité, nettoyage doux",
        availability: "En stock",
        rating: 4.9,
        reviews: 156
    }
];

// Témoignages clients
export const temoignagesSenegal = [
    {
        id: 1,
        clientName: "Aissatou Diop",
        clientOrigin: "Dakar, Sénégal",
        product: "Pagne Traditionnel Mandjak",
        rating: 5,
        comment: "Ce pagne est magnifique ! La qualité du tissage est exceptionnelle et les motifs sont d'une beauté rare. Mamadou est un véritable artiste qui perpétue notre patrimoine culturel.",
        commentWolof: "Pagne bi dafa rafet ! Qualité du tissage dafa gëm ak motifs yi dafa rafet. Mamadou artiste bu gëm yi dëfëndë patrimoine culturel.",
        date: "2024-08-15"
    },
    {
        id: 2,
        clientName: "Pierre Dubois",
        clientOrigin: "Paris, France",
        product: "Bague Traditionnelle en Or",
        rating: 5,
        comment: "J'ai offert cette bague à ma femme pour nos 20 ans de mariage. Elle est ravie ! Le travail de Fatou est d'une finesse remarquable. Un vrai trésor de l'artisanat sénégalais.",
        commentWolof: "Dama maye bague bi ci jigéen bi ci 20 ans de mariage. Mu dafa bëgg ! Liggéey bi Fatou dafa gëm. Trésor bu gëm de l'artisanat sénégalais.",
        date: "2024-08-10"
    },
    {
        id: 3,
        clientName: "Mariama Ba",
        clientOrigin: "Thiès, Sénégal",
        product: "Masque Traditionnel Diola",
        rating: 5,
        comment: "Ce masque est une œuvre d'art exceptionnelle. Ibrahima a su capturer l'essence spirituelle de notre culture. Il trône fièrement dans notre salon et suscite l'admiration de tous nos visiteurs.",
        commentWolof: "Masque bi œuvre d'art bu gëm. Ibrahima mu gëm essence spirituelle de culture bi. Mu trône fièrement ci salon bi ak suscite admiration de tous.",
        date: "2024-08-08"
    }
];

// Informations culturelles sur le Sénégal
export const cultureSenegal = {
    regions: [
        {
            name: "Dakar",
            nameWolof: "Ndakaaru",
            description: "Capitale du Sénégal, Dakar est un centre culturel et artisanal majeur où se côtoient tradition et modernité.",
            artisanat: ["Bijouterie", "Tissage", "Sculpture", "Cordonnerie"]
        },
        {
            name: "Thiès",
            nameWolof: "Cees",
            description: "Ville historique réputée pour ses tisserands traditionnels et ses artisans du textile.",
            artisanat: ["Tissage traditionnel", "Poterie", "Vannerie", "Sculpture"]
        },
        {
            name: "Saint-Louis",
            nameWolof: "Ndar",
            description: "Ancienne capitale de l'AOF, Saint-Louis abrite des artisans bijoutiers renommés et des traditions séculaires.",
            artisanat: ["Bijouterie", "Tissage", "Poterie", "Cordonnerie"]
        },
        {
            name: "Casamance",
            nameWolof: "Kassamansa",
            description: "Région du sud réputée pour ses sculpteurs traditionnels et ses masques rituels.",
            artisanat: ["Sculpture", "Vannerie", "Poterie", "Tissage"]
        }
    ],
    traditions: [
        "L'artisanat sénégalais est transmis de génération en génération",
        "Chaque région a ses spécialités et ses techniques uniques",
        "Les motifs et symboles ont des significations spirituelles profondes",
        "L'artisanat est lié aux cérémonies et rituels traditionnels"
    ],
    valeurs: [
        "Respect des traditions ancestrales",
        "Qualité artisanale exceptionnelle",
        "Préservation du patrimoine culturel",
        "Transmission des savoir-faire"
    ]
};
