import '../constants/db_constants.dart';

class OrderItem {
  final int? id;
  final int orderId;
  final int productId;
  final int quantity;
  final double price;

  const OrderItem({
    this.id,
    required this.orderId,
    required this.productId,
    required this.quantity,
    required this.price,
  });

  double get subtotal => price * quantity;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) DbConstants.colItemId: id,
      DbConstants.colItemOrderId: orderId,
      DbConstants.colItemProductId: productId,
      DbConstants.colItemQuantity: quantity,
      DbConstants.colItemPrice: price,
    };
  }

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      id: map[DbConstants.colItemId] as int?,
      orderId: (map[DbConstants.colItemOrderId] as num).toInt(),
      productId: (map[DbConstants.colItemProductId] as num).toInt(),
      quantity: (map[DbConstants.colItemQuantity] as num).toInt(),
      price: (map[DbConstants.colItemPrice] as num).toDouble(),
    );
  }
}

class OrderItemRequest {
  final int productId;
  final int quantity;

  const OrderItemRequest({
    required this.productId,
    required this.quantity,
  });
}

class OrderItemDetail {
  final OrderItem item;
  final String productName;

  const OrderItemDetail({
    required this.item,
    required this.productName,
  });

  factory OrderItemDetail.fromMap(Map<String, dynamic> map) {
    return OrderItemDetail(
      item: OrderItem.fromMap(map),
      productName: map[DbConstants.aliasProductName] as String,
    );
  }
}
