package com.qirsh.app

import android.Manifest
import android.app.Notification
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.provider.Telephony
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Base64
import java.security.GeneralSecurityException
import java.security.KeyStore
import java.util.UUID
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec
import org.json.JSONObject

/**
 * Keeps the notifications of banking apps waiting, encrypted, until Qirsh opens and
 * reads them (ADR 0059). Every other notification is ignored at once.
 */
class BankNotificationListener : NotificationListenerService() {
    // Android posts the same notification again when it changes. In memory only.
    private val seen = object : LinkedHashMap<String, Int>() {
        override fun removeEldestEntry(eldest: Map.Entry<String, Int>) = size > 100
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        val waiting = WaitingNotifications(this)
        if (!waiting.on || sbn.packageName == packageName) return
        val shown = sbn.notification
        if (sbn.isOngoing || shown.flags and Notification.FLAG_GROUP_SUMMARY != 0) return

        val isMessagesApp = sbn.packageName == Telephony.Sms.getDefaultSmsPackage(this)
        if (isMessagesApp) {
            // The SMS itself is read instead (ADR 0058).
            if (checkSelfPermission(Manifest.permission.READ_SMS) == PackageManager.PERMISSION_GRANTED) return
        } else if (!waiting.watches(sbn.packageName, appName(this, sbn.packageName))) {
            return
        }

        val title = shown.extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim().orEmpty()
        val body = (shown.extras.getCharSequence(Notification.EXTRA_BIG_TEXT)
            ?: shown.extras.getCharSequence(Notification.EXTRA_TEXT))?.toString()?.trim().orEmpty()
        // The first money check: no number, no money.
        if (body.none(Char::isDigit) && title.none(Char::isDigit)) return
        val at = shown.`when`.takeIf { it in 1..sbn.postTime } ?: sbn.postTime
        val mark = "$title\n$body\n$at".hashCode()
        if (seen.put(sbn.key, mark) == mark) return

        val name = appName(this, sbn.packageName)
        val sender = if (isMessagesApp) title else name
        val text = if (isMessagesApp || title.isEmpty() || title == name) body else "$title. $body"
        waiting.add(if (isMessagesApp) null else sbn.packageName, sender, text, at)
    }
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
        settings.edit().putBoolean("on", on).putStringSet("apps", apps?.toSet()).commit()
        if (!on) messages.edit().clear().commit()
    }

    fun add(app: String?, sender: String, text: String, at: Long) {
        // One more than Qirsh accepts, so that a longer one is still refused (ADR 0022).
        val message = JSONObject().put("app", app).put("sender", sender).put("text", text.take(501)).put("at", at)
        try {
            messages.edit().putString(UUID.randomUUID().toString(), encrypt(message.toString())).commit()
        } catch (e: Exception) {
            // Without the Keystore nothing can be kept safely, so nothing is kept.
        }
    }

    /** Each as id, app (null for an SMS), sender, text and time, oldest first. */
    fun all(): List<List<Any?>> = messages.all.mapNotNull { (id, kept) ->
        try {
            val m = JSONObject(decrypt(kept as String))
            listOf(id, if (m.has("app")) m.getString("app") else null, m.getString("sender"), m.getString("text"), m.getLong("at"))
        } catch (e: GeneralSecurityException) {
            // Its key is gone, so nobody can ever read it.
            remove(id)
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
    }
}
