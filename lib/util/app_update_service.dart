import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../provider/ServerConfigProvider.dart';
import 'feedback_util.dart';

class AppVersionInfo {
  AppVersionInfo({
    required this.version,
    required this.versionCode,
    required this.discretion,
    required this.url,
  });

  final String version;
  final int versionCode;
  final String discretion;
  final String url;

  factory AppVersionInfo.fromJson(Map<String, dynamic> json) {
    final dynamic rawCode = json['versionCode'];
    final int code = rawCode is int
        ? rawCode
        : int.tryParse(rawCode?.toString() ?? '') ?? 0;

    final String desc = (json['discretion'] ?? json['description'] ?? '')
        .toString()
        .trim();

    return AppVersionInfo(
      version: (json['version'] ?? '').toString().trim(),
      versionCode: code,
      discretion: desc,
      url: (json['url'] ?? '').toString().trim(),
    );
  }
}

class AppUpdateService {
  AppUpdateService._();

  static const MethodChannel _channel =
      MethodChannel('com.hz.hz_xg_pad/app_update');

  static Future<Map<String, dynamic>> _getAppVersion() async {
    final Map<Object?, Object?>? result =
        await _channel.invokeMapMethod<Object?, Object?>('getAppVersion');
    if (result == null) {
      throw Exception('获取当前应用版本失败');
    }
    return result.map((key, value) => MapEntry(key.toString(), value));
  }

  static Future<String> _getCacheDir() async {
    final String? dir = await _channel.invokeMethod<String>('getCacheDir');
    if (dir == null || dir.isEmpty) {
      throw Exception('获取应用缓存目录失败');
    }
    return dir;
  }

  static Future<String> _installApk(String filePath) async {
    final String? status = await _channel.invokeMethod<String>(
      'installApk',
      <String, dynamic>{'filePath': filePath},
    );
    return status ?? 'ok';
  }

