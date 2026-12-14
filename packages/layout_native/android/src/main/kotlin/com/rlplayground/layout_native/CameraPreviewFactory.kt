package com.rlplayground.layout_native

import android.content.Context
import android.view.View
import androidx.camera.view.PreviewView
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

/** Creates the camera preview shown inside Flutter (an Android PreviewView). */
class CameraPreviewFactory(
    private val controller: ScannerController,
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(context: Context?, viewId: Int, args: Any?): PlatformView {
        val ctx: Context = context ?: controller.appContext
        return CameraPreviewPlatformView(ctx, controller)
    }
}

class CameraPreviewPlatformView(
    context: Context,
    private val controller: ScannerController,
) : PlatformView {
    private val previewView: PreviewView = PreviewView(context)

    init {
        // TextureView mode works inside Flutter's view hierarchy.
        previewView.implementationMode = PreviewView.ImplementationMode.COMPATIBLE
        // Show the whole 4:3 frame (no cropping) so the overlay lines up with analysis coordinates.
        previewView.scaleType = PreviewView.ScaleType.FIT_CENTER
        controller.attach(previewView)
    }

    override fun getView(): View = previewView

    override fun dispose() {
        controller.detach(previewView)
    }
}
