# Supabase Database Setup Guide

**Date:** October 5, 2025
**Project:** DankDeals Customer App
**Database:** Supabase PostgreSQL

---

## Overview

This guide provides step-by-step instructions for setting up the Supabase database for the DankDeals customer app, including schema creation, configuration, and testing.

---

## Prerequisites

- Supabase account at [supabase.com](https://supabase.com)
- Supabase CLI installed (optional, for local development)
- Access to the Supabase project: `ralbzuvkyexortqngvxs`

---

## 1. Initial Setup

### 1.1 Environment Configuration

The `.env` file has already been created with the following configuration:

```bash
SUPABASE_URL=https://ralbzuvkyexortqngvxs.supabase.co
SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
```

**⚠️ Important:** Never commit the `.env` file to version control. It's already in `.gitignore`.

### 1.2 Xcode Configuration

For the app to access environment variables, you need to configure the Xcode scheme:

1. Open `DankDealsCustomer.xcodeproj` in Xcode
2. Go to **Product → Scheme → Edit Scheme**
3. Select **Run** in the sidebar
4. Go to **Arguments** tab
5. Add the following **Environment Variables**:

```
SUPABASE_URL = https://ralbzuvkyexortqngvxs.supabase.co
SUPABASE_ANON_KEY = eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InJhbGJ6dXZreWV4b3J0cW5ndnhzIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTEzOTk3NzEsImV4cCI6MjA2Njk3NTc3MX0.QRWwsrZGHY4HLFOlRpygtJDDd1DAJ2rBwDOt1e1m-sA
ENVIRONMENT = development
```

---

## 2. Database Schema Setup

### 2.1 Run the Migration

The comprehensive database schema is located at:
```
supabase/migrations/001_initial_schema.sql
```

**To apply the schema:**

#### Option A: Via Supabase Dashboard (Recommended)

1. Go to [https://supabase.com/dashboard/project/ralbzuvkyexortqngvxs](https://supabase.com/dashboard/project/ralbzuvkyexortqngvxs)
2. Click **SQL Editor** in the left sidebar
3. Click **New Query**
4. Copy the entire contents of `supabase/migrations/001_initial_schema.sql`
5. Paste into the SQL editor
6. Click **Run** (or press Cmd+Enter)
7. Wait for confirmation: "Success. No rows returned"

#### Option B: Via Supabase CLI

```bash
cd /Users/willz/ai/x/DankDealsCustomer
supabase link --project-ref ralbzuvkyexortqngvxs
supabase db push
```

### 2.2 Verify Schema Creation

Run this query in the SQL Editor to verify tables were created:

```sql
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
ORDER BY table_name;
```

**Expected tables:**
- addresses
- cart_items
- courier_locations
- dispensaries
- order_items
- order_status_history
- orders
- payment_methods
- product_variants
- products
- profiles
- reviews
- search_history

---

## 3. Database Schema Overview

### 3.1 Core Tables

#### **profiles**
Extends `auth.users` with additional user information, verification status, and preferences.

#### **addresses**
User delivery addresses with geolocation support for delivery zone validation.

#### **payment_methods**
Securely stores payment method references (never actual card data).

#### **products**
Cannabis products with detailed information (THC%, CBD%, strain type, effects, etc.).

#### **product_variants**
Different sizes/quantities for each product with individual pricing.

#### **cart_items**
Shopping cart management per user.

#### **orders**
Complete order records with status tracking and delivery information.

#### **order_items**
Line items for each order (snapshot of products at purchase time).

#### **order_status_history**
Tracks all status changes for order audit trail.

#### **courier_locations**
Real-time courier location tracking for delivery orders.

### 3.2 Security Features

#### Row Level Security (RLS)
All tables have RLS enabled with policies ensuring users can only access their own data:

- ✅ Users can only view/edit their own profiles
- ✅ Users can only manage their own addresses
- ✅ Users can only access their own payment methods
- ✅ Users can only view their own orders
- ✅ Public read access for products and dispensaries
- ✅ Real-time subscriptions filtered by user

#### Data Validation
- Age verification (21+) enforced at database level
- Coordinate validation for addresses
- Card expiry validation
- Positive price/quantity constraints
- Order status workflow validation

---

## 4. Realtime Subscriptions

### 4.1 Enable Realtime

The migration automatically configures realtime for:
- `orders` - Order status updates
- `order_status_history` - Status change events
- `courier_locations` - Live courier tracking

### 4.2 Verify Realtime

In Supabase Dashboard:
1. Go to **Database → Replication**
2. Verify that `orders`, `order_status_history`, and `courier_locations` are in the **supabase_realtime** publication

---

## 5. Storage Buckets

### 5.1 Create Required Buckets

Create the following storage buckets in Supabase Dashboard (**Storage** section):

#### **product-images**
- Public bucket
- Max file size: 5 MB
- Allowed MIME types: `image/jpeg, image/png, image/webp`

#### **id-verification**
- Private bucket (RLS enabled)
- Max file size: 10 MB
- Allowed MIME types: `image/jpeg, image/png, application/pdf`

#### **user-avatars**
- Public bucket
- Max file size: 2 MB
- Allowed MIME types: `image/jpeg, image/png`

### 5.2 Configure Storage Policies

For **id-verification** bucket, add RLS policies:

```sql
-- Users can upload their own ID documents
CREATE POLICY "Users can upload their ID documents"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (
    bucket_id = 'id-verification' AND
    auth.uid()::text = (storage.foldername(name))[1]
);

-- Users can view their own ID documents
CREATE POLICY "Users can view their ID documents"
ON storage.objects FOR SELECT
TO authenticated
USING (
    bucket_id = 'id-verification' AND
    auth.uid()::text = (storage.foldername(name))[1]
);
```

---

## 6. Sample Data (Optional)

### 6.1 Insert Test Dispensary

The migration includes one sample dispensary. To add more:

```sql
INSERT INTO public.dispensaries (
    name, description, phone, street, city, state, zip_code,
    latitude, longitude, is_active, is_verified, rating
) VALUES (
    'Test Dispensary',
    'Test cannabis products',
    '(612) 555-0124',
    '456 Test St',
    'Minneapolis',
    'MN',
    '55402',
    44.9778,
    -93.2650,
    TRUE,
    TRUE,
    4.5
);
```

### 6.2 Insert Test Products

```sql
-- Get dispensary ID
SELECT id FROM dispensaries LIMIT 1;

-- Insert product (use dispensary ID from above)
INSERT INTO public.products (
    dispensary_id,
    name,
    description,
    category,
    strain_type,
    thc_percentage,
    cbd_percentage,
    images,
    base_price,
    is_available,
    is_featured
) VALUES (
    '<dispensary-id-here>',
    'Blue Dream',
    'A sativa-dominant hybrid with balanced effects',
    'flower',
    'hybrid',
    23.5,
    0.8,
    ARRAY['https://images.unsplash.com/photo-1536939459926-301728717817?w=800'],
    45.00,
    TRUE,
    TRUE
);

-- Add product variants
INSERT INTO public.product_variants (product_id, size, price, stock_quantity)
VALUES
    ('<product-id>', '1g', 15.00, 50),
    ('<product-id>', '3.5g', 45.00, 30),
    ('<product-id>', '7g', 80.00, 20),
    ('<product-id>', '14g', 150.00, 10);
```

---

## 7. Testing the Connection

### 7.1 Build and Run the App

```bash
xcodebuild -scheme DankDealsCustomer \
    -sdk iphonesimulator \
    -destination 'platform=iOS Simulator,name=iPhone 16 Pro' \
    build
```

### 7.2 Check Console Output

Look for these messages in Xcode console:

```
✅ Supabase client initialized
   URL: https://ralbzuvkyexortqngvxs.supabase.co
   Environment: development
```

### 7.3 Test Authentication

Create a test user via Supabase Dashboard:

1. Go to **Authentication → Users**
2. Click **Add User**
3. Enter:
   - Email: `test@example.com`
   - Password: `Test123456!`
   - Confirm Password
4. Click **Create User**

### 7.4 Test Database Queries

In the app, try:
- Viewing products
- Adding items to cart
- Managing addresses
- Viewing orders

---

## 8. Production Considerations

### 8.1 Security Checklist

- [ ] **Environment Variables**: Never commit `.env` or hardcode credentials
- [ ] **RLS Policies**: Verify all tables have appropriate RLS policies
- [ ] **API Keys**: Use service role key only on backend, never in mobile app
- [ ] **HTTPS Only**: Ensure all connections use HTTPS/WSS
- [ ] **Rate Limiting**: Configure Supabase rate limiting for auth endpoints
- [ ] **Backup Strategy**: Enable daily backups in Supabase Dashboard

### 8.2 Performance Optimization

- [ ] **Indexes**: Verify all foreign keys have indexes (done in migration)
- [ ] **Connection Pooling**: Supabase handles this automatically
- [ ] **Query Optimization**: Use `.select()` to fetch only needed columns
- [ ] **Caching**: App implements repository-level caching (5-min TTL)

### 8.3 Monitoring

Enable in Supabase Dashboard:
- [ ] **Database Activity**: Monitor query performance
- [ ] **API Usage**: Track request counts
- [ ] **Auth Activity**: Monitor sign-ups and logins
- [ ] **Storage Usage**: Track bandwidth and storage

---

## 9. Troubleshooting

### Issue: "SUPABASE_URL not found in environment variables"

**Solution:**
1. Verify `.env` file exists in project root
2. Add environment variables to Xcode scheme (Section 1.2)
3. Clean build folder: Product → Clean Build Folder
4. Restart Xcode

### Issue: "No rows returned" but expected data

**Solution:**
1. Check RLS policies are configured correctly
2. Verify user is authenticated
3. Check table permissions in Supabase Dashboard

### Issue: Realtime subscriptions not working

**Solution:**
1. Verify tables are in `supabase_realtime` publication
2. Check network connectivity
3. Verify WebSocket connection in Network tab

### Issue: Authentication errors

**Solution:**
1. Verify `SUPABASE_ANON_KEY` is correct
2. Check email confirmation settings in Auth settings
3. Verify user exists in auth.users table

---

## 10. Database Maintenance

### 10.1 Regular Tasks

**Weekly:**
- Review slow queries in Database → Logs
- Check storage usage
- Review failed auth attempts

**Monthly:**
- Analyze table sizes and growth
- Review and optimize indexes
- Update statistics: `ANALYZE;`

### 10.2 Backup and Restore

**Manual Backup:**
```bash
supabase db dump -f backup_$(date +%Y%m%d).sql
```

**Restore:**
```bash
psql -h db.ralbzuvkyexortqngvxs.supabase.co \
     -U postgres \
     -d postgres \
     -f backup.sql
```

---

## 11. Next Steps

1. ✅ **Schema Created** - Database is ready
2. ✅ **App Connected** - SupabaseClient configured
3. **Data Population** - Add initial products and dispensaries
4. **Testing** - Test all CRUD operations
5. **Monitoring** - Set up alerts in Supabase Dashboard

---

## Additional Resources

- **Supabase Documentation**: https://supabase.com/docs
- **Supabase Swift Client**: https://github.com/supabase-community/supabase-swift
- **PostgreSQL Documentation**: https://www.postgresql.org/docs/
- **PostGIS (Geospatial)**: https://postgis.net/docs/

---

## Support

For issues or questions:
- Check Supabase logs in Dashboard
- Review app console output
- Check `PHASE3_PROGRESS.md` for implementation details
- Supabase Discord: https://discord.supabase.com

---

**Status:** ✅ Ready for Development
**Last Updated:** October 5, 2025
