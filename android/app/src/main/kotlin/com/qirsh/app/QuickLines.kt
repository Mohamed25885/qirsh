package com.qirsh.app

import android.content.Context
import java.util.UUID
import javax.crypto.AEADBadTagException
import org.json.JSONObject

/** The lines typed in the quick entry box, encrypted until Qirsh opens and reads them (ADR 0067). */
class QuickLines(context: Context) {
    private val lines = context.getSharedPreferences("quick_lines", Context.MODE_PRIVATE)

    val isEmpty get() = lines.all.isEmpty()

    /** False when it couldn't be kept, which the user must hear about. */
    fun add(text: String): Boolean = try {
        val line = JSONObject().put("text", text).put("at", System.currentTimeMillis())
        lines.edit().putString(UUID.randomUUID().toString(), PhoneKey.encrypt(line.toString())).commit()
    } catch (e: Exception) {
        false
    }

    /** Each as id, text and time, oldest first. */
    fun all(): List<List<Any>> = lines.all.mapNotNull { (id, kept) ->
        try {
            val line = JSONObject(PhoneKey.decrypt(kept as String))
            listOf(id, line.getString("text"), line.getLong("at"))
        } catch (e: AEADBadTagException) {
            // Its key is gone, so nobody can ever read it.
            remove(id)
            null
        } catch (e: Exception) {
            // The Keystore may answer the next time.
            null
        }
    }.sortedBy { it[2] as Long }

    fun remove(id: String) = lines.edit().remove(id).commit()
}
