import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'components/order_select_dialog.dart';
import 'layouts/action_buttons.dart';
import 'layouts/form_header.dart';
import 'layouts/info_section.dart';
import 'layouts/weight_section.dart';
import 'state/home_state.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.isActive = true,
  });

  static const routeName = '/home';

  final bool isActive;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _formKey = GlobalKey<FormState>();
  late final HomeState _state;
  final FocusNode _keyboardFocusNode = FocusNode();

  // 扫描枪输入缓冲区
  String _scanBuffer = '';
  Timer? _scanTimer;
  bool _isDialogOpen = false;

  @override
  void initState() {
    super.initState();
    _state = HomeState();
    _state.addListener(_onStateChanged);

    // 设置焦点恢复回调（只在关键时机触发）
    _state.setOnNeedFocusCallback(_restoreFocus);
    _state.loadTemplates();
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) {
      _restoreFocus();
    } else if (oldWidget.isActive && !widget.isActive) {
      _scanTimer?.cancel();
      _scanBuffer = '';
    }
  }

  @override
  void dispose() {
    _scanTimer?.cancel();
    _state.removeListener(_onStateChanged);
    _state.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    setState(() {});
  }

  void _restoreFocus() {
    // 延迟恢复焦点，确保其他操作完成
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted &&
          widget.isActive &&
          !_keyboardFocusNode.hasFocus &&
          !_isDialogOpen) {
        _keyboardFocusNode.requestFocus();
      }
    });
  }

  /// 执行 ERP 生产单查询与弹窗选择
  Future<void> _handleSearchErp(String erpNo) async {
    final cleanNo = erpNo.trim();
    if (cleanNo.isEmpty) return;

    final orders = await _state.fetchOrdersByErpNo(cleanNo);
    if (!mounted) return;

    if (orders.isEmpty) {
      _restoreFocus();
      return;
    }

    if (orders.length == 1) {
      // 仅一条记录，直接选中，无需打扰用户
      _state.selectProductionOrder(orders.first);
      _restoreFocus();
      return;
    }

    // 多条记录，打开弹窗选择
    _isDialogOpen = true;
    final selectedOrder = await OrderSelectDialog.show(
      context,
      orders: orders,
      erpOrderNo: cleanNo,
    );
    _isDialogOpen = false;

    if (mounted) {
      if (selectedOrder != null) {
        _state.selectProductionOrder(selectedOrder);
      }
      _restoreFocus();
    }
  }

  void _handleKeyEvent(KeyEvent event) {
    if (!widget.isActive) {
      _scanBuffer = '';
      return;
    }
    if (event is! KeyDownEvent) return;
    if (_isDialogOpen) return;

    // 检查是否有输入框获得焦点（排除 _keyboardFocusNode）
    final currentFocus = FocusScope.of(context).focusedChild;
    final isInputFieldFocused = currentFocus != null &&
        currentFocus != _keyboardFocusNode &&
        currentFocus.context?.widget is Focus;

    // 如果有输入框获得焦点，清空缓冲区并忽略按键
    if (isInputFieldFocused) {
      _scanBuffer = '';
      return;
    }

    // 回车键：完成扫描，执行查询
    if (event.logicalKey == LogicalKeyboardKey.enter) {
      if (_scanBuffer.isNotEmpty) {
        final scanned = _scanBuffer;
        _scanBuffer = '';
        _state.setErpOrderNo(scanned);
        _handleSearchErp(scanned);
      }
      // 重新隐藏状态栏
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      return;
    }

    // 累积字符到缓冲区
    final char = event.character;
    if (char != null && char.isNotEmpty) {
      _scanBuffer += char;

      // 设置超时清空缓冲区（扫描枪通常在 100ms 内完成，设置 500ms 超时）
      _scanTimer?.cancel();
      _scanTimer = Timer(const Duration(milliseconds: 500), () {
        _scanBuffer = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardInset = MediaQuery.of(context).viewInsets.bottom;

    return KeyboardListener(
      focusNode: _keyboardFocusNode,
      autofocus: widget.isActive,
      onKeyEvent: _handleKeyEvent,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
              padding: EdgeInsets.only(bottom: keyboardInset),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 表单头部
                  const FormHeader(),
                  const SizedBox(height: 20),
                  // 标签信息区域（生产单信息）
                  InfoSection(
                    state: _state,
                    keyboardFocusNode: _keyboardFocusNode,
                    onSearchErp: _handleSearchErp,
                  ),
                  const SizedBox(height: 16),
                  // 重量信息区域
                  WeightSection(state: _state),
                  const SizedBox(height: 24),
                  // 操作按钮
                  ActionButtons(state: _state),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
