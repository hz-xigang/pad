import 'dart:convert';

/// 用友旧库存实体（对应后端 U8StockDto）
class U8Stock {
  const U8Stock({
    this.id,
    this.erpOrderNo,
    this.inventoryCode,
    this.inventoryName,
    this.locCode,
    this.locId,
    this.qty,
  });

  final String? id;
  final String? erpOrderNo;
  final String? inventoryCode;
  final String? inventoryName;
  final String? locCode;
  final String? locId;
  final double? qty;

  factory U8Stock.fromJson(Map<String, dynamic> json) {
    return U8Stock(
      id: _asString(json['id']),
      erpOrderNo: _asString(json['erpOrderNo']),
      inventoryCode: _asString(json['inventoryCode']),
      inventoryName: _asString(json['inventoryName']),
      locCode: _asString(json['locCode']),
      locId: _asString(json['locId']),
      qty: _asDouble(json['qty']),
    );
  }

  static List<U8Stock> listFromDynamic(dynamic data) {
    if (data == null) return [];
    final dynamic decoded = data is String ? jsonDecode(data) : data;
    if (decoded is List) {
      return decoded
          .whereType<Map>()
          .map((e) => U8Stock.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return [];
  }

  static String? _asString(dynamic value) {
    if (value == null) return null;
    final str = value.toString();
    return str.isEmpty ? null : str;
  }

  static double? _asDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}
