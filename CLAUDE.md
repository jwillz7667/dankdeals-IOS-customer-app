# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

DANK DEALS - Premium cannabis delivery app for iOS 17+ targeting the Twin Cities market. Built with SwiftUI, modern async/await patterns, and Supabase backend. Focus on compliance, performance (60fps, sub-second interactions), and accessibility.

**Current Status:**
- ✅ Phase 1: Foundation (Complete)
- ✅ Phase 2: Core Customer Features (Complete)
- ✅ Phase 3: Checkout & Order Tracking (Complete)
- ✅ Supabase Integration (Complete)

## Build and Development Commands

```bash
# Build the project
xcodebuild -scheme DankDealsCustomer -sdk iphonesimulator build

# Build for specific simulator
xcodebuild -scheme DankDealsCustomer \
    -sdk iphonesimulator \
    -destination 'platform=iOS Simulator,name=iPhone 16 Pro' \
    build

# Run tests
xcodebuild -scheme DankDealsCustomer test

# Run unit tests only
xcodebuild -scheme DankDealsCustomer -only-testing:DankDealsCustomerTests test

# Run UI tests only
xcodebuild -scheme DankDealsCustomer -only-testing:DankDealsCustomerUITests test

# Clean build folder
xcodebuild -scheme DankDealsCustomer clean

# Open project in Xcode
open DankDealsCustomer.xcodeproj
```

## Environment Setup

**Required:** Configure environment variables in Xcode scheme:
1. Product → Scheme → Edit Scheme → Run → Arguments
2. Add these Environment Variables:
```
SUPABASE_URL = https://ralbzuvkyexortqngvxs.supabase.co
SUPABASE_ANON_KEY = <your-key-from-.env>
ENVIRONMENT = development
```

**Database Setup:**
- Migration file: `supabase/migrations/001_initial_schema.sql`
- Run via Supabase Dashboard SQL Editor or CLI
- See `SUPABASE_SETUP.md` for detailed instructions

## Architecture

### High-Level Structure

The app follows **Clean Architecture with MVVM**:

```
Core (Actors) ← Repositories (Actors) ← ViewModels (@MainActor) ← Views (SwiftUI)
                                              ↓
                                         Models (Structs)
```

**Key Principle:** All data access goes through actor-isolated repositories, which cache responses and interact with Supabase. ViewModels are @MainActor and use @Published for reactive updates.

### Module Layers

