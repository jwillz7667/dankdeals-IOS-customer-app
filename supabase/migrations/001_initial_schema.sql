-- DankDeals Customer App - Initial Database Schema
-- Created: 2025-10-05
-- Description: Complete database schema for cannabis delivery platform

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "postgis";

-- ============================================================================
-- ENUMS
-- ============================================================================

CREATE TYPE user_role AS ENUM ('customer', 'courier', 'vendor', 'admin');
CREATE TYPE order_status AS ENUM (
    'pending',
    'confirmed',
    'preparing',
    'ready_for_pickup',
    'picked_up',
    'in_transit',
    'nearby',
    'arrived',
    'delivered',
    'cancelled'
);
CREATE TYPE payment_type AS ENUM ('card', 'cash', 'apple_pay');
CREATE TYPE card_brand AS ENUM ('visa', 'mastercard', 'amex', 'discover', 'unknown');
CREATE TYPE product_category AS ENUM (
    'flower',
    'edibles',
    'vapes',
    'concentrates',
    'prerolls',
    'topicals',
    'tinctures',
    'accessories'
);
CREATE TYPE strain_type AS ENUM ('sativa', 'indica', 'hybrid');

-- ============================================================================
-- PROFILES TABLE (extends auth.users)
-- ============================================================================

CREATE TABLE public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email TEXT NOT NULL,
    full_name TEXT,
    phone TEXT,
    date_of_birth DATE,
    avatar_url TEXT,
    role user_role NOT NULL DEFAULT 'customer',

    -- Verification
    is_verified BOOLEAN NOT NULL DEFAULT FALSE,
    id_verification_status TEXT DEFAULT 'pending', -- pending, verified, rejected
    id_verification_data JSONB,

    -- Preferences
    notification_preferences JSONB DEFAULT '{"email": true, "push": true, "sms": false}'::jsonb,

    -- Metadata
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    last_login_at TIMESTAMPTZ,

    CONSTRAINT email_format CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
    CONSTRAINT age_requirement CHECK (date_of_birth IS NULL OR date_of_birth <= CURRENT_DATE - INTERVAL '21 years')
);

-- ============================================================================
-- ADDRESSES TABLE
-- ============================================================================

CREATE TABLE public.addresses (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,

    -- Address details
    street TEXT NOT NULL,
    apartment_number TEXT,
    city TEXT NOT NULL,
    state TEXT NOT NULL,
    zip_code TEXT NOT NULL,

    -- Geolocation
    latitude DECIMAL(10, 8) NOT NULL,
    longitude DECIMAL(11, 8) NOT NULL,
    location GEOGRAPHY(POINT, 4326),

    -- Delivery instructions
    delivery_instructions TEXT,

    -- Metadata
    is_default BOOLEAN NOT NULL DEFAULT FALSE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT valid_coordinates CHECK (
        latitude BETWEEN -90 AND 90 AND
        longitude BETWEEN -180 AND 180
    )
);

-- Create spatial index for geoqueries
CREATE INDEX idx_addresses_location ON public.addresses USING GIST(location);
CREATE INDEX idx_addresses_user_id ON public.addresses(user_id);

-- ============================================================================
-- PAYMENT METHODS TABLE
-- ============================================================================

CREATE TABLE public.payment_methods (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,

    -- Payment details
    type payment_type NOT NULL,
    last4 TEXT,
    card_brand card_brand,
    expiry_month INTEGER,
    expiry_year INTEGER,

    -- Tokenization (never store actual card numbers)
    stripe_payment_method_id TEXT,

    -- Metadata
    is_default BOOLEAN NOT NULL DEFAULT FALSE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT valid_expiry CHECK (
        (type != 'card') OR
        (expiry_month BETWEEN 1 AND 12 AND expiry_year >= EXTRACT(YEAR FROM CURRENT_DATE))
    )
);

CREATE INDEX idx_payment_methods_user_id ON public.payment_methods(user_id);

-- ============================================================================
-- DISPENSARIES TABLE
-- ============================================================================

