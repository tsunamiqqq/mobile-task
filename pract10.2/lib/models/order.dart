import '../constants/db_constants.dart';
import 'order_item.dart';

class Order {
  final int? id;
  final int userId;
  final double totalAmount;
  final String status;
  final DateTime createdAt;

  const Order({
    this.id,
    required this.userId,
    required this.totalAmount,
    required this.status,
    required this.createdAt,
  });

  Order copyWith({
    int? id,
    int? userId,
    double? totalAmount,
    String? status,
    DateTime? createdAt,
  }) {
    return Order(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      totalAmount: totalAmount ?? this.totalAmount,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) DbConstants.colOrderId: id,
      DbConstants.colOrderUserId: userId,
      DbConstants.colOrderTotalAmount: totalAmount,
      DbConstants.colOrderStatus: status,
      DbConstants.colOrderCreatedAt: createdAt.toIso8601String(),
    };
  }

  factory Order.fromMap(Map<String, dynamic> map) {
    return Order(
      id: map[DbConstants.colOrderId] as int?,
      userId: (map[DbConstants.colOrderUserId] as num).toInt(),
      totalAmount: (map[DbConstants.colOrderTotalAmount] as num).toDouble(),
      status: map[DbConstants.colOrderStatus] as String,
      createdAt: DateTime.parse(map[DbConstants.colOrderCreatedAt] as String),
    );
  }
}

class OrderSummary {
  final Order order;
  final int itemsCount;

  const OrderSummary({
    required this.order,
    required this.itemsCount,
  });

  factory OrderSummary.fromMap(Map<String, dynamic> map) {
    return OrderSummary(
      order: Order.fromMap(map),
      itemsCount: (map[DbConstants.aliasItemsCount] as num?)?.toInt() ?? 0,
    );
  }
}

class OrderDetails {
  final Order order;
  final int itemsCount;
  final List<OrderItemDetail> items;

  const OrderDetails({
    required this.order,
    required this.itemsCount,
    required this.items,
  });
}

class SalesStats {
  final double revenue;
  final int totalOrders;
  final int pendingOrders;
  final int completedOrders;
  final int cancelledOrders;

  const SalesStats({
    required this.revenue,
    required this.totalOrders,
    required this.pendingOrders,
    required this.completedOrders,
    required this.cancelledOrders,
  });

  static const empty = SalesStats(
    revenue: 0.0,
    totalOrders: 0,
    pendingOrders: 0,
    completedOrders: 0,
    cancelledOrders: 0,
  );
}
