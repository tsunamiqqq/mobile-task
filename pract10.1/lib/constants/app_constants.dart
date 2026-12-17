abstract final class AppConstants {
  static const String appTitle = 'Каталог продуктів';
  static const String currencySymbol = '₴';

  static const int defaultLowStockThreshold = 5;

  static const List<int> lowStockThresholdOptions = [3, 5, 10, 20];

  static const Map<String, double> priceMultiplierPresets = {
    '-15%': 0.85,
    '-10%': 0.90,
    '+5%': 1.05,
    '+10%': 1.10,
    '+20%': 1.20,
  };
}
