import 'package:flutter/material.dart';

import '../../../entity/file_temp.dart';
import '../../../entity/u8_stock_tag.dart';
import '../../../http/ApiException.dart';
import '../../../http/FileTempApi.dart';
import '../../../http/U8StockTagApi.dart';
import '../../../util/feedback_util.dart';
import '../../../util/printer/print_service.dart';

class OldStockTagListState extends ChangeNotifier {
  String _tagNo = '';
  String _erpOrderNo = '';
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 7));
  DateTime _endDate = DateTime.now();

  List<U8StockTag> _list = [];
  List<FileTemp> _templates = [];
  bool _loading = false;

  String get tagNo => _tagNo;
  String get erpOrderNo => _erpOrderNo;
  DateTime get startDate => _startDate;
  DateTime get endDate => _endDate;
  List<U8StockTag> get list => _list;
  bool get loading => _loading;

  void setTagNo(String value) => _tagNo = value;
  void setErpOrderNo(String value) => _erpOrderNo = value;

  void setStartDate(DateTime date) {
    _startDate = date;
    notifyListeners();
  }

  void setEndDate(DateTime date) {
    _endDate = date;
    notifyListeners();
  }

  String _formatDateParam(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// 查询 U8 打标单列表
  Future<void> search() async {
    _loading = true;
    notifyListeners();
    try {
      _list = await U8StockTagApi.list(
        tagNo: _tagNo,
        erpOrderNo: _erpOrderNo,
        startDate: _formatDateParam(_startDate),
        endDate: _formatDateParam(_endDate),
      );
    } on ApiException catch (e) {
      FeedbackUtil.showError('查询失败：${e.message}');
    } catch (e) {
      FeedbackUtil.showError('查询失败：$e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// 重置筛选条件并重新查询
  void reset() {
    _tagNo = '';
    _erpOrderNo = '';
    _startDate = DateTime.now().subtract(const Duration(days: 7));
    _endDate = DateTime.now();
    _list = [];
    notifyListeners();
    search();
  }

  /// 加载旧库存打标模板列表（type=2）
  Future<List<FileTemp>> ensureTemplatesLoaded() async {
    if (_templates.isNotEmpty) return _templates;
    try {
      _templates = await FileTempApi.list(type: 2);
    } catch (_) {
      // 错误提示由 ApiClient 统一处理
    }
    return _templates;
  }

  /// 补打 U8 旧库存标签
  Future<void> handleReprint(U8StockTag tag, {String? tempId}) async {
    final tagId = tag.id?.trim();
    if (tagId == null || tagId.isEmpty) {
      FeedbackUtil.showError('打标单 ID 无效，无法补打');
      return;
    }

    FeedbackUtil.showLoading('正在获取打印数据...');
    try {
      final result = await U8StockTagApi.reprint(tagId, tempId: tempId);

      if (result.needsPrint && result.pdfBytes != null) {
        FeedbackUtil.showLoading('正在发送至打印机...');
        final printResult =
            await PrintService().printPdf(pdfBytes: result.pdfBytes!);
        if (printResult.success) {
          FeedbackUtil.showSuccess('补打成功');
        } else {
          FeedbackUtil.showError('打印失败：${printResult.errorMessage ?? '未知错误'}');
        }
      } else {
        FeedbackUtil.showSuccess(result.message ?? '无需打印');
      }
    } on ApiException catch (e) {
      FeedbackUtil.showError('补打请求失败：${e.message}');
    } catch (e) {
      FeedbackUtil.showError('补打失败：$e');
    }
  }
}
