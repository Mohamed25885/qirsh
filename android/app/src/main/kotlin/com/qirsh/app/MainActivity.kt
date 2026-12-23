package com.qirsh.app

import android.content.Context
import android.os.Build
import android.os.Bundle
import android.telephony.TelephonyManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// A FragmentActivity: the fingerprint dialog needs one (ADR 0042).
class MainActivity : FlutterFragmentActivity() {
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
    }
}
