import 'package:dio/dio.dart';

import '../entity/u8_stock.dart';
import 'ApiClient.dart';

/// 用友旧库存接口
class U8StockApi {
  U8StockApi._();

  static const String _basePath = '/api/u8/stock';

  /// 按 ERP 单号和库位 ID（均可为空）查询用友旧库存列表
  static Future<List<U8Stock>> list({
    String? erpOrderNo,
    String? locId,
    CancelToken? cancelToken,
  }) async {
    final queryParameters = <String, dynamic>{};
    final cleanOrderNo = erpOrderNo?.trim();
    if (cleanOrderNo != null && cleanOrderNo.isNotEmpty) {
      queryParameters['erpOrderNo'] = cleanOrderNo;
    }
    final cleanLocId = locId?.trim();
    if (cleanLocId != null && cleanLocId.isNotEmpty) {
      queryParameters['locId'] = cleanLocId;
    }

    final dynamic res = await ApiClient.instance.get(
      '$_basePath/list',
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
      cancelToken: cancelToken,
    );
    return U8Stock.listFromDynamic(res);
  }
}
