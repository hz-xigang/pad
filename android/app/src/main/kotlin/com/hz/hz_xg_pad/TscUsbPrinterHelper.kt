package com.hz.hz_xg_pad

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.pdf.PdfRenderer
import android.hardware.usb.UsbDevice
import android.hardware.usb.UsbManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.util.Log
import com.example.tscdll.TSCUSBActivity
import java.io.File
import java.util.concurrent.Executors
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * 基于 TSC 官方 tscsdk.jar (TSCUSBActivity) 的 USB PDF 打印封装。
 */
class TscUsbPrinterHelper(private val context: Context) {

    companion object {
        private const val TAG = "TscUsbPrinter"
        private const val ACTION_USB_PERMISSION = "com.hz.hz_xg_pad.USB_PERMISSION"
        private const val DEFAULT_VENDOR_ID = 4611
    }

    private val usbManager: UsbManager =
        context.getSystemService(Context.USB_SERVICE) as UsbManager
    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    fun printPdf(
        pdfBytes: ByteArray,
        vendorId: Int = DEFAULT_VENDOR_ID,
        widthMm: Int = 100,
        heightMm: Int = 70,
        gapMm: Int = 2,
        horizontalMarginMm: Int = 3,
        dpi: Int = 203,
        onResult: (success: Boolean, pagesPrinted: Int, errorMessage: String?) -> Unit
    ) {
        if (pdfBytes.isEmpty()) {
            postResult(onResult, false, 0, "PDF 数据为空")
            return
        }

        val device = findPrinterDevice(vendorId)
        if (device == null) {
            postResult(onResult, false, 0, "未找到匹配的 USB 打印机 (vendorId=$vendorId)")
            return
        }

        ensureUsbPermission(device) { granted ->
            if (!granted) {
                postResult(onResult, false, 0, "未获得 USB 打印机访问权限")
                return@ensureUsbPermission
            }

            // TSCUSBActivity 继承自 android.app.Activity，必须在拥有 Looper 的主线程实例化
            val tsc = TSCUSBActivity()

            executor.execute {
                executePrint(
                    tsc = tsc,
                    device = device,
                    pdfBytes = pdfBytes,
                    widthMm = widthMm,
                    heightMm = heightMm,
                    gapMm = gapMm,
                    horizontalMarginMm = horizontalMarginMm,
                    dpi = dpi,
                    onResult = onResult
                )
            }
        }
    }

    fun checkPrinterAvailable(
        vendorId: Int = DEFAULT_VENDOR_ID,
        onResult: (available: Boolean) -> Unit
    ) {
        val device = findPrinterDevice(vendorId)
        if (device == null) {
            mainHandler.post { onResult(false) }
            return
        }
        ensureUsbPermission(device) { granted ->
            mainHandler.post { onResult(granted) }
        }
    }

    private fun findPrinterDevice(vendorId: Int): UsbDevice? {
        val deviceList = usbManager.deviceList
        if (deviceList.isEmpty()) return null
        return deviceList.values.firstOrNull { it.vendorId == vendorId }
    }

    private fun ensureUsbPermission(device: UsbDevice, callback: (Boolean) -> Unit) {
        if (usbManager.hasPermission(device)) {
            callback(true)
            return
        }

        val receiver = object : BroadcastReceiver() {
            override fun onReceive(ctx: Context?, intent: Intent?) {
                if (intent?.action != ACTION_USB_PERMISSION) return
                try {
                    context.applicationContext.unregisterReceiver(this)
                } catch (_: Exception) {
                }
                val granted = intent.getBooleanExtra(UsbManager.EXTRA_PERMISSION_GRANTED, false)
                callback(granted)
            }
        }

        val filter = IntentFilter(ACTION_USB_PERMISSION)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.applicationContext.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("UnspecifiedRegisterReceiverFlag")
            context.applicationContext.registerReceiver(receiver, filter)
        }

