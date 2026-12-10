import 'dart:convert';

class FileTemp {
  const FileTemp({
    required this.id,
    required this.name,
    this.width,
    this.height,
    this.type,
    this.isDefault = false,
  });

  final String id;
  final String name;
  final double? width;
  final double? height;
  final int? type;
  final bool isDefault;

  factory FileTemp.fromJson(Map<String, dynamic> json) {
    return FileTemp(
      id: (json['id'] ?? '').toString().trim(),
      name: (json['name'] ?? '').toString().trim(),
      width: _asDouble(json['width']),
      height: _asDouble(json['height']),
      type: _asInt(json['type']),
      isDefault: _asBool(json['isDefault']) ?? false,
    );
  }

  static List<FileTemp> listFromDynamic(dynamic value) {
    if (value == null) return const [];
    dynamic raw = value;
    if (raw is String) {
      raw = jsonDecode(raw);
    }
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((item) => FileTemp.fromJson(Map<String, dynamic>.from(item)))
        .where((item) => item.id.isNotEmpty)
        .toList(growable: false);
  }

  static double? _asDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().trim());
  }

  static int? _asInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString().trim());
  }

  static bool? _asBool(dynamic value) {
    if (value == null) return null;
    if (value is bool) return value;
    if (value is num) return value != 0;
    final text = value.toString().trim().toLowerCase();
    if (text == 'true' || text == '1') return true;
    if (text == 'false' || text == '0') return false;
    return null;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is FileTemp && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
