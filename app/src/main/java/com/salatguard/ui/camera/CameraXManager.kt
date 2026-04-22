package com.salatguard.ui.camera

import android.content.Context
import android.util.Log
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
import androidx.camera.core.Preview
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.core.content.ContextCompat
import androidx.lifecycle.LifecycleOwner
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import kotlin.coroutines.resume
import kotlin.coroutines.suspendCoroutine

/**
 * Manages CameraX initialization and use cases.
 *
 * One instance per overlay show/hide cycle. [shutdown] MUST be called when
 * the overlay is dismissed — it unbinds all use cases from [ProcessCameraProvider]
 * and shuts down the analysis executor so the next instance starts clean.
 */
class CameraXManager(private val context: Context) {

    companion object {
        const val TAG = "CameraXManager"
    }

    private val cameraExecutor = Executors.newSingleThreadExecutor()
    // Keep a reference so we can unbind in shutdown()
    private var cameraProvider: ProcessCameraProvider? = null

    /**
     * Binds CameraX Preview + ImageAnalysis to the given [lifecycleOwner].
     * Must be called from the Main thread (inside a coroutine launched on Main).
     */
    suspend fun bindCamera(
        lifecycleOwner: LifecycleOwner,
        previewView: PreviewView,
        onFrameAnalyzed: (ImageProxy) -> Unit
    ) {
        try {
            val provider = getCameraProvider()
            cameraProvider = provider

            val preview = Preview.Builder().build().also {
                it.setSurfaceProvider(previewView.surfaceProvider)
            }

            val imageAnalysis = ImageAnalysis.Builder()
                .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
                .build()
                .apply {
                    setAnalyzer(cameraExecutor) { imageProxy ->
                        onFrameAnalyzed(imageProxy)
                    }
                }

            provider.unbindAll()  // clear any previous bindings
            provider.bindToLifecycle(
                lifecycleOwner,
                CameraSelector.DEFAULT_BACK_CAMERA,
                preview,
                imageAnalysis
            )
            Log.d(TAG, "Camera bound successfully")
        } catch (exc: Exception) {
            Log.e(TAG, "bindCamera failed: ${exc.message}", exc)
        }
    }

    /**
     * Releases the camera. Call this from [DisposableEffect]'s onDispose block.
     * Unbinds all use cases so the next [CameraXManager] instance starts with
     * a clean [ProcessCameraProvider] state.
     */
    fun shutdown() {
        try {
            cameraProvider?.unbindAll()
            Log.d(TAG, "Camera unbound")
        } catch (e: Exception) {
            Log.e(TAG, "unbindAll failed: ${e.message}")
        } finally {
            cameraProvider = null
            cameraExecutor.shutdown()
            cameraExecutor.awaitTermination(500, TimeUnit.MILLISECONDS)
            Log.d(TAG, "Camera executor shut down")
        }
    }

    private suspend fun getCameraProvider(): ProcessCameraProvider =
        suspendCoroutine { continuation ->
            ProcessCameraProvider.getInstance(context).addListener(
                { continuation.resume(ProcessCameraProvider.getInstance(context).get()) },
                ContextCompat.getMainExecutor(context)
            )
        }
}