1. **Core/** - Infrastructure services (all actors for thread safety)
   - `SupabaseManager` - Singleton actor for all Supabase operations
   - `APIClient` - HTTP client with circuit breaker (5 failures → 60s cooldown)
   - `WebSocketClient` - Real-time courier tracking
   - `KeychainManager` - Secure token storage
   - `LocationManager` - CoreLocation wrapper with geofencing

2. **Domain/Repositories/** - Data access layer (all actors)
   - Return cached data when available (TTL: 1-5 minutes depending on data type)
   - Example: `ProductRepository` caches products for 5 minutes
   - Thread-safe via actor isolation
   - Protocol-oriented for testing

3. **Features/** - MVVM feature modules
   - Each feature has: Views/, ViewModels/, Models/ subdirectories
   - ViewModels are @MainActor with @Published properties
   - Views use @StateObject for ViewModels, @Binding for data flow

4. **Shared/** - Reusable components
   - Design system tokens (Color+Theme, Font+Theme, Spacing)
   - Reusable SwiftUI components (buttons, cards, inputs)

### Critical Patterns

**Actor Isolation:**
All repository methods and network clients are actors. When calling from @MainActor ViewModels:
```swift
@MainActor class ViewModel {
    func loadData() async {
        // Automatically crosses actor boundary
        let products = try await ProductRepository().fetchProducts()
    }
}
```

**Caching Strategy:**
- Products: 5 minutes
- User profile: 5 minutes
- Active orders: 30 seconds
- Cart: 1 minute

Repositories check cache timestamp before fetching from network.

**Circuit Breaker (APIClient):**
- Tracks consecutive failures
- After 5 failures: 60-second cooldown
- Exponential backoff: 1s → 2s → 4s → 8s (max 32s) + jitter

**Error Handling:**
All network operations return structured errors:
```swift
enum NetworkError: Error {
    case unauthorized
    case notFound
    case serverError(Int)
    case noData
    case decodingError
    // retryable flag determines if operation should retry
}
```

### Technology Stack

- **SwiftUI** - 100% declarative UI (no UIKit)
- **Swift Concurrency** - async/await, actors (no Combine for async operations)
- **Combine** - Only for @Published reactive properties
- **MapKit** - Delivery tracking with live courier location
- **ActivityKit** - Live Activities for Dynamic Island (iOS 16.1+)
- **AppIntents** - Siri shortcuts integration

**SPM Dependencies:**
- Supabase Swift SDK v2.5.1+ (Auth, Database, Realtime, Storage)
- Nuke v12.8.0+ (Image loading with disk + memory cache)
- Firebase iOS SDK v12.3.0+ (Analytics only)

## Database & Supabase

### Connection

The app uses `SupabaseManager.shared` (actor) for all database operations:

```swift
// Authentication
let session = try await SupabaseManager.shared.signIn(email: email, password: password)

// Database query
let products = try await SupabaseManager.shared
    .from("products")
    .select()
    .eq("is_available", value: true)
    .execute()
    .value

// Realtime subscription
let channel = await SupabaseManager.shared.subscribeToOrderUpdates(orderId: id)
```

### Schema Overview

13 tables with Row Level Security:
- `profiles` - User data (extends auth.users)
- `addresses` - Delivery locations with PostGIS
- `payment_methods` - Tokenized payment storage
- `products` + `product_variants` - Product catalog
- `cart_items` - Shopping cart
- `orders` + `order_items` + `order_status_history` - Order management
- `courier_locations` - Real-time tracking
- `dispensaries`, `reviews`, `search_history`

**Important:** All tables have RLS policies. Users can only access their own data except for public reads on products/dispensaries.

### Realtime Features

Three tables have realtime enabled:
- `orders` - Order status changes
- `order_status_history` - Status timeline
- `courier_locations` - Live courier GPS

Subscribe via `SupabaseManager.shared.subscribeToOrderUpdates(orderId:)`

## Feature Implementation Patterns

### Adding a New Feature

1. Create feature directory: `Features/NewFeature/`
2. Add subdirectories: `Views/`, `ViewModels/`, `Models/`
3. ViewModel structure:
```swift
@MainActor
class NewFeatureViewModel: ObservableObject {
    @Published var data: [Item] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let repository: ItemRepository

    init(repository: ItemRepository = ItemRepository()) {
        self.repository = repository
    }

    func loadData() async {
        isLoading = true
        defer { isLoading = false }

        do {
            data = try await repository.fetchItems()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
```

4. View structure:
```swift
struct NewFeatureView: View {
    @StateObject private var viewModel = NewFeatureViewModel()

    var body: some View {
        // UI implementation
    }
    .task {
        await viewModel.loadData()
    }
}
```

### Checkout Flow

4-step process using `TabView` with `.tabViewStyle(.page)`:
1. **DeliveryAddressStep** - Select/add delivery address
2. **DeliveryTimeStep** - Choose ASAP or scheduled delivery
3. **PaymentStep** - Select/add payment method
4. **ReviewOrderStep** - Review and place order

State managed by `CheckoutViewModel` with `@Published var currentStep: CheckoutStep`

On order placement:
- Creates order via `OrderRepository.createOrder()`
- Starts Live Activity (iOS 16.1+)
- Navigates to order tracking

### Order Tracking

**OrderTrackingView** uses MapKit to show:
- Live courier location (updated via WebSocket)
- Route polyline from courier to destination
- Order status timeline
- ETA countdown

**OrderTrackingViewModel** manages:
- WebSocket connection to `courier_locations` table
- Map camera positioning (auto-fits courier + destination)
- Courier heading calculation for marker rotation
- Live Activity updates

## Compliance Requirements

**Critical:** This is a cannabis delivery app. All implementations must:
- Enforce age verification (21+) - checked in database schema
- Validate delivery zones via PostGIS (geofencing)
- Log all order status changes (audit trail in `order_status_history`)
- Secure PII (Row Level Security on all tables)
- Never store raw credit card numbers (use tokenization)

## Common Development Tasks

### Adding Environment Variables

1. Add to `.env` file (never commit this)
2. Add to `Core/Configuration/Config.swift`
3. Add to Xcode scheme: Product → Scheme → Edit Scheme → Run → Arguments → Environment Variables

### Working with Repositories

All repositories follow this pattern:
```swift
actor NewRepository {
    private let supabaseManager: SupabaseManager
    private var cache: CachedData?

    init(supabaseManager: SupabaseManager = .shared) {
        self.supabaseManager = supabaseManager
    }

    func fetchData() async throws -> [Item] {
        // Check cache first
        if let cached = cache, cached.isValid {
            return cached.data
        }

        // Fetch from Supabase
        let data: [Item] = try await supabaseManager
            .from("table_name")
            .select()
            .execute()
            .value

        // Update cache
        cache = CachedData(data: data, timestamp: Date())

        return data
    }
}
```

### Design System Usage

**Colors:**
```swift
Color.brandPrimary    // Main green
Color.brandSecondary  // Dark green
Color.brandAccent     // Highlight green
```

**Spacing:**
```swift
Spacing.xxs  // 2pt
Spacing.xs   // 4pt
Spacing.sm   // 8pt
Spacing.md   // 16pt
Spacing.lg   // 24pt
Spacing.xl   // 32pt
Spacing.xxl  // 48pt
```

**Buttons:**
- `PrimaryButton` - Green, full width
- `SecondaryButton` - Outline, white background
- `IconButton` - Icon only, circular

### Testing Real-time Features

For order tracking WebSocket updates:
1. Place an order (creates entry in `orders` table)
2. Simulate courier location updates by inserting into `courier_locations` table
3. App receives updates via Supabase realtime subscription
4. Live Activity updates automatically

## Performance Targets

- Cold start: <2.0s
- Frame rate: 60fps (use Instruments to profile)
- Interaction response: <100ms
- Network timeout: 30s with exponential backoff
- Image caching: Nuke handles automatically

**Critical:** Profile with Instruments before claiming performance targets are met.

## Security Notes

- **Keychain:** Used for auth tokens, never UserDefaults
- **Environment Variables:** Xcode scheme only, never hardcoded
- **RLS Policies:** All Supabase tables have Row Level Security
- **Age Gate:** Enforced at database level (CHECK constraint on profiles.date_of_birth)
- **JWT:** Short-lived tokens with auto-refresh via SupabaseManager

## Known Limitations

- **SupabaseClient:** Full production implementation complete as of Phase 3
- **Live Activities:** Widget must be in separate target for App Store (currently embedded)
- **Sample Data:** Use `generateSampleProducts()` in SampleData.swift for development
- **ID Verification:** Persona/Stripe Identity integration not yet implemented

## Documentation

- `SUPABASE_SETUP.md` - Database setup and migration instructions
- `SUPABASE_INTEGRATION_COMPLETE.md` - Supabase integration details
- `PHASE3_PROGRESS.md` - Checkout and order tracking implementation
- `Resources/Configuration.md` - Info.plist permissions and setup
- `Resources/Dependencies.md` - SPM package details

## Project-Specific Conventions

- All ViewModels are `@MainActor`
- All Repositories and network clients are `actor`
- Use `async/await` for all async operations (no completion handlers)
- Use `@Published` for reactive properties
- Use `Task {}` in views, not `.onAppear` for async work
- Prefer `.task {}` modifier over `.onAppear` for lifecycle-bound async work
- All dates use ISO 8601 format in API
- All monetary values are `Decimal` (not `Double`) for precision
- Order numbers format: `DD` + 6 random alphanumeric (e.g., `DD3F8K12`)

## File Naming Conventions

- Views: `FeatureView.swift` (e.g., `HomeView.swift`)
- ViewModels: `FeatureViewModel.swift` (e.g., `HomeViewModel.swift`)
- Repositories: `EntityRepository.swift` (e.g., `ProductRepository.swift`)
- Models: `Entity.swift` (e.g., `Product.swift`)
- Networking: Suffix with purpose (e.g., `APIClient.swift`, `SupabaseClient.swift`)
