import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:image/image.dart' as g_image;

import 'image_processor.dart';
import 'printer_config.dart';
import 'tspl_commands.dart';
import 'usb_printer.dart';

/// 打印结果。
class PrintResult {
  PrintResult({
    required this.success,
    this.errorMessage,
    this.pagesPrinted = 0,
  });

  final bool success;
  final String? errorMessage;
  final int pagesPrinted;

  factory PrintResult.ok(int pages) =>
      PrintResult(success: true, pagesPrinted: pages);

  factory PrintResult.fail(String message) =>
      PrintResult(success: false, errorMessage: message);
}

/// 打印服务：编排 PDF 光栅化 → 图像处理 → TSPL 指令 → USB 发送。
///
/// 迁移自 hz_smart_service 的 webservice.dart webPrint() 逻辑。
class PrintService {
  PrintService({UsbPrinterManager? usbManager})
      : _usbManager = usbManager ?? UsbPrinterManager();

  static const MethodChannel _tscChannel =
      MethodChannel('com.hz.hz_xg_pad/tsc_printer');

  final UsbPrinterManager _usbManager;

  /// 打印 PDF 字节数据（通过 Android 原生 tscsdk.jar）。
  Future<PrintResult> printPdf({
    required Uint8List pdfBytes,
    int widthMm = PrinterConfig.defaultWidthMm,
    int heightMm = PrinterConfig.defaultHeightMm,
    int horizontalMarginMm = PrinterConfig.defaultHorizontalMarginMm,
    int quantity = 1,
    String? printerVendorId,
    void Function(int current, int total)? onProgress,
  }) async {
    if (pdfBytes.isEmpty) {
      return PrintResult.fail('PDF 数据为空');
    }

    final int vendorId =
        int.tryParse(printerVendorId ?? PrinterConfig.tscVendorId) ?? 4611;

    try {
      final int copies = quantity < 1 ? 1 : quantity;
      int totalPages = 0;

      for (int i = 0; i < copies; i++) {
        onProgress?.call(i + 1, copies);
        final Map<Object?, Object?>? res =
            await _tscChannel.invokeMapMethod<Object?, Object?>(
          'printPdf',
          <String, dynamic>{
            'pdfBytes': pdfBytes,
            'vendorId': vendorId,
            'widthMm': widthMm,
            'heightMm': heightMm,
            'gapMm': PrinterConfig.defaultGapMm,
            'horizontalMarginMm': horizontalMarginMm,
            'dpi': PrinterConfig.dpi,
          },
        );

        final bool success = res?['success'] == true;
        if (!success) {
          final String err =
              res?['errorMessage']?.toString() ?? 'TSC SDK 打印失败';
          return PrintResult.fail(err);
        }
        final int pages = (res?['pagesPrinted'] as int?) ?? 1;
        totalPages += pages;
      }

      return PrintResult.ok(totalPages);
    } on PlatformException catch (e) {
      return PrintResult.fail('原生打印通道异常：${e.message ?? e.code}');
    } catch (e) {
      return PrintResult.fail('打印异常：$e');
    }
  }

  /// 打印一组 ui.Image（每张作为一个标签）。
  Future<PrintResult> printImages({
    required List<ui.Image> images,
    int widthMm = PrinterConfig.defaultWidthMm,
    int heightMm = PrinterConfig.defaultHeightMm,
    int quantity = 1,
    String? printerVendorId,
    void Function(int current, int total)? onProgress,
  }) async {
    if (images.isEmpty) {
      return PrintResult.fail('没有可打印的内容');
    }

    PrinterConnection? connection;
    try {
      connection = await _usbManager.connect(
        printerVendorId ?? PrinterConfig.tscVendorId,
      );

      final tspl = TsplCommands(connection);

      final String status = await tspl.status();
      if (status != '1') {
        return PrintResult.fail(status);
      }

      final double targetWidth = ImageProcessor.mmToPixels(widthMm).toDouble();
      final double targetHeight =
          ImageProcessor.mmToPixels(heightMm).toDouble();

      for (int i = 0; i < images.length; i++) {
        onProgress?.call(i + 1, images.length);

        final ui.Image scaled = await ImageProcessor.scaleToLabel(
          images[i],
          targetWidth,
          targetHeight,
        );
        final g_image.Image? gimg = await ImageProcessor.convertUiImage(scaled);

        await tspl.init(widthMm: widthMm, heightMm: heightMm);
        await tspl.bitmap(gimg);
        await tspl.print(quantity);
      }

      return PrintResult.ok(images.length);
    } on PrinterConnectException catch (e) {
      return PrintResult.fail('连接打印机出错，${e.message}');
    } catch (e) {
      return PrintResult.fail('打印异常：$e');
    } finally {
      if (connection != null) {
        await _usbManager.disconnect(connection);
      }
    }
  }

  /// 检查打印机是否可用（通过原生 USB 通道）。
  Future<bool> checkPrinterAvailable(String vendorId) async {
    try {
      final int parsedVendorId = int.tryParse(vendorId) ?? 4611;
      final bool? available = await _tscChannel.invokeMethod<bool>(
        'checkPrinterAvailable',
        <String, dynamic>{'vendorId': parsedVendorId},
      );
      return available == true;
    } catch (_) {
      return false;
    }
  }
}
