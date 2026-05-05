class AppConstants {
  // API Endpoints
  static const String loginEndpoint = '/auth/login';
  static const String logoutEndpoint = '/auth/logout';
  static const String getUserEndpoint = '/auth/me';
  static const String getSalesOrdersEndpoint = '/sales-orders';
  static const String getDistributorsEndpoint = '/distributors';
  static const String getProductsEndpoint = '/products';

  // Storage Keys
  static const String tokenKey = 'auth_token';
  static const String userKey = 'user_data';
  static const String lastSyncKey = 'last_sync';

  // Validation
  static const int minPasswordLength = 6;
  static const int maxPasswordLength = 50;

  // Timeouts
  static const int apiTimeout = 30;
  static const int connectionTimeout = 15;

  // Pagination
  static const int pageSize = 20;
  static const int initialPage = 1;

  // Status
  static const String statusPending = 'PENDING';
  static const String statusApproved = 'APPROVED';
  static const String statusCompleted = 'COMPLETED';
  static const String statusRejected = 'REJECTED';
}
