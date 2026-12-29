import 'package:flutter/material.dart';

import '../../entity/u8_stock_tag.dart';
import '../home/components/custom_app_bar.dart';
import '../old_stock_print/state/old_stock_print_state.dart';
import '../tag_list/components/template_select_dialog.dart';
import 'state/old_stock_tag_list_state.dart';

class OldStockTagListPage extends StatefulWidget {
  const OldStockTagListPage({super.key});

  static const routeName = '/oldStockTagList';

  @override
  State<OldStockTagListPage> createState() => _OldStockTagListPageState();
}

class _OldStockTagListPageState extends State<OldStockTagListPage> {
  late final OldStockTagListState _state;
  final TextEditingController _tagNoController = TextEditingController();
  final TextEditingController _erpOrderNoController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _state = OldStockTagListState();
    _state.addListener(_onStateChanged);
    _state.search();
  }

  @override
  void dispose() {
    _state.removeListener(_onStateChanged);
    _state.dispose();
    _tagNoController.dispose();
    _erpOrderNoController.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _state.startDate : _state.endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null) return;
    if (isStart) {
      _state.setStartDate(picked);
    } else {
      _state.setEndDate(picked);
    }
  }

  void _handleReset() {
    _tagNoController.clear();
    _erpOrderNoController.clear();
    _state.reset();
  }

  Future<void> _onReprintTap(U8StockTag tag) async {
    final templates = await _state.ensureTemplatesLoaded();
    if (!mounted) return;

    if (templates.isEmpty) {
      await _state.handleReprint(tag);
      return;
    }

    final selected = await TemplateSelectDialog.show(
      context,
      templates: templates,
      tagNo: tag.tagNo,
    );
    if (selected != null) {
      await _state.handleReprint(tag, tempId: selected.id);
    }
  }

  String _formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _formatDateTime(DateTime? dt) {
    if (dt == null) return '-';
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8EBF0),
      appBar: const PreferredSize(
        preferredSize: Size.fromHeight(56),
        child: CustomAppBar(),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildFilterCard(),
            const SizedBox(height: 12),
            Expanded(child: _buildTableCard()),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterCard() {
    return Container(
      padding: const EdgeInsets.all(16),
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
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: TextField(
              controller: _tagNoController,
              onChanged: _state.setTagNo,
              onSubmitted: (_) => _state.search(),
              decoration: InputDecoration(
                labelText: '打标流水号',
                hintText: '输入流水号',
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: TextField(
              controller: _erpOrderNoController,
              onChanged: _state.setErpOrderNo,
              onSubmitted: (_) => _state.search(),
              decoration: InputDecoration(
                labelText: '订单号',
                hintText: '输入 ERP 订单号',
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          _buildDateButton(
            label: '开始：${_formatDate(_state.startDate)}',
            onTap: () => _pickDate(isStart: true),
          ),
          const SizedBox(width: 8),
          _buildDateButton(
            label: '结束：${_formatDate(_state.endDate)}',
            onTap: () => _pickDate(isStart: false),
          ),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            onPressed: _state.loading ? null : _state.search,
            icon: const Icon(Icons.search, size: 18),
            label: const Text('查询'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF3D63F0),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: _state.loading ? null : _handleReset,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            child: const Text('重置'),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('返回'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.calendar_today, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 13)),
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF303133),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
  }

  Widget _buildTableCard() {
    final list = _state.list;
    return Container(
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
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFF4F6F9),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            child: const Row(
              children: [
                Expanded(flex: 2, child: Text('打标流水号', style: _headerStyle)),
                Expanded(flex: 4, child: Text('订单号 / 存货明细', style: _headerStyle)),
                Expanded(flex: 1, child: Text('总数量', style: _headerStyle)),
                Expanded(flex: 1, child: Text('创建人', style: _headerStyle)),
                Expanded(flex: 2, child: Text('创建时间', style: _headerStyle)),
                SizedBox(
                  width: 90,
                  child: Text(
                    '操作',
                    style: _headerStyle,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE4E7ED)),
          Expanded(
            child: _state.loading
                ? const Center(child: CircularProgressIndicator())
                : list.isEmpty
                    ? const Center(
                        child: Text(
                          '暂无旧库存打标记录',
                          style: TextStyle(
                            fontSize: 14,
                            color: Color(0xFF909399),
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          color: Color(0xFFE4E7ED),
                        ),
                        itemBuilder: (context, index) =>
                            _buildRow(list[index]),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(U8StockTag tag) {
    final detailSummary = tag.details.isEmpty
        ? '-'
        : tag.details
            .map(
              (d) =>
                  '${d.erpOrderNo ?? '-'} | ${d.inventoryCode ?? ''} ${d.inventoryName ?? ''} × ${formatStockQty(d.qty)}',
            )
            .join('\n');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              tag.tagNo ?? '-',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF22283A),
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              detailSummary,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF606266),
                height: 1.4,
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              formatStockQty(tag.qty),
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
              tag.realName ?? '-',
              style: _cellStyle,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              _formatDateTime(tag.createTime),
              style: _cellStyle,
            ),
          ),
          SizedBox(
            width: 90,
            child: Center(
              child: ElevatedButton(
                onPressed: () => _onReprintTap(tag),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3D63F0),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                child: const Text('补打', style: TextStyle(fontSize: 13)),
              ),
            ),
          ),
        ],
      ),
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
