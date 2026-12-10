import 'package:flutter/material.dart';

import '../../../entity/file_temp.dart';
import '../components/label_display_field.dart';
import '../components/label_input_field.dart';
import '../state/home_state.dart';

class InfoSection extends StatefulWidget {
  const InfoSection({
    super.key,
    required this.state,
    required this.keyboardFocusNode,
    this.onSearchErp,
  });

  final HomeState state;
  final FocusNode keyboardFocusNode;
  final ValueChanged<String>? onSearchErp;

  @override
  State<InfoSection> createState() => _InfoSectionState();
}

class _InfoSectionState extends State<InfoSection> {
  late final TextEditingController _erpOrderNoController;

  @override
  void initState() {
    super.initState();
    _erpOrderNoController = TextEditingController();
    _erpOrderNoController.addListener(() {
      widget.state.setErpOrderNo(_erpOrderNoController.text);
    });
    // 监听 state 变化，同步更新输入框
    widget.state.addListener(_syncController);
  }

  @override
  void dispose() {
    widget.state.removeListener(_syncController);
    _erpOrderNoController.dispose();
    super.dispose();
  }

  void _syncController() {
    // 如果 state 的值与 controller 不同，更新 controller（避免循环）
    if (_erpOrderNoController.text != widget.state.erpOrderNo) {
      _erpOrderNoController.value = TextEditingValue(
        text: widget.state.erpOrderNo,
        selection: TextSelection.collapsed(offset: widget.state.erpOrderNo.length),
      );
    }
  }

  void _triggerSearch() {
    final erpNo = _erpOrderNoController.text.trim();
    if (widget.onSearchErp != null) {
      widget.onSearchErp!(erpNo);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 第一行：ERP单号(搜索输入)、生产单号(展示)、客户编码、存货编码
        Row(
          children: [
            Expanded(
              child: LabelInputField(
                label: 'ERP单号',
                required: true,
                controller: _erpOrderNoController,
                placeholder: '请输入ERP单号,回车查询...',
                onSubmitted: (_) => _triggerSearch(),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search, color: Color(0xFF3D63F0)),
                  onPressed: _triggerSearch,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: LabelDisplayField(
                label: '生产单号',
                value: widget.state.productionOrder?.prodNo,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: LabelDisplayField(
                label: '客户编码',
                value: widget.state.productionOrder?.customerCode,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: LabelDisplayField(
                label: '存货编码',
                value: widget.state.productionOrder?.inventoryCode,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // 第二行：存货名称、客户料号、规格型号、产品材质
        Row(
          children: [
            Expanded(
              child: LabelDisplayField(
                label: '存货名称',
                value: widget.state.productionOrder?.inventoryName,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: LabelDisplayField(
                label: '客户料号',
                value: widget.state.productionOrder?.custMaterialNo,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: LabelDisplayField(
                label: '规格型号',
                value: widget.state.productionOrder?.spec,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: LabelDisplayField(
                label: '产品材质',
                value: widget.state.productionOrder?.material,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // 第三行：产品类别
        Row(
          children: [
            Expanded(
              child: LabelDisplayField(
                label: '产品类别',
                value: widget.state.productionOrder?.productCategory,
              ),
            ),

            const SizedBox(width: 16),

            Expanded(
              child: LabelDisplayField(
                label: '客户订单号',
                value: widget.state.productionOrder?.customerOrderNo,
              ),
            ),

            const SizedBox(width: 16),

            Expanded(
              child: _buildTemplateSelector(),
            ),

            const SizedBox(width: 16),

            const Expanded(child: SizedBox()),

          ],
        ),
      ],
    );
  }

  Widget _buildTemplateSelector() {
    final templates = widget.state.templates;
    final selected = widget.state.selectedTemplate;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '打印模板',
          style: TextStyle(
            fontSize: 14,
            color: Colors.black,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<FileTemp>(
          key: ValueKey(selected?.id),
          initialValue: templates.contains(selected) ? selected : null,
          isExpanded: true,
          decoration: InputDecoration(
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            hintText: templates.isEmpty ? '暂无可用模板' : '请选择打印模板',
            hintStyle: TextStyle(fontSize: 14, color: Colors.grey[400]),
            filled: true,
            fillColor: Colors.white,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: const BorderSide(color: Color(0xFF3D63F0)),
            ),
          ),
          items: templates
              .map(
                (t) => DropdownMenuItem<FileTemp>(
                  value: t,
                  child: Text(
                    t.name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, color: Colors.black87),
                  ),
                ),
              )
              .toList(),
          onChanged: templates.isEmpty ? null : widget.state.setSelectedTemplate,
        ),
      ],
    );
  }
}
