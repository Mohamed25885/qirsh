package com.qirsh.app

import android.annotation.SuppressLint
import android.app.PendingIntent
import android.content.Intent
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService

/** "Add to Qirsh" in Quick Settings opens the quick entry box, also on a locked phone (ADR 0067). */
class QuickEntryTile : TileService() {
    override fun onStartListening() {
        // A button, not a switch: never shown as on, nor as unavailable.
        qsTile?.apply { state = Tile.STATE_INACTIVE }?.updateTile()
    }

    @SuppressLint("StartActivityAndCollapseDeprecated")
    override fun onClick() {
        val box = Intent(this, QuickEntryActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startActivityAndCollapse(PendingIntent.getActivity(this, 0, box, PendingIntent.FLAG_IMMUTABLE))
        } else {
            @Suppress("DEPRECATION")
            startActivityAndCollapse(box)
        }
    }
}
