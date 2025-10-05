//
//  SampleData.swift
//  DankDealsCustomer
//
//  Created by Claude on 10/4/25.
//
//  Temporary sample data for development until Supabase is configured

import Foundation

func generateSampleProducts() -> [Product] {
    [
        Product(
            id: "1",
            name: "Blue Dream",
            description: "A sativa-dominant hybrid originating in California, Blue Dream delivers swift symptom relief without heavy sedative effects.",
            brand: "Premium Cannabis Co.",
            category: .flower,
            strainType: .hybrid,
            thcContent: 23.5,
            cbdContent: 0.5,
            basePrice: 45.00,
            images: ["https://images.unsplash.com/photo-1536939459926-301728717817?w=800"],
            rating: 4.8,
            reviewCount: 256,
            effects: [.happy, .relaxed, .euphoric],
            dominantTerpenes: ["Myrcene", "Pinene", "Caryophyllene"],
            variants: [
                ProductVariant(id: "1", size: "1g", price: 15.00, discountPercent: nil, stock: 10, isAvailable: true),
                ProductVariant(id: "2", size: "3.5g", price: 45.00, discountPercent: 10, stock: 5, isAvailable: true)
            ],
            dispensary: .sample,
            isAvailable: true,
            createdAt: Date(),
            updatedAt: Date()
        ),
        Product(
            id: "2",
            name: "Sunset Sherbet",
            description: "Indica-dominant hybrid known for its sweet, fruity flavor profile and relaxing effects.",
            brand: "Artisan Gardens",
            category: .flower,
            strainType: .indica,
            thcContent: 19.8,
            cbdContent: 0.3,
            basePrice: 50.00,
            images: ["https://images.unsplash.com/photo-1550452865-d3c0d52e8b8f?w=800"],
            rating: 4.7,
            reviewCount: 189,
            effects: [.relaxed, .sleepy, .happy],
            dominantTerpenes: ["Caryophyllene", "Limonene"],
            variants: [
                ProductVariant(id: "3", size: "1g", price: 18.00, discountPercent: nil, stock: 8, isAvailable: true),
                ProductVariant(id: "4", size: "3.5g", price: 50.00, discountPercent: nil, stock: 4, isAvailable: true)
            ],
            dispensary: .sample,
            isAvailable: true,
            createdAt: Date().addingTimeInterval(-86400),
            updatedAt: Date()
        ),
        Product(
            id: "3",
            name: "Sour Diesel",
            description: "Energizing sativa with diesel and citrus notes. Perfect for daytime use.",
            brand: "Green Valley",
            category: .flower,
            strainType: .sativa,
            thcContent: 22.0,
            cbdContent: 0.2,
            basePrice: 42.00,
            images: ["https://images.unsplash.com/photo-1605870445919-838d190e8e1b?w=800"],
            rating: 4.9,
            reviewCount: 342,
            effects: [.energetic, .focused, .uplifted],
            dominantTerpenes: ["Limonene", "Myrcene"],
            variants: [
                ProductVariant(id: "5", size: "1g", price: 14.00, discountPercent: nil, stock: 15, isAvailable: true),
                ProductVariant(id: "6", size: "3.5g", price: 42.00, discountPercent: 15, stock: 7, isAvailable: true)
            ],
            dispensary: .sample,
            isAvailable: true,
            createdAt: Date().addingTimeInterval(-172800),
            updatedAt: Date()
        ),
        Product(
            id: "4",
            name: "THC Gummies - Mixed Berry",
            description: "10mg THC per gummy. Delicious mixed berry flavor. 10 pieces per pack.",
            brand: "Edible Delights",
            category: .edibles,
            strainType: nil,
            thcContent: 10.0,
            cbdContent: 0.0,
            basePrice: 25.00,
            images: ["https://images.unsplash.com/photo-1582058091505-f87a2e55a40f?w=800"],
            rating: 4.6,
            reviewCount: 428,
            effects: [.relaxed, .happy, .sleepy],
            dominantTerpenes: nil,
            variants: [
                ProductVariant(id: "7", size: "10 pack", price: 25.00, discountPercent: nil, stock: 20, isAvailable: true),
                ProductVariant(id: "8", size: "20 pack", price: 45.00, discountPercent: 10, stock: 10, isAvailable: true)
            ],
            dispensary: .sample,
            isAvailable: true,
            createdAt: Date().addingTimeInterval(-259200),
            updatedAt: Date()
        ),
        Product(
            id: "5",
            name: "CBD:THC Vape Cartridge",
            description: "1:1 CBD:THC ratio for balanced effects. 500mg total cannabinoids.",
            brand: "Vape Masters",
            category: .vapes,
            strainType: .hybrid,
            thcContent: 50.0,
            cbdContent: 50.0,
            basePrice: 35.00,
            images: ["https://images.unsplash.com/photo-1527318985780-638c83a5e438?w=800"],
            rating: 4.5,
            reviewCount: 167,
            effects: [.relaxed, .focused, .uplifted],
            dominantTerpenes: ["Linalool", "Pinene"],
            variants: [
                ProductVariant(id: "9", size: "500mg", price: 35.00, discountPercent: nil, stock: 12, isAvailable: true),
                ProductVariant(id: "10", size: "1000mg", price: 60.00, discountPercent: 20, stock: 6, isAvailable: true)
            ],
            dispensary: .sample,
            isAvailable: true,
            createdAt: Date().addingTimeInterval(-345600),
            updatedAt: Date()
        ),
        Product(
            id: "6",
            name: "Live Resin - Gelato",
            description: "Premium live resin concentrate. Full-spectrum cannabinoids and terpenes preserved.",
            brand: "Extract Artists",
            category: .concentrates,
            strainType: .hybrid,
            thcContent: 82.5,
            cbdContent: 0.8,
            basePrice: 65.00,
            images: ["https://images.unsplash.com/photo-1587854692152-cbe660dbde88?w=800"],
            rating: 4.9,
            reviewCount: 94,
            effects: [.euphoric, .relaxed, .creative],
            dominantTerpenes: ["Limonene", "Caryophyllene", "Humulene"],
            variants: [
                ProductVariant(id: "11", size: "0.5g", price: 35.00, discountPercent: nil, stock: 8, isAvailable: true),
                ProductVariant(id: "12", size: "1g", price: 65.00, discountPercent: nil, stock: 4, isAvailable: true)
            ],
            dispensary: .sample,
            isAvailable: true,
            createdAt: Date().addingTimeInterval(-432000),
            updatedAt: Date()
        )
    ]
}
