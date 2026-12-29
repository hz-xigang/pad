import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app_routes.dart';
import '../../../util/dialog_util.dart';
import 'components/u8_stock_select_dialog.dart';
import 'state/old_stock_print_state.dart';

class OldStockPrintPage extends StatefulWidget {
  const OldStockPrintPage({super.key});

  @override
  State<OldStockPrintPage> createState() => _OldStockPrintPageState();
}

class _OldStockPrintPageState extends State<OldStockPrintPage> {
  late final OldStockPrintState _state;
  final TextEditingController _orderController = TextEditingController();
  final TextEditingController _qtyController = TextEditingController();
  final FocusNode _qtyFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _state = OldStockPrintState();
    _state.addListener(_onStateChanged);
  }

  @override
  void dispose() {
    _state.removeListener(_onStateChanged);
    _state.dispose();
    _orderController.dispose();
    _qtyController.dispose();
    _qtyFocusNode.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _handleSearchOrder() async {
    final erpOrderNo = _orderController.text.trim();
    final stocks = await _state.fetchStocksByErpNo(erpOrderNo);
    if (!mounted || stocks.isEmpty) return;

    final selected = await U8StockSelectDialog.show(
      context,
      stocks: stocks,
      erpOrderNo: erpOrderNo,
    );
    if (!mounted || selected == null) return;

    _state.selectStock(selected);
    _qtyController.clear();
    _qtyFocusNode.requestFocus();
  }

  void _handleAddToList() {
    final added = _state.addSelectedToList(_qtyController.text);
    if (added) {
      _qtyController.clear();
    }
  }

  Future<void> _handleSubmit() async {
    if (_state.submitting) return;
    if (_state.items.isEmpty) {
      await _state.submitPrintList();
      return;
    }

    final confirmed = await DialogUtil.showConfirmDialog(
      context,
      content: '确认提交打印吗？',
      confirmText: '确认',
    );
    if (!confirmed || !mounted) return;

    await _state.submitPrintList();
  }

  void _handleOpenReprintList() {
    Navigator.pushNamed(context, AppRoutes.oldStockTagList);
  }

  @override
  Widget build(BuildContext context) {
    final selected = _state.selectedStock;
    final items = _state.items;

    return Padding(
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 标题
            Row(
              children: [
                Container(
                  width: 4,
                  height: 18,
                  decoration: BoxDecoration(
                    color: const Color(0xFF3D63F0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  '旧库存打印',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF22283A),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 订单号查询 + 数量输入栏
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _orderController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _handleSearchOrder(),
                    decoration: InputDecoration(
                      labelText: '订单号',
                      hintText: '请输入订单号查询旧库存明细',
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                      suffixIcon: _orderController.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _orderController.clear();
                                setState(() {});
                              },
                            ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: _state.loading ? null : _handleSearchOrder,
                    icon: _state.loading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.search, size: 18),
                    label: const Text('查询明细'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3D63F0),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _qtyController,
                    focusNode: _qtyFocusNode,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                    ],
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _handleAddToList(),
                    decoration: InputDecoration(
                      labelText: '打印数量',
                      hintText: '输入数量',
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: _handleAddToList,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('加入列表'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 当前选中明细展示条
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: selected == null
                    ? const Color(0xFFF5F7FA)
                    : const Color(0xFFF0F5FF),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: selected == null
                      ? const Color(0xFFE4E7ED)
                      : const Color(0xFFBFD4FF),
                ),
              ),
              child: selected == null
                  ? const Text(
                      '当前未选择明细：请输入订单号查询并选择需要打印的旧库存明细',
                      style: TextStyle(fontSize: 13, color: Color(0xFF909399)),
                    )
                  : Row(
                      children: [
                        _infoTag('订单号', selected.erpOrderNo ?? '-'),
                        const SizedBox(width: 20),
                        _infoTag('存货编码', selected.inventoryCode ?? '-'),
                        const SizedBox(width: 20),
                        Expanded(
                          child: _infoTag(
                            '存货名称',
                            selected.inventoryName ?? '-',
                          ),
                        ),
                        const SizedBox(width: 20),
                        _infoTag(
                          '仓位号',
                          selected.locCode ?? '-',
                          highlight: true,
                        ),
                        const SizedBox(width: 20),
                        _infoTag(
                          '库存数量',
                          formatStockQty(selected.qty),
                          highlight: true,
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 16),

            // 列表表头
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(
                color: Color(0xFFF4F6F9),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(8),
                  topRight: Radius.circular(8),
                ),
              ),
              child: const Row(
                children: [
                  Expanded(flex: 2, child: Text('订单号', style: _headerStyle)),
                  Expanded(flex: 2, child: Text('存货编码', style: _headerStyle)),
                  Expanded(flex: 3, child: Text('存货名称', style: _headerStyle)),
                  Expanded(flex: 2, child: Text('仓位号', style: _headerStyle)),
                  Expanded(flex: 1, child: Text('库存数量', style: _headerStyle)),
                  Expanded(flex: 1, child: Text('打印数量', style: _headerStyle)),
                  SizedBox(
                    width: 72,
                    child: Text(
                      '操作',
                      style: _headerStyle,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),

            // 待提交列表内容
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFE4E7ED)),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(8),
                    bottomRight: Radius.circular(8),
                  ),
                ),
                child: items.isEmpty
                    ? const Center(
                        child: Text(
                          '暂无待打印明细，请先查询选择并加入列表',
                          style: TextStyle(
                            fontSize: 14,
                            color: Color(0xFF909399),
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          color: Color(0xFFE4E7ED),
                        ),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final stock = item.stock;
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    stock.erpOrderNo ?? '-',
                                    style: _cellStyle,
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    stock.inventoryCode ?? '-',
                                    style: _cellStyle,
                                  ),
                                ),
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    stock.inventoryName ?? '-',
                                    style: _cellStyle,
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    stock.locCode ?? '-',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF3D63F0),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 1,
                                  child: Text(
                                    formatStockQty(stock.qty),
                                    style: _cellStyle,
                                  ),
                                ),
                                Expanded(
                                  flex: 1,
                                  child: Text(
                                    formatStockQty(item.printQty),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF10B981),
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 72,
                                  child: TextButton(
                                    onPressed: () =>
                                        _state.removeItemAt(index),
                                    style: TextButton.styleFrom(
                                      foregroundColor: const Color(0xFFF56C6C),
                                      padding: EdgeInsets.zero,
                                    ),
                                    child: const Text('删除'),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ),
            const SizedBox(height: 16),

            // 底部汇总与操作按钮
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '共 ${items.length} 条明细，合计打印数量：${formatStockQty(_state.totalPrintQty)}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF606266),
                  ),
                ),
                Row(
                  children: [
                    SizedBox(
                      height: 44,
                      child: OutlinedButton.icon(
                        onPressed:
                            _state.submitting ? null : _handleOpenReprintList,
                        icon: const Icon(Icons.list_alt, size: 18),
                        label: const Text('补打列表'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF3D63F0),
                          side: const BorderSide(color: Color(0xFF3D63F0)),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      height: 44,
                      child: OutlinedButton(
                        onPressed: (items.isEmpty || _state.submitting)
                            ? null
                            : _state.clearItems,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        child: const Text('清空'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      height: 44,
                      child: ElevatedButton(
                        onPressed: _state.submitting ? null : _handleSubmit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF3D63F0),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        child: _state.submitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                '提交',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoTag(String label, String value, {bool highlight = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label：',
          style: const TextStyle(fontSize: 13, color: Color(0xFF606266)),
        ),
        Flexible(
          child: Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: highlight ? FontWeight.w600 : FontWeight.w500,
              color: highlight
                  ? const Color(0xFF3D63F0)
                  : const Color(0xFF22283A),
            ),
          ),
        ),
      ],
    );
  }

  static const TextStyle _headerStyle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: Color(0xFF606266),
  );

  static const TextStyle _cellStyle = TextStyle(
    fontSize: 14,
    color: Color(0xFF303133),
  );
}
