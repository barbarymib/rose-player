# 📁 Rose Player Project Structure

This document provides a comprehensive overview of the Rose Player project structure, organized by functionality and architectural layers.

## 🏗️ Root Directory Structure

```
rose-player/
├── android/                    # Android-specific configuration
├── ios/                       # iOS-specific configuration
├── web/                       # Web-specific configuration
├── lib/                       # Main Flutter application code
├── test/                      # Unit and widget tests
├── integration_test/          # Integration tests
├── docs/                      # Documentation files
├── scripts/                   # Build and utility scripts
├── assets/                    # Application assets (images, fonts, etc.)
├── pubspec.yaml              # Flutter project configuration
├── README.md                 # Project overview
├── LICENSE                   # MIT License
└── .gitignore               # Git ignore rules
```

## 📚 Main Application Code (lib/)

### Core Architecture
```
lib/
├── core/                      # Core functionality and utilities
│   ├── notifications/          # Notification system implementation
│   ├── services/              # Core services (API, storage, etc.)
│   ├── constants/             # App constants and configurations
│   ├── utils/                 # Utility functions and helpers
│   ├── themes/                # App themes and styling
│   └── exceptions/            # Custom exception classes
│
├── presentation/              # UI layer (Clean Architecture)
│   ├── screens/               # App screens and pages
│   ├── widgets/               # Reusable UI components
│   ├── blocs/                 # Business Logic Components
│   └── navigation/            # Navigation configuration
│
├── domain/                    # Business logic layer
│   ├── entities/              # Business entities and models
│   ├── repositories/          # Repository interfaces
│   └── usecases/              # Business use cases
│
├── data/                      # Data layer
│   ├── models/                # Data models and DTOs
│   ├── repositories/          # Repository implementations
│   ├── datasources/           # Data sources (local, remote)
│   └── mappers/               # Data mapping utilities
│
├── main.dart                  # Application entry point
└── app.dart                   # Main app configuration
```

## 🔔 Notification System Structure

### Core Notification Components
```
lib/core/notifications/
├── services/                  # Notification services
│   ├── notification_service.dart      # Main notification service
│   ├── push_notification_service.dart # Push notification handling
│   ├── local_notification_service.dart # Local notification management
│   ├── background_service.dart         # Background processing
│   └── analytics_service.dart          # Notification analytics
│
├── models/                    # Notification data models
│   ├── notification.dart              # Base notification model
│   ├── notification_type.dart         # Notification type definitions
│   ├── notification_action.dart       # Notification action model
│   └── notification_settings.dart     # User preferences model
│
├── handlers/                  # Notification handlers
│   ├── notification_handler.dart      # Base notification handler
│   ├── download_handler.dart        # Download notification handler
│   ├── sync_handler.dart             # Sync notification handler
│   └── system_handler.dart           # System notification handler
│
├── repositories/              # Notification data repositories
│   ├── notification_repository.dart   # Notification data access
│   └── settings_repository.dart       # Settings management
│
└── utils/                     # Notification utilities
│   ├── notification_scheduler.dart     # Notification scheduling
│   ├── notification_formatter.dart     # Notification formatting
│   └── notification_validator.dart     # Input validation
```

## 📱 UI Components Structure

### Screen Organization
```
lib/presentation/screens/
├── home/                      # Home screen and components
│   ├── home_screen.dart       # Main home screen
│   ├── home_bloc.dart         # Home screen business logic
│   └── home_state.dart        # Home screen state management
│
├── notifications/             # Notification screens
│   ├── notification_list.dart        # Notification list view
│   ├── notification_detail.dart      # Notification detail view
│   ├── notification_settings.dart   # Notification settings
│   └── notification_analytics.dart # Analytics dashboard
│
├── player/                    # Media player screens
│   ├── player_screen.dart     # Main player interface
│   ├── playlist_screen.dart   # Playlist management
│   └── controls/              # Player control widgets
│
├── settings/                  # Settings screens
│   ├── settings_screen.dart   # Main settings
│   ├── notification_settings.dart   # Notification preferences
│   └── account_settings.dart  # Account management
│
└── onboarding/                # User onboarding
    ├── welcome_screen.dart    # Welcome screen
    ├── tutorial_screen.dart   # App tutorial
    └── permission_screen.dart # Permission requests
```

