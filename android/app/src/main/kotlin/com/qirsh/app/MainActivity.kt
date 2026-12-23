package com.qirsh.app

import android.content.ActivityNotFoundException
import android.content.Context
import android.os.Build
import android.os.Bundle
import android.provider.ContactsContract
import android.telephony.TelephonyManager
import androidx.activity.result.contract.ActivityResultContracts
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

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // The app switcher shows no money. Screenshots still work.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) setRecentsScreenshotEnabled(false)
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
