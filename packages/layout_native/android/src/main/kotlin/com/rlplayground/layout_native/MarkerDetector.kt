package com.rlplayground.layout_native

import java.nio.ByteBuffer
import org.opencv.core.Core
import org.opencv.core.CvType
import org.opencv.core.Mat
import org.opencv.core.MatOfPoint2f
import org.opencv.core.Point
import org.opencv.imgproc.Imgproc
import org.opencv.objdetect.ArucoDetector
import org.opencv.objdetect.DetectorParameters
import org.opencv.objdetect.Objdetect

/**
 * Finds ArUco markers (4x4_50 dictionary) in a camera frame and maps every
 * non-corner marker onto board coordinates (0..1) with a perspective transform
 * built from the four corner markers.
 *
 * Not thread-safe: use from one thread only.
 */
class MarkerDetector {
    class Result(
        val frameWidth: Int,
        val frameHeight: Int,
        /** Per marker 11 numbers: id, cx, cy, x0, y0, x1, y1, x2, y2, x3, y3 (normalized 0..1, upright frame). */
        val markers: DoubleArray,
        val boardFound: Boolean,
        /** Per non-corner marker 3 numbers: id, u, v (board coordinates, 0..1 inside the board). */
        val board: DoubleArray,
    )

    private val detector: ArucoDetector
    private var bytes: ByteArray = ByteArray(0)

    init {
        val dictionary = Objdetect.getPredefinedDictionary(Objdetect.DICT_4X4_50)
        val params = DetectorParameters()
        params.set_cornerRefinementMethod(Objdetect.CORNER_REFINE_SUBPIX)
        detector = ArucoDetector(dictionary, params)
    }

    fun detect(
        yBuffer: ByteBuffer,
        width: Int,
        height: Int,
        rowStride: Int,
        rotationDegrees: Int,
    ): Result {
        // Copy the Y plane into a tightly packed array (rows may have padding).
        val size = width * height
        if (bytes.size != size) bytes = ByteArray(size)
        val buf = yBuffer.duplicate()
        if (rowStride == width) {
            buf.position(0)
            buf.get(bytes, 0, size)
        } else {
            for (row in 0 until height) {
                buf.position(row * rowStride)
                buf.get(bytes, row * width, width)
            }
        }

        val raw = Mat(height, width, CvType.CV_8UC1)
        raw.put(0, 0, bytes)

        // Rotate so the frame is upright, like the preview the user sees.
        val gray: Mat
        when (rotationDegrees) {
            90 -> {
                gray = Mat()
                Core.rotate(raw, gray, Core.ROTATE_90_CLOCKWISE)
                raw.release()
            }
            180 -> {
                gray = Mat()
                Core.rotate(raw, gray, Core.ROTATE_180)
                raw.release()
            }
            270 -> {
                gray = Mat()
                Core.rotate(raw, gray, Core.ROTATE_90_COUNTERCLOCKWISE)
                raw.release()
            }
            else -> gray = raw
        }
        val w = gray.cols()
        val h = gray.rows()

        val corners = ArrayList<Mat>()
        val ids = Mat()
        detector.detectMarkers(gray, corners, ids)
        gray.release()

        val count = if (ids.empty()) 0 else ids.rows()
        val markerIds = IntArray(count)
        val centersPx = Array(count) { Point(0.0, 0.0) }
        val markers = DoubleArray(count * 11)
        val pts = FloatArray(8)
        for (i in 0 until count) {
            val id = ids.get(i, 0)[0].toInt()
            corners[i].get(0, 0, pts)
            val cx = (pts[0] + pts[2] + pts[4] + pts[6]) / 4.0
            val cy = (pts[1] + pts[3] + pts[5] + pts[7]) / 4.0
            markerIds[i] = id
            centersPx[i] = Point(cx, cy)
            val o = i * 11
            markers[o] = id.toDouble()
            markers[o + 1] = cx / w
            markers[o + 2] = cy / h
            for (k in 0 until 4) {
                markers[o + 3 + k * 2] = pts[k * 2] / w.toDouble()
                markers[o + 4 + k * 2] = pts[k * 2 + 1] / h.toDouble()
            }
        }
        for (c in corners) c.release()
        ids.release()

        // Board corners: 10 top-left, 11 top-right, 12 bottom-right, 13 bottom-left.
        val cornerIds = intArrayOf(10, 11, 12, 13)
        val cornerPoints = arrayOfNulls<Point>(4)
        for (k in 0 until 4) {
            val idx = markerIds.indexOf(cornerIds[k])
            if (idx >= 0) cornerPoints[k] = centersPx[idx]
        }
        val tl = cornerPoints[0]
        val tr = cornerPoints[1]
        val br = cornerPoints[2]
        val bl = cornerPoints[3]
        if (tl == null || tr == null || br == null || bl == null) {
            return Result(w, h, markers, false, DoubleArray(0))
        }

        val others = ArrayList<Int>()
        for (i in 0 until count) {
            if (markerIds[i] !in cornerIds) others.add(i)
        }
        if (others.isEmpty()) {
            return Result(w, h, markers, true, DoubleArray(0))
        }

        val src = MatOfPoint2f(tl, tr, br, bl)
        val dst = MatOfPoint2f(Point(0.0, 0.0), Point(1.0, 0.0), Point(1.0, 1.0), Point(0.0, 1.0))
        val homography = Imgproc.getPerspectiveTransform(src, dst)
        val inPts = MatOfPoint2f(*Array(others.size) { centersPx[others[it]] })
        val outPts = MatOfPoint2f()
        Core.perspectiveTransform(inPts, outPts, homography)
        val mapped = outPts.toArray()

        val board = DoubleArray(others.size * 3)
        for (j in others.indices) {
            board[j * 3] = markerIds[others[j]].toDouble()
            board[j * 3 + 1] = mapped[j].x
            board[j * 3 + 2] = mapped[j].y
        }
        src.release()
        dst.release()
        homography.release()
        inPts.release()
        outPts.release()
        return Result(w, h, markers, true, board)
    }
}
