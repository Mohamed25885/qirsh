package com.qirsh.app

import android.Manifest
import android.app.Notification
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Telephony
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Base64
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import java.security.KeyStore
import java.util.UUID
import javax.crypto.AEADBadTagException
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec
import kotlin.math.abs
import org.json.JSONObject

/**
 * Keeps the notifications of banking apps waiting, encrypted, until Qirsh opens and
 * reads them (ADR 0059). Every other notification is ignored at once.
 */
class BankNotificationListener : NotificationListenerService() {
    override fun onNotificationPosted(sbn: StatusBarNotification) {
        try {
            keep(sbn)
        } catch (e: RuntimeException) {
            // Another app's notification must never take Qirsh down.
        }
    }

    /** The user took the access back: what waits is forgotten, even while Qirsh stays closed. */
    override fun onListenerDisconnected() {
        val app = applicationContext
        val forget = Runnable { if (!mayReadNotifications(app)) WaitingNotifications(app).watch(false, null) }
        forget.run()
        // Android 8 and older write the user's choice down a moment later.
        Handler(Looper.getMainLooper()).postDelayed(forget, 2000)
    }

    private fun keep(sbn: StatusBarNotification) {
        val waiting = WaitingNotifications(this)
        if (!waiting.on || sbn.packageName == packageName) return
        val shown = sbn.notification
        if (sbn.isOngoing || shown.flags and Notification.FLAG_GROUP_SUMMARY != 0) return

        val title = shown.extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim().orEmpty()
        val body = (shown.extras.getCharSequence(Notification.EXTRA_BIG_TEXT)
            ?: shown.extras.getCharSequence(Notification.EXTRA_TEXT))?.toString()?.trim().orEmpty()
        val at = shown.`when`.takeIf { it in 1..sbn.postTime } ?: sbn.postTime

        if (sbn.packageName == Telephony.Sms.getDefaultSmsPackage(this)) {
            // The SMS itself is read instead (ADR 0058).
            if (checkSelfPermission(Manifest.permission.READ_SMS) == PackageManager.PERMISSION_GRANTED) return
            // One notification can show several SMS.
            val all = NotificationCompat.MessagingStyle.extractMessagingStyleFromNotification(shown)?.messages.orEmpty()
            if (all.isEmpty()) waiting.add(null, title, body, at)
            for (m in all) waiting.add(null, title, m.text?.toString()?.trim().orEmpty(), m.timestamp)
            return
        }
        val name = appName(this, sbn.packageName)
        if (!waiting.watches(sbn.packageName, name)) return
        val text = if (title.isEmpty() || title == name) body else "$title. $body"
        waiting.add(sbn.packageName, name, text, at)
    }
}

/** Whether the user lets Qirsh read notifications. */
fun mayReadNotifications(context: Context) = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
    context.getSystemService(NotificationManager::class.java)
        .isNotificationListenerAccessGranted(ComponentName(context, BankNotificationListener::class.java))
} else {
    NotificationManagerCompat.getEnabledListenerPackages(context).contains(context.packageName)
}

fun appName(context: Context, app: String): String = try {
    context.packageManager.run { getApplicationLabel(getApplicationInfo(app, 0)).toString() }
} catch (e: PackageManager.NameNotFoundException) {
    app
}

private val bankWords = Regex(
    "bank|banque|\\bcib\\b|\\bnbe\\b|\\bqnb\\b|\\bhsbc\\b|instapay|wallet|\\bpay\\b|\\bcash\\b|بنك|مصرف|محفظ|كاش|انستاباي|إنستاباي",
    RegexOption.IGNORE_CASE,
)

/** The apps the user can open, each as package, name and whether it looks like a bank's. */
fun phoneApps(context: Context): List<List<Any>> {
    val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
    return context.packageManager.queryIntentActivities(launcher, 0)
        .map { it.activityInfo.packageName }
        .distinct()
        .filter { it != context.packageName }
        .map { app -> appName(context, app).let { listOf(app, it, bankWords.containsMatchIn(it)) } }
        .sortedBy { (it[1] as String).lowercase() }
}

