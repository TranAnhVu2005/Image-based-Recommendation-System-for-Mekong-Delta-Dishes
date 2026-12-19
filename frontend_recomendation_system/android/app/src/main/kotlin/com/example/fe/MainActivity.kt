package com.example.fe

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.android.RenderMode

class MainActivity : FlutterActivity() {
    // Dùng TextureView tránh mất surface (màn hình đen) khi quay về từ Camera hệ thống.
    override fun getRenderMode(): RenderMode = RenderMode.texture
}
