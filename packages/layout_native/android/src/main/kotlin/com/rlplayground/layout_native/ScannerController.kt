package com.rlplayground.layout_native

import android.content.Context
import android.os.SystemClock
import android.util.Size
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
import androidx.camera.core.Preview
import androidx.camera.core.resolutionselector.AspectRatioStrategy
import androidx.camera.core.resolutionselector.ResolutionSelector
import androidx.camera.core.resolutionselector.ResolutionStrategy
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.core.content.ContextCompat
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Runs CameraX (preview + analysis) while a preview view is attached.
 * Analysis runs on one background thread; results are passed to [emit].
 */
class ScannerController(
    val appContext: Context,
    private val openCvLoaded: Boolean,
    private val emit: (Map<String, Any>) -> Unit,
) {
    private val analysisExecutor: ExecutorService = Executors.newSingleThreadExecutor()

    // Created and used only on the analysis thread.
    private var detector: MarkerDetector? = null

    // Main-thread state.
    private var currentView: PreviewView? = null
    private var owner: ScannerLifecycleOwner? = null
    private var provider: ProcessCameraProvider? = null
    private var paused = false

    fun attach(view: PreviewView) {
        detachInternal()
        currentView = view
        val newOwner = ScannerLifecycleOwner()
        owner = newOwner

        if (!openCvLoaded) {
            emitError("OpenCV could not be loaded on this phone, so markers cannot be detected.")
        }

        val future = ProcessCameraProvider.getInstance(appContext)
        future.addListener(
            {
                if (currentView !== view) return@addListener
                try {
                    val p = future.get()
                    provider = p
                    bind(p, view, newOwner)
                    if (!paused) newOwner.resume()
                } catch (e: Exception) {
                    emitError("Camera could not start: ${e.message}")
                }
            },
            ContextCompat.getMainExecutor(appContext),
        )
    }

    fun detach(view: PreviewView) {
        if (currentView === view) detachInternal()
    }

    fun pause() {
        paused = true
        owner?.pause()
    }

    fun resume() {
        paused = false
        if (currentView != null) owner?.resume()
    }

    fun shutdown() {
        detachInternal()
        analysisExecutor.shutdown()
    }

    private fun detachInternal() {
        currentView = null
        provider?.unbindAll()
        owner?.destroy()
        owner = null
    }

    private fun bind(p: ProcessCameraProvider, view: PreviewView, lifecycleOwner: ScannerLifecycleOwner) {
        // Preview and analysis both 4:3, so they show the same field of view.
        val previewSelector = ResolutionSelector.Builder()
            .setAspectRatioStrategy(AspectRatioStrategy.RATIO_4_3_FALLBACK_AUTO_STRATEGY)
            .build()
        val preview = Preview.Builder()
            .setResolutionSelector(previewSelector)
            .build()
        preview.setSurfaceProvider(view.surfaceProvider)

        val analysisSelector = ResolutionSelector.Builder()
            .setAspectRatioStrategy(AspectRatioStrategy.RATIO_4_3_FALLBACK_AUTO_STRATEGY)
            .setResolutionStrategy(
                ResolutionStrategy(
                    Size(1280, 960),
                    ResolutionStrategy.FALLBACK_RULE_CLOSEST_LOWER_THEN_HIGHER,
                ),
            )
            .build()
        val analysis = ImageAnalysis.Builder()
            .setResolutionSelector(analysisSelector)
            .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
            .setOutputImageFormat(ImageAnalysis.OUTPUT_IMAGE_FORMAT_YUV_420_888)
            .build()
        analysis.setAnalyzer(analysisExecutor) { image -> analyze(image) }

        p.unbindAll()
        p.bindToLifecycle(lifecycleOwner, CameraSelector.DEFAULT_BACK_CAMERA, preview, analysis)
    }

    /** Runs on the analysis thread. Always closes the image. */
    private fun analyze(image: ImageProxy) {
        try {
            if (!openCvLoaded) return
            val det = detector ?: MarkerDetector().also { detector = it }
            val start = SystemClock.elapsedRealtimeNanos()

            val plane = image.planes[0] // Y (brightness) plane is all ArUco needs
            val result = det.detect(
                yBuffer = plane.buffer,
                width = image.width,
                height = image.height,
                rowStride = plane.rowStride,
                rotationDegrees = image.imageInfo.rotationDegrees,
            )
            val processingMs = (SystemClock.elapsedRealtimeNanos() - start) / 1_000_000.0

            emit(
                mapOf(
                    "type" to "frame",
                    "timestampNs" to image.imageInfo.timestamp,
                    "processingMs" to processingMs,
                    "frameWidth" to result.frameWidth,
                    "frameHeight" to result.frameHeight,
                    "markers" to result.markers,
                    "boardFound" to result.boardFound,
                    "board" to result.board,
                ),
            )
        } catch (t: Throwable) {
            emitError("Frame analysis failed: ${t.message}")
        } finally {
            image.close()
        }
    }

    private fun emitError(message: String) {
        emit(mapOf("type" to "error", "message" to message))
    }
}
