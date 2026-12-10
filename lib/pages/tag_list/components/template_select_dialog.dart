import 'package:flutter/material.dart';

import '../../../entity/file_temp.dart';

/// 补打时用于选择打印模板的弹窗。
class TemplateSelectDialog extends StatefulWidget {
  const TemplateSelectDialog({
    super.key,
    required this.templates,
    this.defaultTempId,
    this.tagNo,
  });

  final List<FileTemp> templates;
  final String? defaultTempId;
  final String? tagNo;

  static Future<FileTemp?> show(
    BuildContext context, {
    required List<FileTemp> templates,
    String? defaultTempId,
    String? tagNo,
  }) {
    return showDialog<FileTemp>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => TemplateSelectDialog(
        templates: templates,
        defaultTempId: defaultTempId,
        tagNo: tagNo,
      ),
    );
  }

  @override
  State<TemplateSelectDialog> createState() => _TemplateSelectDialogState();
}

class _TemplateSelectDialogState extends State<TemplateSelectDialog> {
  FileTemp? _selected;

  @override
  void initState() {
    super.initState();
    _selected = _resolveInitial();
  }

  FileTemp? _resolveInitial() {
    if (widget.templates.isEmpty) return null;
    final targetId = widget.defaultTempId?.trim();
    if (targetId != null && targetId.isNotEmpty) {
      for (final item in widget.templates) {
        if (item.id == targetId) return item;
      }
    }
    for (final item in widget.templates) {
      if (item.isDefault) return item;
    }
    return widget.templates.first;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      title: Text(
        widget.tagNo != null && widget.tagNo!.isNotEmpty
            ? '选择补打模板（${widget.tagNo}）'
            : '选择补打模板',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '打印模板',
              style: TextStyle(fontSize: 13, color: Color(0xFF41495C)),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<FileTemp>(
              initialValue: _selected,
              isExpanded: true,
              decoration: InputDecoration(
                isDense: true,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(4),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(4),
                  borderSide: const BorderSide(color: Color(0xFF3D63F0)),
                ),
              ),
              items: widget.templates
                  .map(
                    (t) => DropdownMenuItem<FileTemp>(
                      value: t,
                      child: Text(
                        t.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _selected = value;
                });
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('取消', style: TextStyle(color: Color(0xFF7B8498))),
        ),
        ElevatedButton(
          onPressed: _selected == null
              ? null
              : () => Navigator.of(context).pop(_selected),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF3D63F0),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          child: const Text('确认补打'),
        ),
      ],
    );
  }
}
