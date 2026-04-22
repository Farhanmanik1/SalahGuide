package com.salatguard.ml

import android.util.Log
import androidx.camera.core.ImageProxy
import kotlinx.coroutines.delay

/**
 * Result of the TFLite inference.
 *
 * @param confidence 0.0 to 1.0 (requires > 0.85 to unlock).
 * @param isSpoofed  True if the Presentation Attack Detection (PAD) determined this is a photo of a screen.
 */
data class ClassificationResult(
    val confidence: Float,
    val isSpoofed: Boolean
)

/**
 * TFLite classifier for verifying the prayer mat (sajadah).
 *
 * NOTE: As agreed in the implementation plan, this is currently a STUB.
 * The actual TFLite integration will replace the [analyze] method once the
 * `prayer_mat_detector.tflite` model is trained and placed in the assets folder.
 */
class PrayerMatClassifier {

    companion object {
        const val TAG = "PrayerMatClassifier"
        const val CONFIDENCE_THRESHOLD = 0.85f
    }

    /**
     * Accepts an [ImageProxy] buffer from CameraX, runs inference, and closes the proxy.
     *
     * STUB IMPLEMENTATION:
     * - Simulates a 300ms inference delay.
     * - Returns a random confidence to allow testing the UI state machine.
     * - Always returns `isSpoofed = false` for now.
     */
    suspend fun analyze(imageProxy: ImageProxy): ClassificationResult {
        // Simulate processing time
        delay(300)

        // Close the buffer immediately so CameraX can send the next frame
        imageProxy.close()

        // ---------------------------------------------------------
        // REAL IMPLEMENTATION STUB NOTES:
        // 1. Convert ImageProxy (YUV_420_888) to Bitmap or TensorImage.
        // 2. Resize to model input size (e.g. 224x224).
        // 3. Normalize pixels if required by model.
        // 4. Run interpreter.
        // 5. Run FFT / Moiré detection for PAD (Presentation Attack Detection).
        // ---------------------------------------------------------

        // Fake random confidence between 0.3 and 0.95 for UI testing
        val randomConfidence = (30..95).random() / 100f
        
        Log.d(TAG, "Analyzed frame. Confidence: $randomConfidence (Threshold is $CONFIDENCE_THRESHOLD)")

        return ClassificationResult(
            confidence = randomConfidence,
            isSpoofed = false 
        )
    }
}
