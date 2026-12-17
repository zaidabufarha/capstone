package com.mashawir.capstone

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // High importance makes pushes pop up over other apps. Creating an
        // existing channel again does nothing.
        getSystemService(NotificationManager::class.java).createNotificationChannel(
            NotificationChannel("alerts", "Tasks and messages", NotificationManager.IMPORTANCE_HIGH),
        )
    }
}