CREATE TABLE public.dispensaries (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    -- Basic info
    name TEXT NOT NULL,
    description TEXT,
    logo_url TEXT,
    cover_image_url TEXT,

    -- Contact
    phone TEXT,
    email TEXT,
    website TEXT,

    -- Address
    street TEXT NOT NULL,
    city TEXT NOT NULL,
    state TEXT NOT NULL,
    zip_code TEXT NOT NULL,
    latitude DECIMAL(10, 8) NOT NULL,
    longitude DECIMAL(11, 8) NOT NULL,
    location GEOGRAPHY(POINT, 4326),

    -- Business hours
    hours JSONB, -- {"monday": {"open": "09:00", "close": "21:00"}, ...}

    -- Delivery settings
    delivery_radius_km DECIMAL(5, 2) DEFAULT 25.0,
    min_order_amount DECIMAL(10, 2) DEFAULT 0,
    delivery_fee DECIMAL(10, 2) DEFAULT 5.99,

    -- Ratings
    rating DECIMAL(3, 2) DEFAULT 0,
    review_count INTEGER DEFAULT 0,

    -- Status
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    is_verified BOOLEAN NOT NULL DEFAULT FALSE,

    -- Metadata
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_dispensaries_location ON public.dispensaries USING GIST(location);
CREATE INDEX idx_dispensaries_active ON public.dispensaries(is_active) WHERE is_active = TRUE;

-- ============================================================================
-- PRODUCTS TABLE
-- ============================================================================

CREATE TABLE public.products (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    dispensary_id UUID NOT NULL REFERENCES public.dispensaries(id) ON DELETE CASCADE,

    -- Basic info
    name TEXT NOT NULL,
    description TEXT,
    category product_category NOT NULL,
    brand TEXT,

    -- Cannabis specifics
    strain_type strain_type,
    thc_percentage DECIMAL(5, 2),
    cbd_percentage DECIMAL(5, 2),
    terpenes TEXT[], -- Array of terpene names
    effects TEXT[], -- happy, relaxed, energetic, etc.

    -- Media
    images TEXT[] NOT NULL DEFAULT '{}',

    -- Pricing (default variant pricing, individual variants can override)
    base_price DECIMAL(10, 2) NOT NULL,

    -- Ratings
    rating DECIMAL(3, 2) DEFAULT 0,
    review_count INTEGER DEFAULT 0,

    -- Stock & availability
    is_available BOOLEAN NOT NULL DEFAULT TRUE,
    is_featured BOOLEAN NOT NULL DEFAULT FALSE,

    -- SEO
    slug TEXT UNIQUE,

    -- Metadata
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT valid_thc CHECK (thc_percentage IS NULL OR thc_percentage BETWEEN 0 AND 100),
    CONSTRAINT valid_cbd CHECK (cbd_percentage IS NULL OR cbd_percentage BETWEEN 0 AND 100)
);

CREATE INDEX idx_products_dispensary_id ON public.products(dispensary_id);
CREATE INDEX idx_products_category ON public.products(category);
CREATE INDEX idx_products_featured ON public.products(is_featured) WHERE is_featured = TRUE;
CREATE INDEX idx_products_available ON public.products(is_available) WHERE is_available = TRUE;
CREATE INDEX idx_products_name_trgm ON public.products USING GIN(name gin_trgm_ops);

-- Full-text search index
CREATE INDEX idx_products_search ON public.products USING GIN(
    to_tsvector('english', coalesce(name, '') || ' ' || coalesce(description, ''))
);

-- ============================================================================
-- PRODUCT VARIANTS TABLE
-- ============================================================================

CREATE TABLE public.product_variants (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    product_id UUID NOT NULL REFERENCES public.products(id) ON DELETE CASCADE,

    -- Variant details
    size TEXT NOT NULL, -- 1g, 3.5g, 7g, 14g, 28g, etc.
    price DECIMAL(10, 2) NOT NULL,
    stock_quantity INTEGER NOT NULL DEFAULT 0,

    -- Discounts
    discount_percentage DECIMAL(5, 2) DEFAULT 0,
    discount_price DECIMAL(10, 2),

    -- Availability
    is_available BOOLEAN NOT NULL DEFAULT TRUE,

    -- Metadata
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT positive_price CHECK (price > 0),
    CONSTRAINT valid_discount CHECK (discount_percentage BETWEEN 0 AND 100),
    CONSTRAINT positive_stock CHECK (stock_quantity >= 0)
);

CREATE INDEX idx_product_variants_product_id ON public.product_variants(product_id);
CREATE UNIQUE INDEX idx_product_variants_unique ON public.product_variants(product_id, size);

-- ============================================================================
-- CART ITEMS TABLE
-- ============================================================================

CREATE TABLE public.cart_items (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    product_id UUID NOT NULL REFERENCES public.products(id) ON DELETE CASCADE,
    variant_id UUID NOT NULL REFERENCES public.product_variants(id) ON DELETE CASCADE,

    quantity INTEGER NOT NULL DEFAULT 1,

    -- Metadata
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT positive_quantity CHECK (quantity > 0),
    UNIQUE(user_id, product_id, variant_id)
);

CREATE INDEX idx_cart_items_user_id ON public.cart_items(user_id);

-- ============================================================================
-- ORDERS TABLE
-- ============================================================================

CREATE TABLE public.orders (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_number TEXT NOT NULL UNIQUE,

    -- Relationships
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
    dispensary_id UUID NOT NULL REFERENCES public.dispensaries(id) ON DELETE RESTRICT,
    courier_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,

    -- Order status
    status order_status NOT NULL DEFAULT 'pending',

    -- Delivery details
    delivery_address_id UUID NOT NULL REFERENCES public.addresses(id),
    delivery_time_slot TIMESTAMPTZ, -- For scheduled deliveries
    estimated_delivery TIMESTAMPTZ NOT NULL,
    actual_delivery TIMESTAMPTZ,

    -- Payment
    payment_method_id UUID REFERENCES public.payment_methods(id),
    payment_status TEXT DEFAULT 'pending', -- pending, completed, failed, refunded

    -- Pricing
    subtotal DECIMAL(10, 2) NOT NULL,
    delivery_fee DECIMAL(10, 2) NOT NULL DEFAULT 5.99,
    tax DECIMAL(10, 2) NOT NULL,
    total DECIMAL(10, 2) NOT NULL,

    -- Special instructions
    delivery_instructions TEXT,

    -- Ratings & reviews
    rating INTEGER,
    review TEXT,
    reviewed_at TIMESTAMPTZ,

    -- Metadata
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT valid_rating CHECK (rating IS NULL OR rating BETWEEN 1 AND 5),
    CONSTRAINT positive_amounts CHECK (
        subtotal >= 0 AND
        delivery_fee >= 0 AND
        tax >= 0 AND
        total >= 0
    )
);

CREATE INDEX idx_orders_user_id ON public.orders(user_id);
CREATE INDEX idx_orders_courier_id ON public.orders(courier_id);
CREATE INDEX idx_orders_status ON public.orders(status);
CREATE INDEX idx_orders_created_at ON public.orders(created_at DESC);

-- Generate order number function
CREATE OR REPLACE FUNCTION generate_order_number()
RETURNS TEXT AS $$
DECLARE
    chars TEXT := 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    result TEXT := 'DD';
    i INTEGER;
BEGIN
    FOR i IN 1..6 LOOP
        result := result || substr(chars, floor(random() * length(chars) + 1)::integer, 1);
    END LOOP;
    RETURN result;
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- ORDER ITEMS TABLE
-- ============================================================================

CREATE TABLE public.order_items (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_id UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
    product_id UUID NOT NULL REFERENCES public.products(id) ON DELETE RESTRICT,
    variant_id UUID NOT NULL REFERENCES public.product_variants(id) ON DELETE RESTRICT,

    -- Snapshot of product details at time of order
    product_name TEXT NOT NULL,
    product_image TEXT,
    variant_size TEXT NOT NULL,

    -- Pricing
    quantity INTEGER NOT NULL,
    price DECIMAL(10, 2) NOT NULL,
    total DECIMAL(10, 2) NOT NULL,

    -- Metadata
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT positive_quantity CHECK (quantity > 0),
    CONSTRAINT positive_price CHECK (price >= 0)
);

CREATE INDEX idx_order_items_order_id ON public.order_items(order_id);

-- ============================================================================
-- ORDER STATUS HISTORY TABLE
-- ============================================================================

CREATE TABLE public.order_status_history (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_id UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,

    status order_status NOT NULL,
    message TEXT,

    -- Location tracking
    latitude DECIMAL(10, 8),
    longitude DECIMAL(11, 8),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_order_status_history_order_id ON public.order_status_history(order_id);
CREATE INDEX idx_order_status_history_created_at ON public.order_status_history(created_at DESC);

-- ============================================================================
-- COURIER LOCATIONS TABLE (for real-time tracking)
-- ============================================================================

CREATE TABLE public.courier_locations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    courier_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    order_id UUID REFERENCES public.orders(id) ON DELETE CASCADE,

    -- Location
    latitude DECIMAL(10, 8) NOT NULL,
    longitude DECIMAL(11, 8) NOT NULL,
    location GEOGRAPHY(POINT, 4326),
    heading DECIMAL(5, 2), -- 0-360 degrees

    -- Speed
    speed_kmh DECIMAL(5, 2),

    timestamp TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT valid_heading CHECK (heading IS NULL OR heading BETWEEN 0 AND 360)
);

CREATE INDEX idx_courier_locations_courier_id ON public.courier_locations(courier_id);
CREATE INDEX idx_courier_locations_order_id ON public.courier_locations(order_id);
CREATE INDEX idx_courier_locations_timestamp ON public.courier_locations(timestamp DESC);

-- ============================================================================
-- REVIEWS TABLE
-- ============================================================================

CREATE TABLE public.reviews (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

    -- Relationships
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    product_id UUID REFERENCES public.products(id) ON DELETE CASCADE,
    order_id UUID REFERENCES public.orders(id) ON DELETE CASCADE,
    dispensary_id UUID REFERENCES public.dispensaries(id) ON DELETE CASCADE,

    -- Review content
    rating INTEGER NOT NULL,
    title TEXT,
    comment TEXT,

    -- Verification
    is_verified_purchase BOOLEAN NOT NULL DEFAULT FALSE,

    -- Moderation
    is_approved BOOLEAN NOT NULL DEFAULT TRUE,
    is_flagged BOOLEAN NOT NULL DEFAULT FALSE,

    -- Metadata
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT valid_rating CHECK (rating BETWEEN 1 AND 5),
    CONSTRAINT review_target CHECK (
        (product_id IS NOT NULL AND dispensary_id IS NULL) OR
        (product_id IS NULL AND dispensary_id IS NOT NULL)
    )
);

CREATE INDEX idx_reviews_product_id ON public.reviews(product_id);
CREATE INDEX idx_reviews_dispensary_id ON public.reviews(dispensary_id);
CREATE INDEX idx_reviews_user_id ON public.reviews(user_id);

-- ============================================================================
-- SEARCH HISTORY TABLE
-- ============================================================================

CREATE TABLE public.search_history (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,

    query TEXT NOT NULL,
    results_count INTEGER DEFAULT 0,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_search_history_user_id ON public.search_history(user_id);
CREATE INDEX idx_search_history_created_at ON public.search_history(created_at DESC);

-- ============================================================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- ============================================================================

-- Enable RLS on all tables
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.addresses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_methods ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cart_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.order_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.search_history ENABLE ROW LEVEL SECURITY;

-- Profiles policies
CREATE POLICY "Users can view their own profile" ON public.profiles
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update their own profile" ON public.profiles
    FOR UPDATE USING (auth.uid() = id);

-- Addresses policies
CREATE POLICY "Users can view their own addresses" ON public.addresses
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own addresses" ON public.addresses
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own addresses" ON public.addresses
    FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own addresses" ON public.addresses
    FOR DELETE USING (auth.uid() = user_id);

-- Payment methods policies
CREATE POLICY "Users can view their own payment methods" ON public.payment_methods
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own payment methods" ON public.payment_methods
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own payment methods" ON public.payment_methods
    FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own payment methods" ON public.payment_methods
    FOR DELETE USING (auth.uid() = user_id);

-- Cart items policies
CREATE POLICY "Users can view their own cart" ON public.cart_items
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can add to their cart" ON public.cart_items
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their cart" ON public.cart_items
    FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can remove from their cart" ON public.cart_items
    FOR DELETE USING (auth.uid() = user_id);

-- Orders policies
CREATE POLICY "Users can view their own orders" ON public.orders
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can create orders" ON public.orders
    FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Reviews policies
CREATE POLICY "Users can view all approved reviews" ON public.reviews
    FOR SELECT USING (is_approved = TRUE);

CREATE POLICY "Users can view their own reviews" ON public.reviews
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can create reviews" ON public.reviews
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own reviews" ON public.reviews
    FOR UPDATE USING (auth.uid() = user_id);

-- Public read access for products, dispensaries
CREATE POLICY "Anyone can view products" ON public.products
    FOR SELECT USING (is_available = TRUE);

CREATE POLICY "Anyone can view product variants" ON public.product_variants
    FOR SELECT USING (is_available = TRUE);

CREATE POLICY "Anyone can view dispensaries" ON public.dispensaries
    FOR SELECT USING (is_active = TRUE);

-- ============================================================================
-- FUNCTIONS & TRIGGERS
-- ============================================================================

-- Update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply updated_at trigger to all relevant tables
CREATE TRIGGER update_profiles_updated_at BEFORE UPDATE ON public.profiles
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_addresses_updated_at BEFORE UPDATE ON public.addresses
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_payment_methods_updated_at BEFORE UPDATE ON public.payment_methods
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_products_updated_at BEFORE UPDATE ON public.products
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_product_variants_updated_at BEFORE UPDATE ON public.product_variants
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_orders_updated_at BEFORE UPDATE ON public.orders
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Update location geography from lat/lng
CREATE OR REPLACE FUNCTION update_location_from_coordinates()
RETURNS TRIGGER AS $$
BEGIN
    NEW.location = ST_SetSRID(ST_MakePoint(NEW.longitude, NEW.latitude), 4326);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_addresses_location BEFORE INSERT OR UPDATE ON public.addresses
    FOR EACH ROW EXECUTE FUNCTION update_location_from_coordinates();

CREATE TRIGGER update_dispensaries_location BEFORE INSERT OR UPDATE ON public.dispensaries
    FOR EACH ROW EXECUTE FUNCTION update_location_from_coordinates();

CREATE TRIGGER update_courier_locations_location BEFORE INSERT OR UPDATE ON public.courier_locations
    FOR EACH ROW EXECUTE FUNCTION update_location_from_coordinates();

-- Ensure only one default address per user
CREATE OR REPLACE FUNCTION ensure_single_default_address()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.is_default = TRUE THEN
        UPDATE public.addresses
        SET is_default = FALSE
        WHERE user_id = NEW.user_id AND id != NEW.id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER ensure_single_default_address_trigger
    BEFORE INSERT OR UPDATE ON public.addresses
    FOR EACH ROW EXECUTE FUNCTION ensure_single_default_address();

-- Ensure only one default payment method per user
CREATE OR REPLACE FUNCTION ensure_single_default_payment()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.is_default = TRUE THEN
        UPDATE public.payment_methods
        SET is_default = FALSE
        WHERE user_id = NEW.user_id AND id != NEW.id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER ensure_single_default_payment_trigger
    BEFORE INSERT OR UPDATE ON public.payment_methods
    FOR EACH ROW EXECUTE FUNCTION ensure_single_default_payment();

-- Auto-generate order number
CREATE OR REPLACE FUNCTION set_order_number()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.order_number IS NULL THEN
        NEW.order_number = generate_order_number();
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER set_order_number_trigger
    BEFORE INSERT ON public.orders
    FOR EACH ROW EXECUTE FUNCTION set_order_number();

-- Track order status changes
CREATE OR REPLACE FUNCTION track_order_status_change()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.status != OLD.status THEN
        INSERT INTO public.order_status_history (order_id, status, message)
        VALUES (NEW.id, NEW.status, NEW.status::TEXT);
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER track_order_status_change_trigger
    AFTER UPDATE ON public.orders
    FOR EACH ROW EXECUTE FUNCTION track_order_status_change();

-- ============================================================================
-- SAMPLE DATA (Optional - for development)
-- ============================================================================

-- Insert sample dispensary
INSERT INTO public.dispensaries (
    name, description, phone, email, website,
    street, city, state, zip_code, latitude, longitude,
    delivery_radius_km, min_order_amount, delivery_fee,
    rating, is_active, is_verified
) VALUES (
    'Green Leaf Dispensary',
    'Premium cannabis products delivered to your door',
    '(612) 555-0123',
    'info@greenleaf.com',
    'https://greenleaf.com',
    '123 Main Street',
    'Minneapolis',
    'MN',
    '55401',
    44.9778,
    -93.2650,
    25.0,
    0,
    5.99,
    4.8,
    TRUE,
    TRUE
);

-- Note: Products and other sample data can be added via the admin panel or API
-- This keeps the migration focused on schema definition

-- ============================================================================
-- REALTIME SUBSCRIPTIONS
-- ============================================================================

-- Enable realtime for order tracking
ALTER PUBLICATION supabase_realtime ADD TABLE public.orders;
ALTER PUBLICATION supabase_realtime ADD TABLE public.order_status_history;
ALTER PUBLICATION supabase_realtime ADD TABLE public.courier_locations;

-- ============================================================================
-- END OF MIGRATION
-- ============================================================================
