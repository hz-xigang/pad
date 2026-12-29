import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../entity/u8_stock_tag.dart';
import '../provider/TokenProvider.dart';
import 'ApiClient.dart';
import 'ApiException.dart';
import 'ProdTagApi.dart';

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

/// U8 旧库存打标接口
class U8StockTagApi {
  U8StockTagApi._();

  static const String _basePath = '/api/u8/stock/tag';

  /// 新增 U8 打标单并返回条码标签 PDF（或 JSON 提示）。
  static Future<AddTagResult> add(
    List<U8StockTagAddItem> items, {
    CancelToken? cancelToken,
  }) async {
    final loginUser = await TokenProvider.getLoginUser();
    final String token = loginUser?.token.trim() ?? '';

    try {
      final Response<List<int>> response =
          await ApiClient.instance.dio.post<List<int>>(
        '$_basePath/add',
        data: {
          'items': items.map((e) => e.toJson()).toList(),
        },
        options: Options(
          contentType: Headers.jsonContentType,
          responseType: ResponseType.bytes,
          headers: <String, dynamic>{
            'Authorization': 'Bearer $token',
          },
        ),
        cancelToken: cancelToken,
      );

      final List<int> bytes = response.data ?? const <int>[];
      final String contentType =
          (response.headers.value(Headers.contentTypeHeader) ?? '')
              .toLowerCase();

      if (contentType.contains('pdf') || _looksLikePdf(bytes)) {
        return AddTagResult.pdf(Uint8List.fromList(bytes));
      }

      return AddTagResult.json(_tryDecodeJson(bytes));
    } on DioException catch (e) {
      throw _buildApiException(e);
    }
  }

  /// 查询 U8 旧库存打标单列表：/api/u8/stock/tag/list
  static Future<List<U8StockTag>> list({
    String? tagNo,
    String? erpOrderNo,
    String? startDate,
    String? endDate,
    CancelToken? cancelToken,
  }) async {
    final queryParameters = <String, dynamic>{};
    if (tagNo != null && tagNo.trim().isNotEmpty) {
      queryParameters['tagNo'] = tagNo.trim();
    }
    if (erpOrderNo != null && erpOrderNo.trim().isNotEmpty) {
      queryParameters['erpOrderNo'] = erpOrderNo.trim();
    }
    if (startDate != null && startDate.trim().isNotEmpty) {
      queryParameters['startDate'] = startDate.trim();
    }
    if (endDate != null && endDate.trim().isNotEmpty) {
      queryParameters['endDate'] = endDate.trim();
    }

    final dynamic res = await ApiClient.instance.get(
      '$_basePath/list',
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
      cancelToken: cancelToken,
    );
    return U8StockTag.listFromDynamic(res);
  }

  /// 补打 U8 旧库存条码标签 PDF：/api/u8/stock/tag/reprint/{id}
  static Future<AddTagResult> reprint(
    String id, {
    String? tempId,
    CancelToken? cancelToken,
  }) async {
    final loginUser = await TokenProvider.getLoginUser();
    final String token = loginUser?.token.trim() ?? '';

    try {
      final Response<List<int>> response =
          await ApiClient.instance.dio.get<List<int>>(
        '$_basePath/reprint/${id.trim()}',
        queryParameters: (tempId != null && tempId.trim().isNotEmpty)
            ? <String, dynamic>{'tempId': tempId.trim()}
            : null,
        options: Options(
          contentType: Headers.jsonContentType,
          responseType: ResponseType.bytes,
          headers: <String, dynamic>{
            'Authorization': 'Bearer $token',
          },
        ),
        cancelToken: cancelToken,
      );

      final List<int> bytes = response.data ?? const <int>[];
      final String contentType =
          (response.headers.value(Headers.contentTypeHeader) ?? '')
              .toLowerCase();

      if (contentType.contains('pdf') || _looksLikePdf(bytes)) {
        return AddTagResult.pdf(Uint8List.fromList(bytes));
      }

      return AddTagResult.json(_tryDecodeJson(bytes));
    } on DioException catch (e) {
      throw _buildApiException(e);
    }
  }

  static ApiException _buildApiException(DioException e) {
    final dynamic raw = e.response?.data;
    String? message;
    if (raw is List<int>) {
      final Map<String, dynamic>? jsonMap = _tryDecodeJson(raw);
      message = jsonMap?['message']?.toString() ?? jsonMap?['msg']?.toString();
    }
    return ApiException(
      message: message ?? e.message ?? '网络请求失败',
      statusCode: e.response?.statusCode,
      rawResponse: raw,
    );
  }

  static bool _looksLikePdf(List<int> bytes) {
    return bytes.length >= 4 &&
        bytes[0] == 0x25 && // %
        bytes[1] == 0x50 && // P
        bytes[2] == 0x44 && // D
        bytes[3] == 0x46; // F
  }

  static Map<String, dynamic>? _tryDecodeJson(List<int> bytes) {
    if (bytes.isEmpty) return null;
    try {
      final dynamic decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {
      // 解析失败时返回 null，交由调用方处理。
    }
    return null;
  }
}
