package com.sdes.focus.sdes_companion

import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

class RegainNotificationListener : NotificationListenerService() {
    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        super.onNotificationPosted(sbn)
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification?) {
        super.onNotificationRemoved(sbn)
    }
}
