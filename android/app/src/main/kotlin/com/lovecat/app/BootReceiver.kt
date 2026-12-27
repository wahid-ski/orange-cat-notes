package com.lovecat.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import es.antonborri.home_widget.HomeWidgetPlugin

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == Intent.ACTION_MY_PACKAGE_REPLACED
        ) {
            val coupleCode = HomeWidgetPlugin.getData(context)
                .getString("couple_code", null)
                ?.trim()
                .orEmpty()
            if (coupleCode.length >= 3) {
                CoupleSyncService.start(context)
            }
        }
    }
}