/** The encrypted wait, and which apps it is for. The key never leaves Android's Keystore. */
class WaitingNotifications(private val context: Context) {
    private val settings = context.getSharedPreferences("bank_notifications", Context.MODE_PRIVATE)
    private val messages = context.getSharedPreferences("bank_notifications_waiting", Context.MODE_PRIVATE)

    val on get() = settings.getBoolean("on", false)

    /** With none picked, the apps whose name looks like a bank's. */
    fun watches(app: String, name: String) =
        settings.getStringSet("apps", null)?.contains(app) ?: bankWords.containsMatchIn(name)

    fun watch(on: Boolean, apps: List<String>?) {
        val edit = settings.edit().putBoolean("on", on).putStringSet("apps", apps?.toSet())
        if (!on) edit.remove("since").remove("seen") else if (!this.on) edit.putLong("since", System.currentTimeMillis())
        edit.commit()
        if (!on) messages.edit().clear().commit()
    }

    /** Keeps one message, unless it has no number, is older than the switch, or was kept before. */
    fun add(app: String?, sender: String, text: String, at: Long) {
        // The first money check: no number, no money.
        if (text.none(Char::isDigit) || at < settings.getLong("since", 0)) return
        // One more than Qirsh accepts, so that a longer one is still refused (ADR 0022).
        val message = JSONObject().put("app", app).put("sender", sender).put("text", text.take(501)).put("at", at)
        val kept = try {
            encrypt(message.toString())
        } catch (e: Exception) {
            // Without the Keystore nothing can be kept safely, so nothing is kept.
            return
        }
        if (seenBefore("$app\n$sender\n$text".hashCode(), at)) return
        messages.edit().putString(UUID.randomUUID().toString(), kept).commit()
    }

    /**
     * Android posts a notification again when it changes, and after a restart. Only a number made
     * from each of the last 100 texts is remembered, from which nobody can get the text back.
     */
    private fun seenBefore(mark: Int, at: Long): Boolean {
        val seen = settings.getString("seen", null).orEmpty().split(' ').filter { it.isNotEmpty() }
        val again = seen.any {
            val (oldMark, oldAt) = it.split(':')
            oldMark.toInt() == mark && abs(oldAt.toLong() - at) <= SAME_MESSAGE
        }
        if (!again) settings.edit().putString("seen", (seen + "$mark:$at").takeLast(100).joinToString(" ")).commit()
        return again
    }

    /** Each as id, app (null for an SMS), sender, text and time, oldest first. */
    fun all(): List<List<Any?>> = messages.all.mapNotNull { (id, kept) ->
        try {
            val m = JSONObject(decrypt(kept as String))
            listOf(id, if (m.has("app")) m.getString("app") else null, m.getString("sender"), m.getString("text"), m.getLong("at"))
        } catch (e: AEADBadTagException) {
            // Its key is gone, so nobody can ever read it.
            remove(id)
            null
        } catch (e: Exception) {
            // The Keystore may answer the next time.
            null
        }
    }.sortedBy { it[4] as Long }

    fun remove(id: String) = messages.edit().remove(id).commit()

    private fun key(): SecretKey {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (store.getKey(KEY, null) as? SecretKey)?.let { return it }
        return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore").run {
            init(
                KeyGenParameterSpec.Builder(KEY, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                    .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                    .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                    .build(),
            )
            generateKey()
        }
    }

    private fun encrypt(text: String): String {
        val cipher = Cipher.getInstance(AES).apply { init(Cipher.ENCRYPT_MODE, key()) }
        return Base64.encodeToString(cipher.iv + cipher.doFinal(text.toByteArray()), Base64.NO_WRAP)
    }

    private fun decrypt(kept: String): String {
        val bytes = Base64.decode(kept, Base64.NO_WRAP)
        val cipher = Cipher.getInstance(AES)
            .apply { init(Cipher.DECRYPT_MODE, key(), GCMParameterSpec(128, bytes, 0, IV_LENGTH)) }
        return String(cipher.doFinal(bytes, IV_LENGTH, bytes.size - IV_LENGTH))
    }

    private companion object {
        const val KEY = "bank_notifications"
        const val AES = "AES/GCM/NoPadding"
        const val IV_LENGTH = 12
        const val SAME_MESSAGE = 2 * 60 * 1000L
    }
}
