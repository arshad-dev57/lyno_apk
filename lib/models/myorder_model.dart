class MyOrdersModel {
  final bool success;
  final List<MyOrder> data;
  final int total;

  MyOrdersModel({
    required this.success,
    required this.data,
    required this.total,
  });

  factory MyOrdersModel.fromJson(Map<String, dynamic> json) {
    return MyOrdersModel(
      success: json['success'] ?? false,
      data: (json['data'] as List<dynamic>? ?? [])
          .map((e) => MyOrder.fromJson(e))
          .toList(),
      total: json['total'] ?? 0,
    );
  }
}

class MyOrder {
  final String id;
  final String user;
  final List<OrderItem> items;
  final num subTotal;
  final num discount;
  final num tax;
  final num deliveryFee;
  final num serviceFee;
  final num grandTotal;
  final String currency;
  final Address address;
  final Payment payment;
  final String status;
  final List<StatusHistory> statusHistory;
  final num walletUsed;
  final String orderNo;
  final DateTime createdAt;
  final DateTime updatedAt;

  MyOrder({
    required this.id,
    required this.user,
    required this.items,
    required this.subTotal,
    required this.discount,
    required this.tax,
    required this.deliveryFee,
    required this.serviceFee,
    required this.grandTotal,
    required this.currency,
    required this.address,
    required this.payment,
    required this.status,
    required this.statusHistory,
    required this.walletUsed,
    required this.orderNo,
    required this.createdAt,
    required this.updatedAt,
  });

  factory MyOrder.fromJson(Map<String, dynamic> j) {
    return MyOrder(
      id: j['_id'] ?? '',
      user: j['user'] ?? '',
      items: (j['items'] as List<dynamic>? ?? [])
          .map((x) => OrderItem.fromJson(x))
          .toList(),
      subTotal: j['subTotal'] ?? 0,
      discount: j['discount'] ?? 0,
      tax: j['tax'] ?? 0,
      deliveryFee: j['deliveryFee'] ?? 0,
      serviceFee: j['serviceFee'] ?? 0,
      grandTotal: j['grandTotal'] ?? 0,
      currency: j['currency'] ?? '\$',
      address: Address.fromJson(j['address'] ?? {}),
      payment: Payment.fromJson(j['payment'] ?? {}),
      status: j['status'] ?? 'pending',
      statusHistory: (j['statusHistory'] as List<dynamic>? ?? [])
          .map((x) => StatusHistory.fromJson(x))
          .toList(),
      walletUsed: j['walletUsed'] ?? 0,
      orderNo: j['orderNo'] ?? '',
      createdAt: DateTime.tryParse(j['createdAt'] ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(j['updatedAt'] ?? '') ?? DateTime.now(),
    );
  }
}

class OrderItem {
  final String product;
  final String title;
  final String sku;
  final String image;
  final num priceSale;
  final num priceMrp;
  final String currency;
  final int qty;

  OrderItem({
    required this.product,
    required this.title,
    required this.sku,
    required this.image,
    required this.priceSale,
    required this.priceMrp,
    required this.currency,
    required this.qty,
  });

  factory OrderItem.fromJson(Map<String, dynamic> j) {
    return OrderItem(
      product: j['product'] ?? '',
      title: j['title'] ?? '',
      sku: j['sku'] ?? '',
      image: j['image'] ?? '',
      priceSale: j['priceSale'] ?? 0,
      priceMrp: j['priceMrp'] ?? 0,
      currency: j['currency'] ?? '\$',
      qty: j['qty'] ?? 0,
    );
  }
}

class Address {
  final String name;
  final String phone;
  final String line1;
  final String line2;
  final String city;
  final String state;
  final String country;

  Address({
    required this.name,
    required this.phone,
    required this.line1,
    required this.line2,
    required this.city,
    required this.state,
    required this.country,
  });

  factory Address.fromJson(Map<String, dynamic> j) {
    return Address(
      name: j['name'] ?? '',
      phone: j['phone'] ?? '',
      line1: j['line1'] ?? '',
      line2: j['line2'] ?? '',
      city: j['city'] ?? '',
      state: j['state'] ?? '',
      country: j['country'] ?? 'PK',
    );
  }
}

class Payment {
  final String method;
  final String status;

  Payment({required this.method, required this.status});

  factory Payment.fromJson(Map<String, dynamic> j) {
    return Payment(
      method: j['method'] ?? 'cod',
      status: j['status'] ?? 'pending',
    );
  }
}

class StatusHistory {
  final String status;
  final String note;
  final DateTime at;

  StatusHistory({required this.status, required this.note, required this.at});

  factory StatusHistory.fromJson(Map<String, dynamic> j) {
    return StatusHistory(
      status: j['status'] ?? '',
      note: j['note'] ?? '',
      at: DateTime.tryParse(j['at'] ?? '') ?? DateTime.now(),
    );
  }
}
