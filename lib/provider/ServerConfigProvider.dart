import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

class ServerConfigProvider {
  ServerConfigProvider._();

  static const String boxName = 'server_config_box';
  static const String ipKey = 'server_ip';
  static const String portKey = 'server_port';

  static String get defaultIp => kDebugMode ? '192.168.1.100' : '192.168.1.36';
  static const String defaultPort = '7100';

  static String buildBaseUrl(String ip, String port) {
    final cleanIp = ip.trim().replaceAll(RegExp(r'^https?://'), '').replaceAll('/', '');
    final cleanPort = port.trim();
    if (cleanPort.isEmpty) {
      return 'http://$cleanIp/';
    }
    return 'http://$cleanIp:$cleanPort/';
  }

  static Future<Box<dynamic>> _getBox() async {
    if (Hive.isBoxOpen(boxName)) {
      return Hive.box<dynamic>(boxName);
    }
    return Hive.openBox<dynamic>(boxName);
  }

  static Future<String> getIp() async {
    final box = await _getBox();
    final String? savedIp = box.get(ipKey)?.toString().trim();
    if (savedIp != null && savedIp.isNotEmpty) {
      return savedIp;
    }
    return defaultIp;
  }

  static Future<String> getPort() async {
    final box = await _getBox();
    final String? savedPort = box.get(portKey)?.toString().trim();
    if (savedPort != null && savedPort.isNotEmpty) {
      return savedPort;
    }
    return defaultPort;
  }

  static Future<String> getBaseUrl() async {
    final ip = await getIp();
    final port = await getPort();
    return buildBaseUrl(ip, port);
  }

  static Future<void> saveConfig({
    required String ip,
    required String port,
  }) async {
    final box = await _getBox();
    await box.put(ipKey, ip.trim());
    await box.put(portKey, port.trim());
  }

  static Future<void> resetToDefault() async {
    final box = await _getBox();
    await box.delete(ipKey);
    await box.delete(portKey);
  }
}
