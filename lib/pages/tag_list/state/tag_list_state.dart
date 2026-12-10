import 'package:flutter/material.dart';
import 'package:hz_xg_pad/http/FileTempApi.dart';
import 'package:hz_xg_pad/http/ProdTagApi.dart';
import 'package:hz_xg_pad/util/feedback_util.dart';
import 'package:hz_xg_pad/util/printer/print_service.dart';

import '../../../entity/file_temp.dart';
import '../../../entity/prod_tag.dart';
import '../../../http/ApiException.dart';

class TagListState extends ChangeNotifier {
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 7));
  DateTime _endDate = DateTime.now();
  String _prodNo = '';
  String _customerCode = '';
  String _inventoryName = '';
  List<ProdTag> _list = [];
  List<FileTemp> _templates = [];
  bool _loading = false;

  DateTime get startDate => _startDate;
  DateTime get endDate => _endDate;
  String get prodNo => _prodNo;
  String get customerCode => _customerCode;
  String get inventoryName => _inventoryName;
  List<ProdTag> get list => _list;
  bool get loading => _loading;

  static String _p(int v) => v.toString().padLeft(2, '0');

  static String _fmtApi(DateTime d) =>
      '${d.year}-${_p(d.month)}-${_p(d.day)}';

  void setStartDate(DateTime date) {
    _startDate = date;
    notifyListeners();
  }

  void setEndDate(DateTime date) {
    _endDate = date;
    notifyListeners();
  }

  void setProdNo(String value) {
    _prodNo = value;
  }

  void setCustomerCode(String value) {
    _customerCode = value;
  }

  void setInventoryName(String value) {
    _inventoryName = value;
  }

  Future<void> search() async {
    _loading = true;
    notifyListeners();

    try {
      final req = {
        "startDate": _fmtApi(_startDate),
        "endDate": _fmtApi(_endDate),
        "prodNo": _prodNo,
        "customerCode": _customerCode,
        "inventoryName": _inventoryName,
      };

      final result = await ProdTagApi.list(req);
      _list = result;
    } catch (e) {
      FeedbackUtil.showError('查询失败：${e.toString()}');
      _list = [];
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void reset() {
    _prodNo = '';
    _customerCode = '';
    _inventoryName = '';
    _startDate = DateTime.now().subtract(const Duration(days: 7));
    _endDate = DateTime.now();
    _list = [];
    notifyListeners();
    search();
  }

  /// 确保已加载纸箱打印模板列表（type=1）
  Future<List<FileTemp>> ensureTemplatesLoaded() async {
    if (_templates.isNotEmpty) return _templates;
    try {
      _templates = await FileTempApi.list(type: 1);
    } catch (_) {
      // 错误提示由 ApiClient 统一处理
    }
    return _templates;
  }

  /// 补打标签
  Future<void> handleReprint(ProdTag tag, {String? tempId}) async {
    final tagId = tag.id;
    if (tagId == null) {
      FeedbackUtil.showError('标签ID无效，无法补打');
      return;
    }

    FeedbackUtil.showLoading('正在获取打印数据...');
    try {
      final result = await ProdTagApi.reprint(tagId, tempId: tempId);

      if (result.needsPrint && result.pdfBytes != null) {
        FeedbackUtil.showLoading('正在发送至打印机...');
        final printResult = await PrintService().printPdf(pdfBytes: result.pdfBytes!);
        if (printResult.success) {
          FeedbackUtil.showSuccess('补打成功');
        } else {
          FeedbackUtil.showError('打印失败：${printResult.errorMessage}');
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

  void handleVoid(ProdTag tag) {
    // TODO: 调用作废接口
    FeedbackUtil.showError('作废功能待实现');
  }
}
