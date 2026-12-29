import 'package:flutter/foundation.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

import '../../../entity/file_temp.dart';
import '../../../entity/u8_stock.dart';
import '../../../http/ApiException.dart';
import '../../../http/FileTempApi.dart';
import '../../../http/U8StockApi.dart';
import '../../../http/U8StockTagApi.dart';
import '../../../util/feedback_util.dart';
import '../../../util/printer/print_service.dart';

/// 待提交的旧库存打印明细项
class OldStockPrintItem {
  OldStockPrintItem({
    required this.stock,
    required this.printQty,
  });

  final U8Stock stock;
  double printQty;
}

/// 格式化数量显示（整数去掉小数点后的 0）
String formatStockQty(double? value) {
  if (value == null) return '-';
  if (value == value.roundToDouble()) {
    return value.toInt().toString();
  }
  return value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
}

class OldStockPrintState extends ChangeNotifier {
  U8Stock? _selectedStock;
  final List<OldStockPrintItem> _items = [];
  List<FileTemp> _templates = [];
  bool _loading = false;
  bool _submitting = false;

  U8Stock? get selectedStock => _selectedStock;
  List<OldStockPrintItem> get items => List.unmodifiable(_items);
  bool get loading => _loading;
  bool get submitting => _submitting;

  double get totalPrintQty =>
      _items.fold<double>(0, (sum, item) => sum + item.printQty);

  /// 按订单号查询用友旧库存明细
  Future<List<U8Stock>> fetchStocksByErpNo(String erpOrderNo) async {
    final cleanNo = erpOrderNo.trim();
    if (cleanNo.isEmpty) {
      EasyLoading.showInfo('请输入订单号');
      return const [];
    }

    _loading = true;
    notifyListeners();
    try {
      final list = await U8StockApi.list(erpOrderNo: cleanNo);
      if (list.isEmpty) {
        EasyLoading.showInfo('未查询到对应的旧库存明细');
      }
      return list;
    } catch (_) {
      // 错误提示由 ApiClient 统一处理
      return const [];
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// 选中明细
  void selectStock(U8Stock stock) {
    _selectedStock = stock;
    notifyListeners();
  }

  /// 清除当前选中的明细
  void clearSelectedStock() {
    _selectedStock = null;
    notifyListeners();
  }

  /// 校验并写入待提交列表（同明细重复加入时自动累加，且不超过库存 qty）
  bool addSelectedToList(String qtyText) {
    final stock = _selectedStock;
    if (stock == null) {
      EasyLoading.showInfo('请先查询并选择旧库存明细');
      return false;
    }

    final stockId = stock.id?.trim() ?? '';
    if (stockId.isEmpty) {
      EasyLoading.showInfo('当前明细缺少库存 ID，无法加入列表');
      return false;
    }

    final parsedQty = double.tryParse(qtyText.trim());
    if (parsedQty == null || parsedQty < 0.01) {
      EasyLoading.showInfo('请输入不小于 0.01 的数量');
      return false;
    }

    final existingIndex = _items.indexWhere((e) => _isSameStock(e.stock, stock));
    final existingQty = existingIndex >= 0 ? _items[existingIndex].printQty : 0.0;
    final nextQty = existingQty + parsedQty;

    final maxQty = stock.qty;
    if (maxQty != null && nextQty > maxQty + 1e-6) {
      EasyLoading.showInfo(
        '累计数量 (${formatStockQty(nextQty)}) 不能超过库存数量 (${formatStockQty(maxQty)})',
      );
      return false;
    }

    if (existingIndex >= 0) {
      _items[existingIndex].printQty = nextQty;
    } else {
      _items.add(OldStockPrintItem(stock: stock, printQty: parsedQty));
    }
    notifyListeners();
    return true;
  }

  bool _isSameStock(U8Stock a, U8Stock b) {
    if (a.id != null && b.id != null) {
      return a.id == b.id;
    }
    return a.erpOrderNo == b.erpOrderNo &&
        a.inventoryCode == b.inventoryCode &&
        a.locCode == b.locCode;
  }

  /// 删除指定行
  void removeItemAt(int index) {
    if (index < 0 || index >= _items.length) return;
    _items.removeAt(index);
    notifyListeners();
  }

  /// 清空列表
  void clearItems() {
    if (_items.isEmpty) return;
    _items.clear();
    notifyListeners();
  }

  /// 确保已加载旧库存打标模板列表（type=2）
  Future<List<FileTemp>> ensureTemplatesLoaded() async {
    if (_templates.isNotEmpty) return _templates;
    try {
      _templates = await FileTempApi.list(type: 2);
    } catch (_) {
      // 错误提示由 ApiClient 统一处理
    }
    return _templates;
  }

  /// 提交旧库存打印列表并打印返回的 PDF 标签
  Future<void> submitPrintList() async {
    if (_submitting) return;
    if (_items.isEmpty) {
      EasyLoading.showInfo('请先添加需要打印的明细');
      return;
    }

    final reqItems = _items
        .map(
          (e) => U8StockTagAddItem(
            u8StockId: e.stock.id!.trim(),
            qty: e.printQty,
          ),
        )
        .toList();

    _submitting = true;
    notifyListeners();
    try {
      FeedbackUtil.showLoading('上传中...');
      final result = await U8StockTagApi.add(reqItems);

      if (result.needsPrint && result.pdfBytes != null) {
        FeedbackUtil.showLoading('打印中...');
        final printResult = await PrintService().printPdf(
          pdfBytes: result.pdfBytes!,
          quantity: 1,
        );
        if (printResult.success) {
          FeedbackUtil.showSuccess('打印成功');
          _items.clear();
          _selectedStock = null;
        } else {
          FeedbackUtil.showError(
            '打印失败：${printResult.errorMessage ?? '未知错误'}',
          );
        }
      } else {
        FeedbackUtil.showSuccess(result.message ?? '提交成功');
        _items.clear();
        _selectedStock = null;
      }
    } on ApiException catch (e) {
      FeedbackUtil.showError('上传失败：${e.message}');
    } catch (e) {
      FeedbackUtil.showError('上传失败：$e');
    } finally {
      _submitting = false;
      notifyListeners();
    }
  }

  /// 补打 U8 旧库存标签
  Future<void> handleReprint(String tagId, {String? tempId}) async {
    final cleanId = tagId.trim();
    if (cleanId.isEmpty) {
      FeedbackUtil.showError('打标单 ID 不能为空');
      return;
    }

    FeedbackUtil.showLoading('正在获取打印数据...');
    try {
      final result = await U8StockTagApi.reprint(cleanId, tempId: tempId);

      if (result.needsPrint && result.pdfBytes != null) {
        FeedbackUtil.showLoading('正在发送至打印机...');
        final printResult = await PrintService().printPdf(
          pdfBytes: result.pdfBytes!,
          quantity: 1,
        );
        if (printResult.success) {
          FeedbackUtil.showSuccess('补打成功');
        } else {
          FeedbackUtil.showError(
            '打印失败：${printResult.errorMessage ?? '未知错误'}',
          );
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
