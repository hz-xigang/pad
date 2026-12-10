import 'package:flutter/foundation.dart';
import 'package:hz_xg_pad/http/FileTempApi.dart';
import 'package:hz_xg_pad/http/ProdApi.dart';
import 'package:hz_xg_pad/util/feedback_util.dart';

import '../../../entity/file_temp.dart';
import '../../../entity/production_order.dart';

class HomeState extends ChangeNotifier {
  // 生产单信息（从后端查询）
  ProductionOrder? _productionOrder;

  // 手工输入/扫描的 ERP 单号
  String _erpOrderNo = '';
  // 手工输入的称重数据
  String _quantity = '';
  String _grossWeight = '';
  String _netWeight = '';
  String _copies = '1';

  // 打印模板列表与当前选中模板
  List<FileTemp> _templates = const [];
  FileTemp? _selectedTemplate;

  // 焦点恢复回调（在清空表单后调用）
  VoidCallback? _onNeedFocusCallback;

  ProductionOrder? get productionOrder => _productionOrder;
  String get erpOrderNo => _erpOrderNo;
  String get productionNo => _productionOrder?.prodNo ?? '';
  String get quantity => _quantity;
  String get grossWeight => _grossWeight;
  String get netWeight => _netWeight;
  String get copies => _copies;
  List<FileTemp> get templates => _templates;
  FileTemp? get selectedTemplate => _selectedTemplate;

  void setSelectedTemplate(FileTemp? template) {
    _selectedTemplate = template;
    notifyListeners();
  }

  /// 加载纸箱打印模板列表（type=1）
  Future<void> loadTemplates() async {
    try {
      final list = await FileTempApi.list(type: 1);
      _templates = list;
      _selectedTemplate = _resolveTemplateForOrder(_productionOrder);
      notifyListeners();
    } catch (_) {
      // 模板加载失败时 ApiClient 已统一提示
    }
  }

  FileTemp? _resolveTemplateForOrder(ProductionOrder? order) {
    if (_templates.isEmpty) return null;
    final orderTempId = order?.tempId?.trim();
    if (orderTempId != null && orderTempId.isNotEmpty) {
      for (final item in _templates) {
        if (item.id == orderTempId) return item;
      }
    }
    for (final item in _templates) {
      if (item.isDefault) return item;
    }
    return _templates.first;
  }

  // 设置焦点恢复回调
  void setOnNeedFocusCallback(VoidCallback callback) {
    _onNeedFocusCallback = callback;
  }

  void setErpOrderNo(String value) {
    _erpOrderNo = value;
    notifyListeners();
  }

  // 兼容旧接口
  void setProductionNo(String value) {
    setErpOrderNo(value);
  }

  void setQuantity(String value) {
    _quantity = value;
    notifyListeners();
  }

  void setGrossWeight(String value) {
    _grossWeight = value;
    notifyListeners();
  }

  void setNetWeight(String value) {
    _netWeight = value;
    notifyListeners();
  }

  void setCopies(String value) {
    _copies = value;
    notifyListeners();
  }

  /// 选择并设置指定的生产单
  void selectProductionOrder(ProductionOrder order) {
    _productionOrder = order;
    if (order.erpOrderNo != null && order.erpOrderNo!.isNotEmpty) {
      _erpOrderNo = order.erpOrderNo!;
    }
    _selectedTemplate = _resolveTemplateForOrder(order);
    notifyListeners();
    _onNeedFocusCallback?.call();
  }

  /// 根据 ERP 单号查询生产单列表
  Future<List<ProductionOrder>> fetchOrdersByErpNo(String erpNo) async {
    final query = erpNo.trim();
    if (query.isEmpty) {
      return [];
    }

    try {
      FeedbackUtil.showLoading('正在查询生产单...');
      final orders = await ProdApi.listByErpOrderNo(query);
      print(orders);
      FeedbackUtil.dismissLoading();
      return orders;
    } catch (e) {
      FeedbackUtil.dismissLoading();
      FeedbackUtil.showError('查询失败：${e.toString()}');
      return [];
    }
  }

  // 清空表单
  void clearForm() {
    _erpOrderNo = '';
    _quantity = '';
    _grossWeight = '';
    _netWeight = '';
    _copies = '1';
    _productionOrder = null;
    _selectedTemplate = _resolveTemplateForOrder(null);
    notifyListeners();
    // 清空后恢复焦点
    _onNeedFocusCallback?.call();
  }

  // 验证表单
  bool validate() {
    return _productionOrder != null &&
        _quantity.isNotEmpty &&
        _grossWeight.isNotEmpty &&
        _netWeight.isNotEmpty &&
        _copies.isNotEmpty;
  }

  // 验证输入数值的有效性
  bool inputValid() {
    if (_quantity.isEmpty || _grossWeight.isEmpty || _netWeight.isEmpty || _copies.isEmpty) {
      return false;
    }

    final quantity = double.tryParse(_quantity.trim());
    final grossWeight = double.tryParse(_grossWeight.trim());
    final netWeight = double.tryParse(_netWeight.trim());
    final copies = int.tryParse(_copies.trim());

    if (quantity == null || quantity <= 0) {
      FeedbackUtil.showError("单箱数量必须是大于0的数字");
      return false;
    }

    if (grossWeight == null || grossWeight <= 0) {
      FeedbackUtil.showError("毛重必须是大于0的数字");
      return false;
    }

    if (netWeight == null || netWeight <= 0) {
      FeedbackUtil.showError("净重必须是大于0的数字");
      return false;
    }

    if (netWeight >= grossWeight) {
      FeedbackUtil.showError("净重必须小于毛重");
      return false;
    }

    if (copies == null || copies <= 0) {
      FeedbackUtil.showError("打印份数必须是大于0的整数");
      return false;
    }

    return true;
  }
}
