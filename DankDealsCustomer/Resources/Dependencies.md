# Swift Package Dependencies

Add these dependencies via Xcode:
File > Add Package Dependencies...

## Required Packages

### 1. Supabase Swift
- URL: `https://github.com/supabase/supabase-swift`
- Version: `2.0.0` or later
- Add to target: DankDealsCustomer

### 2. Nuke (Image Loading)
- URL: `https://github.com/kean/Nuke`
- Version: `12.0.0` or later
- Add to target: DankDealsCustomer

### 3. Firebase iOS SDK (Optional - Analytics)
- URL: `https://github.com/firebase/firebase-ios-sdk`
- Version: `10.0.0` or later
- Products: FirebaseAnalytics, FirebaseCrashlytics
- Add to target: DankDealsCustomer

## To Add via Xcode:
1. Open DankDealsCustomer.xcodeproj
2. Select project in navigator
3. Select DankDealsCustomer target
4. Go to "Package Dependencies" tab
5. Click "+" and add each URL above
