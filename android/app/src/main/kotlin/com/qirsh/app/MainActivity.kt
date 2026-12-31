package com.qirsh.app

import android.app.ActivityManager
import android.content.ActivityNotFoundException
import android.Manifest
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.ContactsContract
import android.provider.Settings
import android.provider.Telephony
import android.telephony.TelephonyManager
import android.view.WindowManager
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// A FragmentActivity: the fingerprint dialog needs one (ADR 0042).
class MainActivity : FlutterFragmentActivity() {
    private var contactResult: MethodChannel.Result? = null

    // The phone's own picker lets Qirsh read the one contact the user picked,
    // so it needs no contacts permission (ADR 0034).
    private val contactPicker = registerForActivityResult(ActivityResultContracts.PickContact()) { uri ->
        val name = try {
            uri?.let {
                contentResolver.query(it, arrayOf(ContactsContract.Contacts.DISPLAY_NAME), null, null, null)
            }?.use { row -> if (row.moveToFirst()) row.getString(0) else null }
        } catch (e: RuntimeException) {
            null
        }
        contactResult?.success(name)
        contactResult = null
    }

    private var smsResult: MethodChannel.Result? = null

    private val smsPermission = registerForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        smsResult?.success(granted)
        smsResult = null
    }

    private fun canReadSms() =
        checkSelfPermission(Manifest.permission.READ_SMS) == PackageManager.PERMISSION_GRANTED

    /** The SMS received since [from], oldest first, each as sender, text and time. Nothing is kept. */
    private fun smsSince(from: Long): List<List<Any>> {
        val found = mutableListOf<List<Any>>()
        contentResolver.query(
            Telephony.Sms.Inbox.CONTENT_URI,
            arrayOf(Telephony.Sms.ADDRESS, Telephony.Sms.BODY, Telephony.Sms.DATE),
            "${Telephony.Sms.DATE} >= ?",
            arrayOf(from.toString()),
            "${Telephony.Sms.DATE} ASC",
        )?.use { row ->
            while (row.moveToNext()) {
                found += listOf(row.getString(0) ?: "", row.getString(1) ?: "", row.getLong(2))
            }
        }
        return found
    }

    /** Android's own page for Qirsh, or the list of apps when the phone has no such page. */
    private fun openNotificationAccess() {
        val list = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
        val page = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS).putExtra(
                Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME,
                ComponentName(this, BankNotificationListener::class.java).flattenToString(),
            )
        } else {
            list
        }
        try {
            startActivity(page)
        } catch (e: ActivityNotFoundException) {
            startActivity(list)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // The app switcher shows no money. Screenshots still work.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) setRecentsScreenshotEnabled(false)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        // The queue ends with its engine, so the notice must too.
        if (ReadingService.started) stopService(Intent(this, ReadingService::class.java))
        ReadingService.stopAsked = true
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The countries of the mobile network (ADR 0012) and of the SIM card (ADR 0057).
        // They need no permission.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "qirsh/location")
            .setMethodCallHandler { call, result ->
                val phone = getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
                when (call.method) {
                    "networkCountry" -> result.success(phone?.networkCountryIso)
                    "homeCountry" -> result.success(phone?.simCountryIso)
                    else -> result.notImplemented()
                }
            }
        // Reading a receipt goes on after the user leaves (ADR 0061).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "qirsh/background")
            .setMethodCallHandler { call, result ->
                val service = Intent(this, ReadingService::class.java)
                when (call.method) {
                    "start" -> try {
                        ReadingService.stopAsked = false
                        service.putExtra(ReadingService.NOTICE, call.argument<String>("notice"))
                        service.putExtra(ReadingService.CHANNEL_NAME, call.argument<String>("channel"))
                        ContextCompat.startForegroundService(this, service)
                        result.success(null)
                    } catch (e: IllegalStateException) {
                        // Not from the background: the read then lasts as long as the app does.
                        result.error("background", null, null)
                    }
                    "stop" -> {
                        // Stopping one that hasn't shown its notice yet would crash the app.
                        if (ReadingService.started) stopService(service) else ReadingService.stopAsked = true
                        ReadingService.started = false
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        // Whether the on-device model fits this phone (ADR 0063), and what a Sync needs (ADR 0064).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "qirsh/phone")
            .setMethodCallHandler { call, result ->
                if (call.method == "longDownloads") {
                    result.success(Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
                } else if (call.method == "room") {
                    val memory = ActivityManager.MemoryInfo()
                    getSystemService(ActivityManager::class.java).getMemoryInfo(memory)
                    result.success(
                        mapOf(
                            "runsModels" to ("arm64-v8a" in Build.SUPPORTED_64_BIT_ABIS),
                            "memory" to memory.totalMem,
                            "freeSpace" to filesDir.usableSpace,
                        )
                    )
                } else if (call.method == "keepScreenOn") {
                    if (call.arguments == true) {
                        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    } else {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    }
                    result.success(null)
                } else if (call.method == "openAppSettings") {
                    try {
                        startActivity(
                            Intent(
                                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                Uri.fromParts("package", packageName, null),
                            )
                        )
                        result.success(null)
                    } catch (e: ActivityNotFoundException) {
                        result.error("settings", null, null)
                    }
                } else {
                    result.notImplemented()
                }
            }
        // Bank Messages (ADR 0058).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "qirsh/sms")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "allowed" -> result.success(canReadSms())
                    "ask" -> {
                        smsResult?.success(false)
                        smsResult = result
                        smsPermission.launch(Manifest.permission.READ_SMS)
                    }
                    "since" -> if (!canReadSms()) {
                        result.success(emptyList<Any>())
                    } else {
                        val from = (call.arguments as Number).toLong()
                        Thread {
                            val found = try { smsSince(from) } catch (e: RuntimeException) { null }
                            runOnUiThread {
                                if (found == null) result.error("sms", null, null) else result.success(found)
                            }
                        }.start()
                    }
                    else -> result.notImplemented()
                }
            }
        // Banking apps' notifications (ADR 0059).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "qirsh/notifications")
            .setMethodCallHandler { call, result ->
                val waiting = WaitingNotifications(applicationContext)
                when (call.method) {
                    "allowed" -> result.success(mayReadNotifications(this))
                    "openSettings" -> try {
                        openNotificationAccess()
                        result.success(true)
                    } catch (e: ActivityNotFoundException) {
                        result.success(false)
                    }
                    "watch" -> {
                        waiting.watch(call.argument<Boolean>("on") == true, call.argument<List<String>>("apps"))
                        result.success(null)
                    }
                    "waiting" -> result.success(waiting.all())
                    "remove" -> {
                        waiting.remove(call.arguments as String)
                        result.success(null)
                    }
                    "apps" -> Thread {
                        val found = try { phoneApps(applicationContext) } catch (e: RuntimeException) { emptyList() }
                        runOnUiThread { result.success(found) }
                    }.start()
                    else -> result.notImplemented()
                }
            }
        // Quick entry without opening Qirsh (ADR 0067).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "qirsh/quick_entry")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "waiting" -> result.success(QuickLines(applicationContext).all())
                    "remove" -> {
                        val lines = QuickLines(applicationContext)
                        lines.remove(call.arguments as String)
                        if (lines.isEmpty) InboxReminder.cancel(applicationContext)
                        result.success(null)
                    }
                    "remindAt" -> {
                        InboxReminder.plan(applicationContext, call.arguments<Map<String, Any?>>().orEmpty())
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "qirsh/contacts")
            .setMethodCallHandler { call, result ->
                if (call.method != "pickName") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                contactResult?.success(null)
                contactResult = result
                try {
                    contactPicker.launch(null)
                } catch (e: ActivityNotFoundException) {
                    contactResult = null
                    result.success(null)
                }
            }
    }
}
