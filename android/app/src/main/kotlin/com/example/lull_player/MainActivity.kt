package com.example.lull_player

import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // کانال بومی یونا: اسکن فایل، وضعیت اعلان، صفحات MIUI
        YonaNativePlugin.register(this, flutterEngine.dartExecutor.binaryMessenger)
    }
}
