abstract final class DbConstants {
  static const String databaseName = 'orders.db';
  static const int databaseVersion = 1;

  static const String pragmaForeignKeysOn = 'PRAGMA foreign_keys = ON';

  static const String tableOrders = 'orders';
  static const String tableOrderItems = 'order_items';
  static const String tableProducts = 'products';

  static const String colOrderId = 'id';
  static const String colOrderUserId = 'userId';
  static const String colOrderTotalAmount = 'totalAmount';
  static const String colOrderStatus = 'status';
  static const String colOrderCreatedAt = 'createdAt';

  static const String colItemId = 'id';
  static const String colItemOrderId = 'orderId';
  static const String colItemProductId = 'productId';
  static const String colItemQuantity = 'quantity';
  static const String colItemPrice = 'price';

  static const String colProductId = 'id';
  static const String colProductName = 'name';
  static const String colProductPrice = 'price';
  static const String colProductStock = 'stock';

  static const String idxOrderUser = 'idx_order_user';
  static const String idxItemOrder = 'idx_item_order';
  static const String idxItemProduct = 'idx_item_product';

  static const String aliasItemsCount = 'itemsCount';
  static const String aliasProductName = 'productName';
  static const String aliasTotalSold = 'totalSold';
  static const String aliasRevenue = 'revenue';
  static const String aliasTotal = 'total';
  static const String aliasPending = 'pending';
  static const String aliasCompleted = 'completed';
  static const String aliasCancelled = 'cancelled';
}
