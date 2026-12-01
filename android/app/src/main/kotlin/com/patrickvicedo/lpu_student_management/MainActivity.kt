package com.patrickvicedo.lpu_student_management

import android.os.Build
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.location.LocationManager
import android.provider.Settings
import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "lpu.campus/device")
            .setMethodCallHandler { call, result ->
                if (call.method == "getDevice") {
                    result.success(mapOf(
                        "manufacturer" to Build.MANUFACTURER,
                        "model" to Build.MODEL,
                        "release" to Build.VERSION.RELEASE
                    ))
                } else if (call.method == "getStatus") {
                    try {
                        val connectivity = getSystemService(CONNECTIVITY_SERVICE) as ConnectivityManager
                        val capabilities = connectivity.getNetworkCapabilities(connectivity.activeNetwork)
                        val network = when {
                            capabilities == null -> "Offline"
                            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> "Wi-Fi connected"
                            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> "Mobile connected"
                            else -> "Connected"
                        }
                        val locations = getSystemService(LOCATION_SERVICE) as LocationManager
                        val gps = if (locations.isProviderEnabled(LocationManager.GPS_PROVIDER)) "GPS enabled" else "GPS disabled"
                        val preferences = getSharedPreferences("lpu_status", MODE_PRIVATE)
                        val saved = preferences.edit().putString("probe", "check").commit()
                        val storage = if (saved && preferences.getString("probe", "") == "check") "Writable" else "Unavailable"
                        preferences.edit().remove("probe").apply()
                        result.success(mapOf("Network" to network, "GPS" to gps, "Storage" to storage))
                    } catch (error: Exception) {
                        result.error("STATUS_FAILED", error.message, null)
                    }
                } else if (call.method == "openLocation") {
                    try {
                        startActivity(android.content.Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS))
                        result.success("Location controls opened")
                    } catch (error: Exception) {
                        result.error("LOCATION_FAILED", error.message, null)
                    }
                } else {
                    result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "lpu.campus/files")
            .setMethodCallHandler { call, result ->
                if (call.method != "exportText") {
                    result.notImplemented()
                } else if (pendingExport != null) {
                    result.error("BUSY", "An export is already open", null)
                } else {
                    pendingExport = result
                    exportContents = call.argument<String>("contents") ?: ""
                    try {
                        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "text/plain"
                            putExtra(Intent.EXTRA_TITLE, "student_info.txt")
                        }
                        startActivityForResult(intent, 703)
                    } catch (error: Exception) {
                        pendingExport = null
                        exportContents = ""
                        result.error("EXPORT_FAILED", error.message, null)
                    }
                }
            }
    }

    private var pendingExport: MethodChannel.Result? = null
    private var exportContents = ""

    @Deprecated("Android activity result compatibility")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 703) return
        val result = pendingExport ?: return
        pendingExport = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            exportContents = ""
            return
        }
        try {
            val stream = contentResolver.openOutputStream(uri)
                ?: throw IllegalStateException("Cannot open selected file")
            stream.use { it.write(exportContents.toByteArray(Charsets.UTF_8)) }
            result.success(uri.toString())
        } catch (error: Exception) {
            result.error("EXPORT_FAILED", error.message, null)
        } finally {
            exportContents = ""
        }
    }
}
