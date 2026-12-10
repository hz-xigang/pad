import 'package:dio/dio.dart';

import 'ApiClient.dart';

/// 新增 U8 打标单明细请求项
class U8StockTagAddItem {
  const U8StockTagAddItem({
    required this.u8StockId,
    required this.qty,
  });

  final String u8StockId;
  final double qty;

  Map<String, dynamic> toJson() {
    return {
      'u8StockId': u8StockId,
      'qty': qty,
    };
  }
}

/// 新增 U8 打标单返回结果
class U8StockTagAddResult {
  const U8StockTagAddResult({
    this.id,
    this.tagNo,
    this.qty,
  });

  final String? id;
  final String? tagNo;
  final double? qty;

  factory U8StockTagAddResult.fromDynamic(dynamic data) {
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      final rawQty = map['qty'];
      double? parsedQty;
      if (rawQty is num) {
        parsedQty = rawQty.toDouble();
      } else if (rawQty != null) {
        parsedQty = double.tryParse(rawQty.toString());
      }
      return U8StockTagAddResult(
        id: map['id']?.toString(),
        tagNo: map['tagNo']?.toString(),
        qty: parsedQty,
      );
    }
    return const U8StockTagAddResult();
  }
}

/// U8 旧库存打标接口
class U8StockTagApi {
  U8StockTagApi._();

  static const String _basePath = '/api/u8/stock/tag';

  /// 新增 U8 打标单
  static Future<U8StockTagAddResult> add(
    List<U8StockTagAddItem> items, {
    CancelToken? cancelToken,
  }) async {
    final dynamic res = await ApiClient.instance.post(
      '$_basePath/add',
      data: {
        'items': items.map((e) => e.toJson()).toList(),
      },
      cancelToken: cancelToken,
    );
    return U8StockTagAddResult.fromDynamic(res);
  }
}
