# 📱 Odoo Mobile Client

A high-performance Flutter mobile client for Odoo ERP with native API integration and WebView support. Built for Google Play Store approval with all required features.

![Flutter](https://img.shields.io/badge/Flutter-3.0+-blue.svg)
![Dart](https://img.shields.io/badge/Dart-3.0+-blue.svg)
![License](https://img.shields.io/badge/License-MIT-green.svg)

---

## 🌟 Features

| Feature | Description |
|---------|-------------|
| ✅ Native API Login | Secure authentication via Odoo JSON-RPC API |
| ✅ Secure Storage | Session tokens stored with flutter_secure_storage |
| ✅ Native Dashboard | Real-time stats, charts (fl_chart), and order management |
| ✅ WebView Integration | Seamless Odoo web access with automatic cookie injection |
| ✅ Offline Support | Data caching with Hive for offline use |
| ✅ Push Notifications | Firebase Cloud Messaging integration ready |
| ✅ State Management | Provider pattern for reactive UI |
| ✅ Privacy Compliant | All data over HTTPS, no plain password storage |

---

## 📁 Project Structure

```
odoo_mobile_client/
│
├── 📄 pubspec.yaml              # Dependencies & app configuration
├── 📄 analysis_options.yaml     # Dart linting rules
├── 📄 README.md                 # This file
│
├── 📂 lib/                      # Main source code
│   │
│   ├── 📄 main.dart             # 🚀 App entry point
│   │                            # - Initializes Hive for caching
│   │                            # - Sets up Provider for state management
│   │                            # - Configures theme (light/dark)
│   │                            # - Handles authentication routing
│   │
│   ├── 📂 screens/              # 🖥️ UI Screens
│   │   │
│   │   ├── 📄 splash_screen.dart
│   │   │   # Beautiful loading screen with Odoo branding
│   │   │   # Shown while checking authentication status
│   │   │
│   │   ├── 📄 login_screen.dart
│   │   │   # Native login form (NOT WebView!)
│   │   │   # Features:
│   │   │   # - Server URL configuration
│   │   │   # - Database selection
│   │   │   # - Username/password fields
│   │   │   # - Remember me option
│   │   │   # - Connectivity status indicator
│   │   │
│   │   ├── 📄 dashboard.dart
│   │   │   # Main app screen with 4 tabs:
│   │   │   # 1. Dashboard - Stats cards, charts, recent orders
│   │   │   # 2. Orders - Full list of sales orders
│   │   │   # 3. Web - WebView for full Odoo access
│   │   │   # 4. More - Settings, profile, privacy policy
│   │   │
│   │   └── 📄 webview_screen.dart
│   │       # In-app browser for Odoo web interface
│   │       # Features:
│   │       # - Automatic session cookie injection
│   │       # - Navigation controls (back, forward, refresh)
│   │       # - Loading progress indicator
│   │       # - Home button to return to /web
│   │
│   ├── 📂 services/             # 🔧 Business Logic
│   │   │
│   │   ├── 📄 odoo_api.dart
│   │   │   # Complete Odoo JSON-RPC API client
│   │   │   # Methods:
│   │   │   # - authenticate() - Login with credentials
│   │   │   # - searchRead() - Fetch records with filters
│   │   │   # - read() - Get specific records by ID
│   │   │   # - create() - Create new records
│   │   │   # - write() - Update existing records
│   │   │   # - unlink() - Delete records
│   │   │   # - getDashboardStats() - Fetch all stats
│   │   │   # - getRecentOrders() - Latest sales orders
│   │   │   # - getActivities() - User notifications
│   │   │
│   │   ├── 📄 auth_provider.dart
│   │   │   # Authentication state management
│   │   │   # - Handles login/logout flow
│   │   │   # - Persists session to secure storage
│   │   │   # - Auto-restores session on app start
│   │   │   # - Notifies UI of auth state changes
│   │   │
│   │   ├── 📄 cache_service.dart
│   │   │   # Local data caching with Hive
│   │   │   # - put() - Save data with expiration
│   │   │   # - get() - Retrieve cached data
│   │   │   # - getOrFetch() - Cache-first strategy
│   │   │   # - clearExpired() - Cleanup old data
│   │   │
│   │   └── 📄 connectivity_service.dart
│   │       # Network status monitoring
│   │       # - Real-time online/offline detection
│   │       # - WiFi vs Mobile data detection
│   │       # - Notifies UI of connectivity changes
│   │
│   ├── 📂 models/               # 📊 Data Models
│   │   │
│   │   └── 📄 user.dart
│   │       # User - Authenticated user data
│   │       #   - id, name, email, imageUrl
│   │       #   - partnerId, companyId, companyName
│   │       #   - lang, timezone
│   │       #
│   │       # OdooSession - Session information
│   │       #   - userId, sessionId, database
│   │       #   - serverUrl, expiresAt, cookies
│   │
│   ├── 📂 utils/                # 🛠️ Utilities
│   │   │
│   │   ├── 📄 storage.dart
│   │   │   # Secure storage wrapper
│   │   │   # Uses flutter_secure_storage for:
│   │   │   # - Session data (encrypted)
│   │   │   # - User data (encrypted)
│   │   │   # - Server configuration
│   │   │   # - FCM tokens
│   │   │
│   │   └── 📄 app_theme.dart
│   │       # App theming & styling
│   │       # - Odoo brand colors (purple #714B67)
│   │       # - Light & Dark themes
│   │       # - Consistent spacing & radius
│   │       # - Typography configuration
│   │
│   └── 📂 widgets/              # 🧩 Reusable Components
│       │
│       └── 📄 custom_widgets.dart
│           # CustomTextField - Styled text input
│           # StatCard - Dashboard stat display
│           # InfoCard - Information display
│           # LoadingWidget - Loading indicator
│           # ErrorWidget - Error with retry
│           # EmptyStateWidget - No data state
│           # PrimaryButton - Main action button
│           # StatusBadge - Status indicators
│           # ShimmerBox/Card - Loading placeholders
│
├── 📂 assets/                   # 📦 Static Assets
│   ├── 📂 images/               # App images
│   ├── 📂 icons/                # Custom icons
│   └── 📂 fonts/                # Custom fonts (Poppins)
│
├── 📂 android/                  # 🤖 Android configuration
├── 📂 ios/                      # 🍎 iOS configuration
└── 📂 test/                     # 🧪 Unit tests
```

---

## 🔄 Data Flow

```
┌─────────────────────────────────────────────────────────────────┐
│                         USER INTERFACE                          │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────────────┐ │
│  │  Login   │  │Dashboard │  │  Orders  │  │     WebView      │ │
│  │  Screen  │  │  Screen  │  │   List   │  │  (Odoo Web UI)   │ │
│  └────┬─────┘  └────┬─────┘  └────┬─────┘  └────────┬─────────┘ │
└───────┼─────────────┼─────────────┼─────────────────┼───────────┘
        │             │             │                 │
        ▼             ▼             ▼                 ▼
┌─────────────────────────────────────────────────────────────────┐
│                      STATE MANAGEMENT                           │
│  ┌──────────────────┐  ┌─────────────────────────────────────┐  │
│  │   AuthProvider   │  │         ConnectivityService         │  │
│  │  (Login State)   │  │        (Online/Offline State)       │  │
│  └────────┬─────────┘  └─────────────────────────────────────┘  │
└───────────┼─────────────────────────────────────────────────────┘
            │
            ▼
┌─────────────────────────────────────────────────────────────────┐
│                        DATA LAYER                               │
│  ┌──────────────────┐  ┌──────────────────┐  ┌───────────────┐  │
│  │   OdooApiService │  │   CacheService   │  │SecureStorage  │  │
│  │   (JSON-RPC)     │  │   (Hive DB)      │  │  (Encrypted)  │  │
│  └────────┬─────────┘  └────────┬─────────┘  └───────┬───────┘  │
└───────────┼─────────────────────┼────────────────────┼──────────┘
            │                     │                    │
            ▼                     ▼                    ▼
┌─────────────────────────────────────────────────────────────────┐
│                      EXTERNAL SERVICES                          │
│  ┌──────────────────┐  ┌──────────────────┐  ┌───────────────┐  │
│  │   Odoo Server    │  │   Local Device   │  │   Firebase    │  │
│  │   (HTTPS API)    │  │    Storage       │  │     (FCM)     │  │
│  └──────────────────┘  └──────────────────┘  └───────────────┘  │
└─────────────────────────────────────────────────────────────────┘
```

---

## 🚀 Quick Start

### Prerequisites

- Flutter SDK 3.0+
- Android Studio / VS Code
- Odoo Server with HTTPS enabled

### Installation

```bash
# 1. Clone the repository
git clone https://github.com/YOUR_USERNAME/odoo_mobile_client.git
cd odoo_mobile_client

# 2. Install dependencies
flutter pub get

# 3. Run the app
flutter run
```

### Configuration

Edit the login screen to set your default Odoo server:

```dart
// lib/screens/login_screen.dart
final _serverUrlController = TextEditingController(
  text: 'https://your-odoo-server.com'
);
final _databaseController = TextEditingController(
  text: 'your_database'
);
```

---

## 📦 Dependencies

| Package | Purpose |
|---------|---------|
| `provider` | State management |
| `http` | HTTP client for API calls |
| `webview_flutter` | In-app WebView |
| `flutter_secure_storage` | Encrypted storage |
| `fl_chart` | Beautiful charts |
| `hive` | Fast local database |
| `hive_flutter` | Hive Flutter integration |
| `firebase_core` | Firebase initialization |
| `firebase_messaging` | Push notifications |
| `connectivity_plus` | Network monitoring |
| `google_fonts` | Typography |
| `shimmer` | Loading effects |
| `cached_network_image` | Image caching |

---

## 🔐 Security Features

1. **HTTPS Only** - All API calls require HTTPS
2. **Encrypted Storage** - Credentials stored with AES encryption
3. **No Plain Passwords** - Passwords never stored, only session tokens
4. **Session Expiry** - Automatic session timeout (24 hours)
5. **Cookie Injection** - WebView uses API session, no re-login needed

---

## 📱 Google Play Store Compliance

This app meets all requirements for Google Play Store:

- ✅ **Native Functionality** - Dashboard, stats, charts are native
- ✅ **API Authentication** - Login is native, not WebView
- ✅ **Privacy Policy** - Settings include privacy policy link
- ✅ **Terms of Service** - Included in More section
- ✅ **Offline Support** - Cached data available offline
- ✅ **Secure Data** - All sensitive data encrypted

---

## 🏗️ Building for Release

### Android (APK/AAB)

```bash
# APK for testing
flutter build apk --release

# App Bundle for Play Store (recommended)
flutter build appbundle --release
```

Output: `build/app/outputs/bundle/release/app-release.aab`

### iOS (IPA)

```bash
flutter build ipa --release
```

Output: `build/ios/ipa/odoo_mobile_client.ipa`

---

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

---

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## 👨‍💻 Author

Built with ❤️ for Odoo users

---

## 📞 Support

For issues and feature requests, please create an issue in the repository.
