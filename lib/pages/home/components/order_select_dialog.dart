import 'package:flutter/material.dart';

import '../../../entity/production_order.dart';

/// 生产单列表选择弹窗（专为 Pad 横屏优化）
class OrderSelectDialog extends StatelessWidget {
  final List<ProductionOrder> orders;
  final String erpOrderNo;

  const OrderSelectDialog({
    super.key,
    required this.orders,
    required this.erpOrderNo,
  });

  /// 弹出展示，返回选中的生产单（如取消则返回 null）
  static Future<ProductionOrder?> show(
    BuildContext context, {
    required List<ProductionOrder> orders,
    required String erpOrderNo,
  }) {
    return showDialog<ProductionOrder>(
      context: context,
      barrierDismissible: false,
      builder: (context) => OrderSelectDialog(
        orders: orders,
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
        width: MediaQuery.of(context).size.width * 0.85,
        height: MediaQuery.of(context).size.height * 0.72,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 标题栏
            Row(
              children: [
                const Icon(Icons.list_alt, color: Color(0xFF3D63F0), size: 24),
                const SizedBox(width: 8),
                Text(
                  '选择生产单 (ERP单号: $erpOrderNo)',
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

                  Expanded(flex: 2, child: Text('存货编号', style: _headerStyle)),
                  Expanded(flex: 3, child: Text('存货名称', style: _headerStyle)),
                  Expanded(flex: 3, child: Text('规格型号', style: _headerStyle)),
                  Expanded(flex: 2, child: Text('数量', style: _headerStyle)),
                  Expanded(flex: 2, child: Text('客户编码', style: _headerStyle)),
                  Expanded(flex: 2, child: Text('产品材质', style: _headerStyle)),
                  SizedBox(
                    width: 90,
                    child: Center(child: Text('操作', style: _headerStyle)),
                  ),
                ],
              ),
            ),
            // 列表内容
            Expanded(
              child: ListView.separated(
                itemCount: orders.length,
                separatorBuilder: (context, index) =>
                    const Divider(height: 1, color: Color(0xFFEEF0F5)),
                itemBuilder: (context, index) {
                  final order = orders[index];
                  return Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    child: Row(
                      children: [

                        Expanded(
                          flex: 2,
                          child: Text(
                            order.inventoryCode ?? '-',
                            style: _rowStyle,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            order.inventoryName ?? '-',
                            style: _rowStyle,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            order.spec ?? '-',
                            style: _rowStyle,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                           order.qty ==null ?  '-' : order.qty.toString(),
                            style: _rowStyle,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            order.customerCode ?? '-',
                            style: _rowStyle,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            order.material ?? '-',
                            style: _rowStyle,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        SizedBox(
                          width: 90,
                          child: Center(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF3D63F0),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              onPressed: () =>
                                  Navigator.of(context).pop(order),
                              child: const Text('选择',
                                  style: TextStyle(fontSize: 13)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _headerStyle = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: Color(0xFF41495C),
  );

  static const _rowStyle = TextStyle(
    fontSize: 13,
    color: Color(0xFF22283A),
  );
}