        val permissionIntent = Intent(ACTION_USB_PERMISSION).apply {
            setPackage(context.packageName)
        }
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        val pendingIntent = PendingIntent.getBroadcast(context, 0, permissionIntent, flags)
        usbManager.requestPermission(device, pendingIntent)
    }

    private fun executePrint(
        tsc: TSCUSBActivity,
        device: UsbDevice,
        pdfBytes: ByteArray,
        widthMm: Int,
        heightMm: Int,
        gapMm: Int,
        horizontalMarginMm: Int,
        dpi: Int,
        onResult: (success: Boolean, pagesPrinted: Int, errorMessage: String?) -> Unit
    ) {
        val tempPdf = File(context.cacheDir, "tsc_print_${System.currentTimeMillis()}.pdf")
        var opened = false
        try {
            tempPdf.writeBytes(pdfBytes)
            val pageCount = tsc.getPDFPageCountbyFile(tempPdf)
            Log.d(TAG, "PDF bytes=${pdfBytes.size}, pageCount=$pageCount, target=${widthMm}x${heightMm}mm, marginX=${horizontalMarginMm}mm, dpi=$dpi")
            if (pageCount <= 0) {
                postResult(onResult, false, 0, "PDF 页数为 0 或文件无效")
                return
            }

            val openRes = tsc.openport(usbManager, device)
            if (openRes != "1") {
                postResult(onResult, false, 0, "打开 USB 打印机端口失败: $openRes")
                return
            }
            opened = true

            // 修复 tscsdk.jar 默认 TIMEOUT=100ms 过短导致大图 bulkTransfer 静默截断的问题
            patchTscTimeout(tsc, 5000)

            val targetW = (widthMm * dpi / 25.4).roundToInt()
            val targetH = (heightMm * dpi / 25.4).roundToInt()
            val marginPx = (horizontalMarginMm * dpi / 25.4).roundToInt().coerceAtLeast(0)
            val usableW = (targetW - marginPx * 2).coerceAtLeast(1)

            tsc.sendcommand("\r\nCLS\r\n")
            tsc.sendcommand("SIZE $widthMm mm, $heightMm mm\r\n")
            tsc.sendcommand("GAP $gapMm mm, 0 mm\r\n")
            tsc.sendcommand("DIRECTION 0\r\n")
            tsc.sendcommand("SET TEAR ON\r\n")

            ParcelFileDescriptor.open(tempPdf, ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
                PdfRenderer(pfd).use { renderer ->
                    for (i in 0 until renderer.pageCount) {
                        renderer.openPage(i).use { page ->
                            val scale = min(
                                usableW.toFloat() / page.width.toFloat(),
                                targetH.toFloat() / page.height.toFloat()
                            )
                            val bmpW = (page.width * scale).roundToInt().coerceAtLeast(1)
                            val bmpH = (page.height * scale).roundToInt().coerceAtLeast(1)
                            val xOffset = marginPx + ((usableW - bmpW) / 2).coerceAtLeast(0)
                            Log.d(TAG, "Rendering page $i: pt=${page.width}x${page.height} -> px=${bmpW}x${bmpH}, xOffset=$xOffset (usableW=$usableW, target=${targetW}x${targetH})")

                            val bitmap = Bitmap.createBitmap(bmpW, bmpH, Bitmap.Config.ARGB_8888)
                            try {
                                val canvas = Canvas(bitmap)
                                canvas.drawColor(Color.WHITE)
                                val matrix = Matrix().apply { setScale(scale, scale) }
                                page.render(bitmap, null, matrix, PdfRenderer.Page.RENDER_MODE_FOR_PRINT)

                                tsc.clearbuffer()
                                tsc.sendpicture(xOffset, 0, bitmap)
                                val printRes = tsc.printlabel(1, 1)
                                Log.d(TAG, "Page $i printlabel result=$printRes")
                            } finally {
                                bitmap.recycle()
                            }
                        }
                    }
                }
            }

            postResult(onResult, true, pageCount, null)
        } catch (e: Exception) {
            postResult(onResult, false, 0, "TSC 打印异常: ${e.message ?: e.toString()}")
        } finally {
            if (opened) {
                try {
                    tsc.closeport(3000)
                } catch (_: Exception) {
                }
            }
            try {
                if (tempPdf.exists()) {
                    tempPdf.delete()
                }
            } catch (_: Exception) {
            }
        }
    }

    private fun patchTscTimeout(tsc: TSCUSBActivity, timeoutMs: Int) {
        try {
            val field = TSCUSBActivity::class.java.getDeclaredField("TIMEOUT")
            field.isAccessible = true
            val oldVal = field.getInt(tsc)
            field.setInt(tsc, timeoutMs)
            Log.d(TAG, "Patched TSC TIMEOUT: $oldVal -> ${field.getInt(tsc)}")
        } catch (e: Exception) {
            Log.w(TAG, "Failed to patch TIMEOUT: ${e.message}")
        }
    }

    private fun postResult(
        onResult: (Boolean, Int, String?) -> Unit,
        success: Boolean,
        pagesPrinted: Int,
        errorMessage: String?
    ) {
        mainHandler.post {
            onResult(success, pagesPrinted, errorMessage)
        }
    }
}
