package com.qirsh.app

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Typeface
import android.graphics.fonts.Font
import android.graphics.fonts.FontFamily
import android.os.Bundle
import android.view.View
import android.view.ViewGroup
import android.view.inputmethod.EditorInfo
import android.widget.EditText
import android.widget.TextView
import androidx.core.widget.doAfterTextChanged
import java.util.Locale

/**
 * The quick entry box: one line, over the app in use, without opening Qirsh (ADR 0067). It asks
 * for no PIN, as it only adds and shows nothing that is saved.
 */
class QuickEntryActivity : Activity() {
    private lateinit var line: EditText
    private lateinit var done: View

    /** In the language and theme the user picked in Qirsh, not the phone's. */
    override fun attachBaseContext(base: Context) {
        super.attachBaseContext(base)
        // Where Flutter's shared_preferences and easy_localization keep them.
        val chosen = base.getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
        val config = Configuration()
        chosen.getString("flutter.locale", null)?.let { config.setLocale(Locale.forLanguageTag(it.replace('_', '-'))) }
        val night = when (chosen.getString("flutter.themeMode", null)) {
            "dark" -> Configuration.UI_MODE_NIGHT_YES
            "light" -> Configuration.UI_MODE_NIGHT_NO
            else -> base.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
        }
        config.uiMode = night or
            (base.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK.inv())
        applyOverrideConfiguration(config)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.quick_entry)
        // A dialog is otherwise only as wide as its text.
        window.setLayout(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT)
        // A tap beside the box must not lose what was typed.
        setFinishOnTouchOutside(false)
        line = findViewById(R.id.line)
        done = findViewById(R.id.done)
        for ((id, weight) in listOf(
            R.id.title to "Medium", R.id.line to "Regular", R.id.note to "Regular",
            R.id.cancel to "SemiBold", R.id.done to "SemiBold",
        )) {
            findViewById<TextView>(id).typeface = plex(weight)
        }
        line.doAfterTextChanged { done.isEnabled = !it.isNullOrBlank() }
        done.isEnabled = line.text.isNotBlank()
        line.setOnEditorActionListener { _, action, _ ->
            if (action == EditorInfo.IME_ACTION_DONE) add()
            true
        }
        done.setOnClickListener { add() }
        findViewById<View>(R.id.cancel).setOnClickListener { finish() }
        line.requestFocus()
        fill(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        fill(intent)
    }

    /** With the text selected in another app, after what is already typed. */
    private fun fill(intent: Intent) {
        val selected = intent.getCharSequenceExtra(Intent.EXTRA_PROCESS_TEXT)
            ?.trim()?.replace(Regex("\\s+"), " ").orEmpty()
        if (selected.isEmpty()) return
        line.append(if (line.text.isBlank()) selected else " $selected")
    }

    private fun add() {
        val text = line.text.toString().trim()
        // A keyboard's Enter comes twice: down and up.
        if (text.isEmpty() || isFinishing) return
        // Not kept: the box stays, with the line in it.
        if (!QuickLines(applicationContext).add(text)) {
            findViewById<TextView>(R.id.note).apply {
                setText(R.string.quick_entry_failed)
                setTextColor(getColor(R.color.quick_entry_error))
            }
            return
        }
        // Without a Reminder the line still waits for Qirsh to open.
        try {
            InboxReminder.remindIfNone(applicationContext)
        } catch (e: RuntimeException) {
        }
        finish()
    }

    /** The app's own font files, Latin first and then Arabic. */
    private fun plex(weight: String): Typeface = try {
        fun family(name: String) = FontFamily.Builder(
            Font.Builder(assets, "flutter_assets/assets/fonts/$name-$weight.ttf").build(),
        ).build()
        Typeface.CustomFallbackBuilder(family("IBMPlexSans"))
            .addCustomFallback(family("IBMPlexSansArabic"))
            .build()
    } catch (e: java.io.IOException) {
        Typeface.DEFAULT
    }
}
