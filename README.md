# Sales Order Mobile App

A Flutter mobile application for managing sales orders with API integration and responsive UI.

## Features

- **User Authentication**: Login with email and password
- **API Integration**: Connected to backend API for authentication
- **Responsive Design**: Works seamlessly on phones and tablets
- **User-Friendly Interface**: Clean and intuitive UI
- **Token Management**: Secure token storage using SharedPreferences
- **Error Handling**: Comprehensive error handling and user feedback

## Project Structure

```
sales_order_mobile/
├── lib/
│   ├── main.dart                 # App entry point
│   ├── theme/
│   │   └── app_theme.dart       # Theme configuration
│   ├── models/
│   │   ├── user_model.dart
│   │   ├── sales_order_model.dart
│   │   └── distributor_model.dart
│   ├── services/
│   │   └── api_service.dart     # API communication
│   ├── providers/
│   │   └── auth_provider.dart   # Authentication state management
│   └── screens/
│       ├── login_screen.dart    # Login page
│       └── home_screen.dart     # Home/Dashboard page
├── android/                      # Android native code
├── ios/                          # iOS native code
├── pubspec.yaml                  # Dependencies
├── .env                          # Environment variables
└── README.md                     # This file
```

## Setup Instructions

### Prerequisites
- Flutter SDK (3.0.0 or higher)
- Dart SDK
- Android Studio or Xcode (for emulator)

### Installation

1. **Navigate to project directory**
   ```bash
   cd sales_order_mobile
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure API endpoint**
   - Edit `.env` file with your API base URL
   ```
   API_BASE_URL=http://your-api-url/api
   API_TIMEOUT=30
   ```

4. **Run the app**
   ```bash
   flutter run
   ```

## API Endpoints Used

### Authentication
- **POST** `/auth/login` - User login
  - Request: `{ email, password }`
  - Response: `{ success, data: { token, user } }`

## Dependencies

- **http**: HTTP client for API calls
- **provider**: State management
- **shared_preferences**: Local data storage
- **flutter_dotenv**: Environment variables
- **intl**: Internationalization
- **connectivity_plus**: Network connectivity
- **cupertino_icons**: iOS-style icons

## Theme

The app uses a custom theme with:
- Primary Color: `#2563eb` (Blue)
- Accent Color: `#10b981` (Green)
- Error Color: `#ef4444` (Red)
- Background: `#F8F9FA` (Light Gray)

## Authentication Flow

1. User enters email and password on login screen
2. App sends credentials to backend API
3. Backend returns JWT token and user data
4. Token is stored securely in SharedPreferences
5. Token is included in all subsequent API requests
6. On logout, token is cleared and user returns to login screen

## Responsive Design

The app adapts to different screen sizes:
- **Small screens** (< 600px): Single column layout, adjusted padding
- **Large screens** (≥ 600px): Multi-column layout, increased spacing

## Error Handling

- Network errors are caught and displayed to user
- API errors are parsed and shown in snackbars
- Form validation for email and password
- Loading states during API calls

## Future Enhancements

- [ ] Sales order creation and management
- [ ] Distributor list and details
- [ ] Product catalog
- [ ] Order history and tracking
- [ ] Offline support
- [ ] Push notifications
- [ ] Dark mode
- [ ] Multi-language support

## Testing

### Demo Credentials
- Email: `admin@example.com`
- Password: `password123`

## Troubleshooting

### API Connection Issues
- Verify API_BASE_URL in .env file
- Check if backend server is running
- Ensure device/emulator can reach the API

### Build Issues
- Run `flutter clean` and `flutter pub get`
- Check Flutter version: `flutter --version`
- Update dependencies: `flutter pub upgrade`

## License

This project is part of the Sales Order Tracking System.
