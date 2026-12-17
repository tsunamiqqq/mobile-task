abstract final class AppConstants {
  static const String appTitle = 'Система замовлень';
  static const String currencySymbol = '₴';

  static const String statusPending = 'pending';
  static const String statusCompleted = 'completed';
  static const String statusCancelled = 'cancelled';

  static const int defaultTopProductsLimit = 5;
  static const int defaultLowStockThreshold = 5;
  static const int defaultUserId = 1;

  static const List<int> availableUserIds = [1, 2, 3, 4, 5];

  static String statusLabel(String status) {
    switch (status) {
      case statusPending:
        return 'Очікує';
      case statusCompleted:
        return 'Завершено';
      case statusCancelled:
        return 'Скасовано';
      default:
        return status;
    }
  }
}