### Widget Components
```
lib/presentation/widgets/
├── common/                    # Common UI components
│   ├── app_bar.dart           # Custom app bar
│   ├── bottom_navigation.dart # Bottom navigation
│   ├── loading_indicator.dart # Loading animations
│   └── error_widget.dart      # Error display widget
│
├── notification/              # Notification widgets
│   ├── notification_card.dart      # Notification list item
│   ├── notification_badge.dart     # Notification badge
│   ├── notification_actions.dart   # Action buttons
│   └── notification_icon.dart      # Type-specific icons
│
├── player/                    # Player widgets
│   ├── player_controls.dart   # Playback controls
│   ├── progress_bar.dart     # Progress indicator
│   └── volume_control.dart   # Volume slider
│
└── theme/                     # Theme-related widgets
    ├── theme_switcher.dart   # Theme toggle
    └── custom_colors.dart    # Color definitions
```

## 🧪 Testing Structure

### Test Organization
```
test/
├── unit/                      # Unit tests
│   ├── services/              # Service layer tests
│   ├── repositories/          # Repository tests
│   ├── models/                # Model validation tests
│   └── utils/                 # Utility function tests
│
├── widget/                    # Widget tests
│   ├── screens/               # Screen widget tests
│   ├── components/            # Component widget tests
│   └── integration/           # Widget integration tests
│
└── mock/                      # Mock data and services
    ├── mock_services.dart     # Mock service implementations
    ├── mock_data.dart         # Test data fixtures
    └── mock_repositories.dart # Mock repository implementations
```

### Integration Tests
```
integration_test/
├── app_test.dart             # Complete app flow tests
├── notification_test.dart     # Notification system integration
├── player_test.dart          # Media player functionality
└── performance_test.dart     # Performance benchmarks
```

## 📊 Assets and Resources

### Asset Organization
```
assets/
├── images/                    # Application images
│   ├── logos/                # App logos and branding
│   ├── icons/                # UI icons
│   ├── backgrounds/          # Background images
│   └── placeholders/         # Placeholder images
│
├── fonts/                     # Custom fonts
│   ├── primary/              # Main application font
│   └── secondary/            # Secondary font family
│
├── animations/                # Animation files
│   ├── loading/              # Loading animations
│   └── transitions/          # Screen transition animations
│
└── data/                      # Static data files
    ├── sample_data.json      # Sample notification data
    └── configuration.json    # App configuration
```

## 🔧 Configuration Files

### Platform-Specific Configurations
```
android/
├── app/
│   ├── build.gradle          # Android build configuration
│   ├── google-services.json  # Firebase configuration
│   └── src/
│       ├── main/
│       │   ├── AndroidManifest.xml  # App permissions and configuration
│       │   ├── kotlin/             # Kotlin native code
│       │   └── res/                  # Android resources
│       └── debug/
│           └── AndroidManifest.xml   # Debug configuration
│
ios/
├── Runner/
│   ├── AppDelegate.swift     # iOS app delegate
│   ├── GoogleService-Info.plist # Firebase configuration
│   └── Info.plist            # iOS app configuration
│
└── Podfile                   # iOS dependencies
```

## 📋 Documentation Files

### Documentation Structure
```
docs/
├── ARCHITECTURE.md           # System architecture overview
├── NOTIFICATION_SYSTEM.md    # Notification system documentation
├── APK_BUILD_GUIDE.md        # APK building instructions
├── DEPLOYMENT_CHECKLIST.md   # Production deployment guide
├── REQUIREMENTS_FULFILLMENT_REVIEW.md # Requirements analysis
├── PROJECT_COMPLETION_REPORT.md # Project completion summary
├── VISUAL_INTEGRATION_GUIDE.md # Visual integration guide
├── GITHUB_UPLOAD_GUIDE.md    # GitHub upload instructions
├── APK_QUICK_REFERENCE.md    # Quick build reference
├── APK_TROUBLESHOOTING_GUIDE.md # Build troubleshooting
├── FIREBASE_SETUP_GUIDE.md   # Firebase configuration guide
└── API_DOCUMENTATION.md      # API documentation
```