  static Dio _createDio() {
    return Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 30),
      ),
    );
  }

  /// 检查更新并按需弹出更新弹窗与下载安装流程
  static Future<void> checkAndUpdate(BuildContext context) async {
    FeedbackUtil.showLoading('正在检查更新...');
    try {
      final String baseUrl = await ServerConfigProvider.getBaseUrl();
      final String versionUrl =
          Uri.parse(baseUrl).resolve('static/app/pad/version.json').toString();

      final Dio dio = _createDio();
      final Response<dynamic> response = await dio.get<dynamic>(
        versionUrl,
        queryParameters: <String, dynamic>{
          '_t': DateTime.now().millisecondsSinceEpoch,
        },
        options: Options(responseType: ResponseType.json),
      );

      final Map<String, dynamic>? jsonMap = _parseJsonMap(response.data);
      if (jsonMap == null) {
        FeedbackUtil.dismissLoading();
        FeedbackUtil.showError('版本信息格式错误');
        return;
      }

      final AppVersionInfo remote = AppVersionInfo.fromJson(jsonMap);
      if (remote.versionCode <= 0) {
        FeedbackUtil.dismissLoading();
        FeedbackUtil.showError('远端版本号无效');
        return;
      }

      final Map<String, dynamic> localVersion = await _getAppVersion();
      final String localVersionName =
          (localVersion['versionName'] ?? '1.0.0').toString();
      final int localVersionCode =
          (localVersion['versionCode'] as num?)?.toInt() ?? 0;

      FeedbackUtil.dismissLoading();

      if (remote.versionCode <= localVersionCode) {
        FeedbackUtil.showSuccess('当前已是最新版本 (v$localVersionName)');
        return;
      }

      if (!context.mounted) return;

      final bool confirmed = await _showUpdateConfirmDialog(
        context,
        localVersionName: localVersionName,
        remote: remote,
      );

      if (!confirmed || !context.mounted) return;

      final String? downloadUrl = _resolveDownloadUrl(baseUrl, remote.url);
      if (downloadUrl == null || downloadUrl.isEmpty) {
        FeedbackUtil.showError('未配置有效的安装包下载地址');
        return;
      }

      await _downloadAndInstall(context, downloadUrl, remote);
    } on DioException catch (e) {
      FeedbackUtil.dismissLoading();
      FeedbackUtil.showError('检查更新失败：${e.message ?? '网络异常'}');
    } catch (e) {
      FeedbackUtil.dismissLoading();
      FeedbackUtil.showError('检查更新失败：$e');
    }
  }

  static Map<String, dynamic>? _parseJsonMap(dynamic data) {
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    if (data is String && data.trim().isNotEmpty) {
      try {
        final dynamic decoded = jsonDecode(data);
        if (decoded is Map) {
          return Map<String, dynamic>.from(decoded);
        }
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  static String? _resolveDownloadUrl(String baseUrl, String rawUrl) {
    final String trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;

    final Uri baseUri = Uri.parse(baseUrl);
    final Uri? parsed = Uri.tryParse(trimmed);
    if (parsed == null) return null;

    if (!parsed.hasScheme) {
      return baseUri.resolveUri(parsed).toString();
    }

    if (parsed.host == '127.0.0.1' || parsed.host == 'localhost') {
      return parsed
          .replace(
            scheme: baseUri.scheme,
            host: baseUri.host,
            port: baseUri.hasPort ? baseUri.port : null,
          )
          .toString();
    }

    return parsed.toString();
  }

  static Future<bool> _showUpdateConfirmDialog(
    BuildContext context, {
    required String localVersionName,
    required AppVersionInfo remote,
  }) async {
    final String contentText = remote.discretion.isNotEmpty
        ? '当前版本：v$localVersionName\n最新版本：v${remote.version}\n\n更新说明：\n${remote.discretion}'
        : '当前版本：v$localVersionName\n最新版本：v${remote.version}\n\n是否立即下载并安装更新？';

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          '发现新版本 v${remote.version}',
          style: const TextStyle(color: Colors.black),
        ),
        content: Text(contentText),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('暂不更新'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('立即更新'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  static Future<void> _downloadAndInstall(
    BuildContext context,
    String downloadUrl,
    AppVersionInfo remote,
  ) async {
    final String cacheDir = await _getCacheDir();
    final String savePath = '$cacheDir/app_update_${remote.versionCode}.apk';
    final File targetFile = File(savePath);
    if (await targetFile.exists()) {
      await targetFile.delete();
    }

    final ValueNotifier<double> progressNotifier = ValueNotifier<double>(0.0);
    final CancelToken cancelToken = CancelToken();
    bool dialogClosed = false;

    if (!context.mounted) {
      progressNotifier.dispose();
      return;
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            '正在下载 v${remote.version}',
            style: const TextStyle(color: Colors.black),
          ),
          content: ValueListenableBuilder<double>(
            valueListenable: progressNotifier,
            builder: (_, progress, _) {
              final bool isIndeterminate = progress < 0;
              final int percent =
                  isIndeterminate ? 0 : (progress * 100).clamp(0, 100).toInt();
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LinearProgressIndicator(
                    value: isIndeterminate ? null : progress,
                  ),
                  const SizedBox(height: 12),
                  Text(isIndeterminate ? '正在下载安装包...' : '已下载 $percent%'),
                ],
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                if (!cancelToken.isCancelled) {
                  cancelToken.cancel('用户取消下载');
                }
                if (!dialogClosed && Navigator.of(dialogContext).canPop()) {
                  dialogClosed = true;
                  Navigator.of(dialogContext).pop();
                }
              },
              child: const Text('取消下载'),
            ),
          ],
        );
      },
    );

    void closeProgressDialog() {
      if (!dialogClosed && context.mounted) {
        final navigator = Navigator.of(context, rootNavigator: true);
        if (navigator.canPop()) {
          dialogClosed = true;
          navigator.pop();
        }
      }
    }

    try {
      final Dio downloadDio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(minutes: 5),
        ),
      );

      await downloadDio.download(
        downloadUrl,
        savePath,
        cancelToken: cancelToken,
        onReceiveProgress: (received, total) {
          if (total > 0) {
            progressNotifier.value = received / total;
          } else {
            progressNotifier.value = -1;
          }
        },
      );

      closeProgressDialog();
      if (!context.mounted) return;
      await _triggerInstall(context, savePath);
    } on DioException catch (e) {
      closeProgressDialog();
      if (CancelToken.isCancel(e)) {
        FeedbackUtil.showError('已取消更新下载');
      } else {
        FeedbackUtil.showError('下载安装包失败：${e.message ?? '网络异常'}');
      }
    } catch (e) {
      closeProgressDialog();
      FeedbackUtil.showError('下载安装包失败：$e');
    } finally {
      progressNotifier.dispose();
    }
  }

  static Future<void> _triggerInstall(
    BuildContext context,
    String savePath,
  ) async {
    try {
      final String status = await _installApk(savePath);
      if (status == 'permission_required' && context.mounted) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text(
              '需要安装权限',
              style: TextStyle(color: Colors.black),
            ),
            content: const Text(
              '请在系统设置中开启“允许安装未知应用”权限后，点击“立即安装”继续安装。',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () async {
                  Navigator.pop(dialogContext);
                  if (context.mounted) {
                    await _triggerInstall(context, savePath);
                  }
                },
                child: const Text('立即安装'),
              ),
            ],
          ),
        );
      }
    } on PlatformException catch (e) {
      FeedbackUtil.showError('调起安装失败：${e.message ?? e.code}');
    } catch (e) {
      FeedbackUtil.showError('调起安装失败：$e');
    }
  }
}
