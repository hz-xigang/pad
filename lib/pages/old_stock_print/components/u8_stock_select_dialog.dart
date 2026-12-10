import 'package:flutter/material.dart';

import '../../../entity/u8_stock.dart';
import '../state/old_stock_print_state.dart';

/// 用友旧库存明细选择弹窗（专为 Pad 横屏优化）
class U8StockSelectDialog extends StatelessWidget {
  const U8StockSelectDialog({
    super.key,
    required this.stocks,
    required this.erpOrderNo,
  });

  final List<U8Stock> stocks;
  final String erpOrderNo;

  static Future<U8Stock?> show(
    BuildContext context, {
    required List<U8Stock> stocks,
    required String erpOrderNo,
  }) {
    return showDialog<U8Stock>(
      context: context,
      barrierDismissible: false,
      builder: (context) => U8StockSelectDialog(
        stocks: stocks,
        erpOrderNo: erpOrderNo,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 8,
      child: Container(
        width: MediaQuery.of(context).size.width * 0.82,
        height: MediaQuery.of(context).size.height * 0.7,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 标题栏
            Row(
              children: [
                const Icon(Icons.inventory_2_outlined,
                    color: Color(0xFF3D63F0), size: 24),
                const SizedBox(width: 8),
                Text(
                  '选择旧库存明细 (订单号: $erpOrderNo)',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF22283A),
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, color: Color(0xFF7B8498)),
                  onPressed: () => Navigator.of(context).pop(null),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // 表头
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
                  Expanded(flex: 2, child: Text('存货编码', style: _headerStyle)),
                  Expanded(flex: 3, child: Text('存货名称', style: _headerStyle)),
                  Expanded(flex: 2, child: Text('仓位号', style: _headerStyle)),
                  Expanded(flex: 2, child: Text('库存数量', style: _headerStyle)),
                ],
              ),
            ),
            // 列表
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFE4E7ED)),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(8),
                    bottomRight: Radius.circular(8),
                  ),
                ),
                child: ListView.separated(
                  itemCount: stocks.length,
                  separatorBuilder: (_, _) => const Divider(
                    height: 1,
                    color: Color(0xFFE4E7ED),
                  ),
                  itemBuilder: (context, index) {
                    final stock = stocks[index];
                    return InkWell(
                      onTap: () => Navigator.of(context).pop(stock),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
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
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF3D63F0),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                formatStockQty(stock.qty),
                                style: _cellStyle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  '共 ${stocks.length} 条明细，点击行即可选择',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF909399),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static const TextStyle _headerStyle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: Color(0xFF606266),
  );

  static const TextStyle _cellStyle = TextStyle(
    fontSize: 15,
    color: Color(0xFF303133),
  );
}
