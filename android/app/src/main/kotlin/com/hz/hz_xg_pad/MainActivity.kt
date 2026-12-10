package com.hz.hz_xg_pad

import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    companion object {
        private const val UPDATE_CHANNEL = "com.hz.hz_xg_pad/app_update"
        private const val TSC_PRINTER_CHANNEL = "com.hz.hz_xg_pad/tsc_printer"
    }

    private lateinit var tscPrinterHelper: TscUsbPrinterHelper

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        tscPrinterHelper = TscUsbPrinterHelper(this)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, TSC_PRINTER_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "printPdf" -> {
                        val pdfBytes = call.argument<ByteArray>("pdfBytes")
                        if (pdfBytes == null || pdfBytes.isEmpty()) {
                            result.success(
                                mapOf(
                                    "success" to false,
                                    "pagesPrinted" to 0,
                                    "errorMessage" to "PDF 数据为空"
                                )
                            )
                            return@setMethodCallHandler
                        }
                        val vendorId = call.argument<Int>("vendorId") ?: 4611
                        val widthMm = call.argument<Int>("widthMm") ?: 100
                        val heightMm = call.argument<Int>("heightMm") ?: 70
                        val gapMm = call.argument<Int>("gapMm") ?: 2
                        val horizontalMarginMm = call.argument<Int>("horizontalMarginMm") ?: 3
                        val dpi = call.argument<Int>("dpi") ?: 203

                        tscPrinterHelper.printPdf(
                            pdfBytes = pdfBytes,
                            vendorId = vendorId,
                            widthMm = widthMm,
                            heightMm = heightMm,
                            gapMm = gapMm,
                            horizontalMarginMm = horizontalMarginMm,
                            dpi = dpi
                        ) { success, pagesPrinted, errorMessage ->
                            result.success(
                                mapOf(
                                    "success" to success,
                                    "pagesPrinted" to pagesPrinted,
                                    "errorMessage" to errorMessage
                                )
                            )
                        }
                    }

                    "checkPrinterAvailable" -> {
                        val vendorId = call.argument<Int>("vendorId") ?: 4611
                        tscPrinterHelper.checkPrinterAvailable(vendorId) { available ->
                            result.success(available)
                        }
                    }

                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getAppVersion" -> {
                        try {
                            val packageInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                packageManager.getPackageInfo(
                                    packageName,
                                    PackageManager.PackageInfoFlags.of(0)
                                )
                            } else {
                                @Suppress("DEPRECATION")
                                packageManager.getPackageInfo(packageName, 0)
                            }
                            val versionName = packageInfo.versionName ?: "1.0.0"
                            val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                                packageInfo.longVersionCode
                            } else {
                                @Suppress("DEPRECATION")
                                packageInfo.versionCode.toLong()
                            }
                            result.success(
                                mapOf(
                                    "versionName" to versionName,
                                    "versionCode" to versionCode
                                )
                            )
                        } catch (e: Exception) {
                            result.error("VERSION_ERROR", e.message, null)
                        }
                    }

                    "getCacheDir" -> {
                        val dir = externalCacheDir ?: cacheDir
                        result.success(dir.absolutePath)
                    }

                    "installApk" -> {
                        val filePath = call.argument<String>("filePath")
                        if (filePath.isNullOrBlank()) {
                            result.error("INVALID_PATH", "APK 文件路径为空", null)
                            return@setMethodCallHandler
                        }
                        val apkFile = File(filePath)
                        if (!apkFile.exists()) {
                            result.error("FILE_NOT_FOUND", "APK 文件不存在: $filePath", null)
                            return@setMethodCallHandler
                        }

                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                            !packageManager.canRequestPackageInstalls()
                        ) {
                            val permissionIntent = Intent(
                                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                Uri.parse("package:$packageName")
                            ).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(permissionIntent)
                            result.success("permission_required")
                            return@setMethodCallHandler
                        }

                        try {
                            val contentUri = FileProvider.getUriForFile(
                                this,
                                "$packageName.update.fileprovider",
                                apkFile
                            )
                            val installIntent = Intent(Intent.ACTION_VIEW).apply {
                                setDataAndType(contentUri, "application/vnd.android.package-archive")
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            startActivity(installIntent)
                            result.success("ok")
                        } catch (e: Exception) {
                            result.error("INSTALL_ERROR", e.message, null)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }
}
