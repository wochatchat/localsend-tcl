package org.localsend.localsend_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Starts LocalSend after the device booted so that the TV can receive files
 * without the user opening the app first.
 *
 * The boot entry uses MainActivity's transparent one-pixel mode. This gives the
 * Flutter/Rust server a host without putting the full receive UI above the TV's
 * current app. A normal launcher start expands the same activity to full screen.
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action != Intent.ACTION_BOOT_COMPLETED && action != QUICKBOOT_POWERON) {
            return
        }

        val launch = Intent(context, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_EXCLUDE_FROM_RECENTS)
            putExtra(MainActivity.EXTRA_KEEP_ALIVE_WINDOW, true)
        }
        try {
            context.startActivity(launch)
        } catch (e: Exception) {
            // Ignore; fall back to the service below, which retries the activity
            // start once the system has settled (TV ROMs may drop early attempts).
        }

        KeepAliveService.maybeStart(context, fromBoot = true)
    }

    companion object {
        // Some TV ROMs (e.g. with quick boot / hybrid sleep) broadcast this instead.
        const val QUICKBOOT_POWERON = "android.intent.action.QUICKBOOT_POWERON"
    }
}
