# Configuration & Permissions

This document outlines required permissions and configuration for the DankDeals Customer app.

## Info.plist Required Keys

Add these keys to your project's Info.plist or in Xcode's project settings under "Info":

### Location Permissions
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>DankDeals needs your location to show nearby dispensaries and estimate delivery times.</string>

<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>DankDeals needs your location to provide accurate delivery tracking and notify you when your driver is nearby.</string>

<key>NSLocationAlwaysUsageDescription</key>
<string>Allow DankDeals to access your location in the background for real-time delivery tracking.</string>
```

### Camera Permission (ID Verification)
```xml
<key>NSCameraUsageDescription</key>
<string>DankDeals needs access to your camera to verify your ID for age verification (21+).</string>

<key>NSPhotoLibraryUsageDescription</key>
<string>DankDeals needs access to your photos to upload ID verification documents.</string>
```

### Notifications
```xml
<key>NSUserNotificationsUsageDescription</key>
<string>DankDeals sends notifications about order status, delivery updates, and special offers.</string>
```

### Face ID / Touch ID
```xml
<key>NSFaceIDUsageDescription</key>
<string>DankDeals uses Face ID for secure and convenient sign-in.</string>
```

## Environment Variables

Create a `.env` file in the project root (DO NOT commit to git):

```bash
# Supabase Configuration
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-anon-key-here

# API Configuration
API_BASE_URL=https://api.dankdeals.com
WS_BASE_URL=wss://api.dankdeals.com/ws

# Firebase Configuration (Optional)
FIREBASE_API_KEY=your-firebase-api-key
```

## Xcode Project Configuration

### 1. Add Capabilities

In Xcode, select the DankDealsCustomer target → Signing & Capabilities, then add:

- **Background Modes**
  - ✅ Location updates
  - ✅ Background fetch
  - ✅ Remote notifications

- **Push Notifications**
  - Enable push notifications

- **Sign in with Apple**
  - Enable Apple Sign In

### 2. App Transport Security

Add to Info.plist to allow HTTP during development (remove for production):

```xml
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <false/>
    <key>NSExceptionDomains</key>
    <dict>
        <key>your-api-domain.com</key>
        <dict>
            <key>NSIncludesSubdomains</key>
            <true/>
            <key>NSTemporaryExceptionAllowsInsecureHTTPLoads</key>
            <true/>
        </dict>
    </dict>
</dict>
```

### 3. URL Schemes

Add custom URL scheme for deep linking:

```xml
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>dankdeals</string>
        </array>
        <key>CFBundleURLName</key>
        <string>com.dankdeals.customer</string>
    </dict>
</array>
```

### 4. Associated Domains (Universal Links)

Add in Signing & Capabilities:
- `applinks:dankdeals.com`
- `applinks:*.dankdeals.com`

## Build Configuration

### Debug Configuration
- Enable SwiftUI previews
- Enable Console logging
- Use development Supabase project

### Release Configuration
- Enable optimization
- Strip debug symbols
- Use production Supabase project
- Enable bitcode (if required)

## Privacy Manifest

Create PrivacyInfo.xcprivacy for App Store compliance:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>NSPrivacyAccessedAPITypes</key>
    <array>
        <dict>
            <key>NSPrivacyAccessedAPIType</key>
            <string>NSPrivacyAccessedAPICategoryLocation</string>
            <key>NSPrivacyAccessedAPITypeReasons</key>
            <array>
                <string>DKLocationTracking</string>
            </array>
        </dict>
    </array>
</dict>
</plist>
```

## Security Notes

1. **Never commit** `.env` files or API keys to git
2. Add `.env` to `.gitignore`
3. Use Xcode's build configurations for different environments
4. Rotate API keys regularly
5. Use App Attest for production builds

## Testing

Enable these for testing:
- Location simulation in Xcode scheme
- Mock push notifications
- Test Supabase project for development