## 🚀 Build and Deployment

### Build Scripts
```
scripts/
├── build_apk.bat            # Windows APK build script
├── build_apk.sh             # Unix APK build script
├── upload_to_github.bat     # GitHub upload script
├── upload_to_github.ps1     # PowerShell upload script
├── setup_firebase.bat       # Firebase setup script
└── run_tests.bat            # Test execution script
```

## 🔍 Key Files Overview

### Essential Files for Understanding the Project

| File | Purpose | Location |
|------|---------|----------|
| `main.dart` | Application entry point | `lib/main.dart` |
| `app.dart` | Main app configuration | `lib/app.dart` |
| `notification_service.dart` | Core notification service | `lib/core/notifications/services/notification_service.dart` |
| `home_screen.dart` | Main app screen | `lib/presentation/screens/home/home_screen.dart` |
| `pubspec.yaml` | Project dependencies | `pubspec.yaml` |
| `README.md` | Project overview | `README.md` |

### Configuration Files

| File | Purpose | Location |
|------|---------|----------|
| `google-services.json` | Firebase Android config | `android/app/google-services.json` |
| `GoogleService-Info.plist` | Firebase iOS config | `ios/Runner/GoogleService-Info.plist` |
| `build.gradle` | Android build config | `android/app/build.gradle` |
| `Info.plist` | iOS app configuration | `ios/Runner/Info.plist` |

## 🎯 Navigation Flow

### Main Navigation Structure
```
App Launch
    ↓
Splash Screen
    ↓
Onboarding (First-time users)
    ↓
Login/Authentication
    ↓
Home Screen (Main Navigation)
    ├── Player Tab
    ├── Notifications Tab
    ├── Settings Tab
    └── Profile Tab
```

### Notification Flow
```
Notification Received
    ↓
Notification Service
    ├── Push Notification → Firebase
    ├── Local Notification → Local Service
    └── Background Task → WorkManager
    ↓
User Interaction
    ├── Tap → Notification Detail
    ├── Action → Specific Handler
    └── Dismiss → Analytics
```

## 📊 Data Flow

### Clean Architecture Data Flow
```
UI Layer (Presentation)
    ↓ (User Actions)
Business Logic (Domain)
    ↓ (Business Rules)
Data Layer (Repositories)
    ↓ (Data Operations)
Data Sources (Local/Remote)
    ↓ (Data Storage)
Database/API
```

This structure ensures:
- **Separation of Concerns**: Each layer has a specific responsibility
- **Testability**: Easy to test each layer independently
- **Maintainability**: Changes in one layer don't affect others
- **Scalability**: Easy to add new features and components

## 🔧 Development Guidelines

### File Naming Conventions
- **Screens**: `*_screen.dart` (e.g., `home_screen.dart`)
- **Widgets**: `*_widget.dart` (e.g., `notification_card_widget.dart`)
- **Services**: `*_service.dart` (e.g., `notification_service.dart`)
- **Models**: `*.dart` (e.g., `notification.dart`)
- **Repositories**: `*_repository.dart` (e.g., `notification_repository.dart`)
- **Tests**: `*_test.dart` (e.g., `notification_service_test.dart`)

### Code Organization Principles
1. **Single Responsibility**: Each file/class should have one purpose
2. **DRY (Don't Repeat Yourself)**: Reuse code through composition
3. **KISS (Keep It Simple)**: Simple solutions over complex ones
4. **SOLID Principles**: Follow object-oriented design principles
5. **Clean Code**: Write readable and maintainable code

This structure provides a solid foundation for the Rose Player application with a comprehensive notification system, following Flutter best practices and clean architecture principles.