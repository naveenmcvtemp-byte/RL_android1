package com.rlplayground.layout_native

import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.opencv.android.OpenCVLoader
import org.opencv.core.Core

/**
 * Entry point of the plugin.
 *
 * - MethodChannel "layout_native/methods": status, pause, resume.
 * - EventChannel "layout_native/frames": one map per analysed camera frame (numbers only).
 * - Platform view "layout_native/camera_preview": the CameraX PreviewView.
 */
class LayoutNativePlugin : FlutterPlugin, MethodChannel.MethodCallHandler, EventChannel.StreamHandler {
    private var methodChannel: MethodChannel? = null
    private var eventChannel: EventChannel? = null
    private var eventSink: EventChannel.EventSink? = null
    private var controller: ScannerController? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private var openCvLoaded = false

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val appContext: Context = binding.applicationContext
        openCvLoaded = try {
            OpenCVLoader.initLocal()
        } catch (t: Throwable) {
            false
        }

        val ctrl = ScannerController(appContext, openCvLoaded) { event ->
            // Results come from the analysis thread; Flutter channels need the main thread.
            mainHandler.post { eventSink?.success(event) }
        }
        controller = ctrl

        binding.platformViewRegistry.registerViewFactory(
            "layout_native/camera_preview",
            CameraPreviewFactory(ctrl),
        )

        val methods = MethodChannel(binding.binaryMessenger, "layout_native/methods")
        methods.setMethodCallHandler(this)
        methodChannel = methods

        val events = EventChannel(binding.binaryMessenger, "layout_native/frames")
        events.setStreamHandler(this)
        eventChannel = events
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methodChannel?.setMethodCallHandler(null)
        eventChannel?.setStreamHandler(null)
        methodChannel = null
        eventChannel = null
        eventSink = null
        controller?.shutdown()
        controller = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "status" -> {
                val version = if (openCvLoaded) Core.VERSION else ""
                result.success(
                    mapOf(
                        "openCvLoaded" to openCvLoaded,
                        "openCvVersion" to version,
                    ),
                )
            }
            "pause" -> {
                controller?.pause()
                result.success(null)
            }
            "resume" -> {
                controller?.resume()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }
}
