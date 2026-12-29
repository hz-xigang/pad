import 'dart:convert';

/// U8 旧库存打标明细实体（对应后端 U8StockTagDetailDto）
class U8StockTagDetail {
  const U8StockTagDetail({
    this.id,
    this.tagId,
    this.u8StockId,
    this.erpOrderNo,
    this.inventoryCode,
    this.inventoryName,
    this.qty,
  });

  final String? id;
  final String? tagId;
  final String? u8StockId;
  final String? erpOrderNo;
  final String? inventoryCode;
  final String? inventoryName;
  final double? qty;

  factory U8StockTagDetail.fromJson(Map<String, dynamic> json) {
    return U8StockTagDetail(
      id: _asString(json['id']),
      tagId: _asString(json['tagId']),
      u8StockId: _asString(json['u8StockId']),
      erpOrderNo: _asString(json['erpOrderNo']),
      inventoryCode: _asString(json['inventoryCode']),
      inventoryName: _asString(json['inventoryName']),
      qty: _asDouble(json['qty']),
    );
  }
}

/// U8 旧库存打标单实体（对应后端 U8StockTagDto）
class U8StockTag {
  const U8StockTag({
    this.id,
    this.tagNo,
    this.qty,
    this.userId,
    this.realName,
    this.createTime,
    this.details = const [],
  });

  final String? id;
  final String? tagNo;
  final double? qty;
  final String? userId;
  final String? realName;
  final DateTime? createTime;
  final List<U8StockTagDetail> details;

  factory U8StockTag.fromJson(Map<String, dynamic> json) {
    final rawDetails = json['details'];
    final List<U8StockTagDetail> details = rawDetails is List
        ? rawDetails
            .whereType<Map>()
            .map((e) => U8StockTagDetail.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : const [];

    return U8StockTag(
      id: _asString(json['id']),
      tagNo: _asString(json['tagNo']),
      qty: _asDouble(json['qty']),
      userId: _asString(json['userId']),
      realName: _asString(json['realName']),
      createTime: _asDateTime(json['createTime']),
      details: details,
    );
  }

  static List<U8StockTag> listFromDynamic(dynamic data) {
    if (data == null) return [];
    final dynamic decoded = data is String ? jsonDecode(data) : data;
    if (decoded is List) {
      return decoded
          .whereType<Map>()
          .map((e) => U8StockTag.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return [];
  }
}

String? _asString(dynamic value) {
  if (value == null) return null;
  final str = value.toString();
  return str.isEmpty ? null : str;
}

double? _asDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

DateTime? _asDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  return DateTime.tryParse(value.toString());
}
