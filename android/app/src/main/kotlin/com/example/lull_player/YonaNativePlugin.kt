package com.example.lull_player

import android.app.Activity
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.media.MediaScannerConnection
import android.net.Uri
import android.provider.Settings
import androidx.core.app.NotificationManagerCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * کانال بومی «yona/native» — کارهای کوچکی که فقط از کد اندروید می‌شود:
 *  - scanFile: تازه‌سازی MediaStore بعد از ویرایش تگ یا حذف فایل
 *  - areNotificationsEnabled / isChannelBlocked: تشخیص دقیق روشن‌بودن اعلان
 *  - openAppNotificationSettings: صفحه‌ی اعلان مخصوص این اپ در تنظیمات گوشی
 *  - openMiuiAutostart / openMiuiBatterySaver: صفحات «خودراه‌اندازی» و
 *    «مصرف باتری» در امنیت‌سنج/پاورکیپر شیائومی (با جایگزین پیش‌فرض)
 */
class YonaNativePlugin(private val context: Context) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "yona/native"

        fun register(activity: Activity, messenger: BinaryMessenger) {
            val channel = MethodChannel(messenger, CHANNEL)
            channel.setMethodCallHandler(YonaNativePlugin(activity))
        }
    }

    private fun startActivitySafely(intent: Intent): Boolean {
        return try {
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    /** تلاش برای باز کردن یکی از کامپوننت‌های MIUI؛ اولین مورد موجود برنده است. */
    private fun tryComponents(components: List<String>): Boolean {
        for (spec in components) {
            val parts = spec.split("/")
            if (parts.size != 2) continue
            try {
                val intent = Intent()
                intent.component = ComponentName(parts[0], parts[1])
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                context.startActivity(intent)
                return true
            } catch (_: Exception) {
                // کامپوننت بعدی
            }
        }
        return false
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "scanFile" -> {
                val path = call.argument<String>("path")
                if (path != null) {
                    MediaScannerConnection.scanFile(context, arrayOf(path), null, null)
                }
                result.success(path != null)
            }

            "areNotificationsEnabled" -> {
                result.success(NotificationManagerCompat.from(context).areNotificationsEnabled())
            }

            "isChannelBlocked" -> {
                val id = call.argument<String>("channelId")
                val blocked = try {
                    val channel = NotificationManagerCompat.from(context)
                        .getNotificationChannel(id ?: "")
                    channel != null && channel.importance == NotificationManagerCompat.IMPORTANCE_NONE
                } catch (_: Exception) {
                    false
                }
                result.success(blocked)
            }

            "openAppNotificationSettings" -> {
                val ok = try {
                    val intent = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                        .putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
                    startActivitySafely(intent)
                } catch (_: Exception) {
                    false
                }
                result.success(ok)
            }

            "openMiuiAutostart" -> {
                // صفحه‌ی «خودراه‌اندازی» در برنامه‌ی امنیت شیائومی
                val ok = tryComponents(
                    listOf(
                        "com.miui.securitycenter/com.miui.permcenter.autostart.AutoStartManagementActivity",
                        "com.miui.securitycenter/com.miui.permcenter.autostart.AutoStartManagement"
                    )
                )
                if (!ok) {
                    startActivitySafely(
                        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                            .setData(Uri.fromParts("package", context.packageName, null))
                    )
                }
                result.success(true)
            }

            "openMiuiBatterySaver" -> {
                // صفحه‌ی «مصرف باتری / حفظ باتری» پاورکیپر شیائومی
                val ok = tryComponents(
                    listOf(
                        "com.miui.powerkeeper/com.miui.powerkeeper.ui.HiddenAppsConfigActivity",
                        "com.miui.securitycenter/com.miui.powercenter.PowerSettings",
                        "com.miui.powerkeeper/com.miui.powerkeeper.PowerConfig"
                    )
                )
                if (!ok) {
                    try {
                        startActivitySafely(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                    } catch (_: Exception) {
                        startActivitySafely(
                            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                                .setData(Uri.fromParts("package", context.packageName, null))
                        )
                    }
                }
                result.success(true)
            }

            else -> result.notImplemented()
        }
    }
}
