package com.salatguard.ui

import android.content.Context
import android.graphics.PixelFormat
import android.os.Build
import android.view.Gravity
import android.view.WindowManager
import androidx.compose.material3.MaterialTheme
import androidx.compose.ui.platform.ComposeView
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleOwner
import androidx.lifecycle.LifecycleRegistry
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.ViewModelStore
import androidx.lifecycle.ViewModelStoreOwner
import androidx.lifecycle.setViewTreeLifecycleOwner
import androidx.lifecycle.setViewTreeViewModelStoreOwner
import androidx.savedstate.SavedStateRegistry
import androidx.savedstate.SavedStateRegistryController
import androidx.savedstate.SavedStateRegistryOwner
import androidx.savedstate.setViewTreeSavedStateRegistryOwner
import com.salatguard.data.repository.UserPreferencesRepository
import com.salatguard.domain.model.PrayerName
import com.salatguard.service.AppLockForegroundService
import dagger.hilt.EntryPoint
import dagger.hilt.EntryPoints
import dagger.hilt.InstallIn
import dagger.hilt.components.SingletonComponent

/**
 * Hilt EntryPoint used to pull [UserPreferencesRepository] from the
 * application-level Hilt component without requiring an Activity.
 *
 * NOTE: We ask for the Repository (not the ViewModel) because @HiltViewModel
 * classes can only be created via ViewModelProvider inside a proper
 * ViewModelStoreOwner, which this class implements itself.
 */
@EntryPoint
@InstallIn(SingletonComponent::class)
interface OverlayEntryPoint {
    fun getUserPreferencesRepository(): UserPreferencesRepository
}

/**
 * Manages the drawing and removal of the SYSTEM_ALERT_WINDOW overlay.
 *
 * Implements [LifecycleOwner], [SavedStateRegistryOwner] and [ViewModelStoreOwner]
 * so that Jetpack Compose and [LockViewModel] work correctly outside an Activity.
 *
 * Lifecycle:
 *   ON_CREATE  → init block
 *   ON_RESUME  → showOverlay()
 *   ON_STOP    → hideOverlay()
 *   ON_DESTROY → destroy() — clears ViewModelStore to avoid leaks
 */
class SystemAlertWindowManager(private val context: Context) :
    LifecycleOwner,
    SavedStateRegistryOwner,
    ViewModelStoreOwner {

    // ─── Lifecycle boilerplate for Compose outside an Activity ───────────────

    private val lifecycleRegistry = LifecycleRegistry(this)
    private val savedStateRegistryController = SavedStateRegistryController.create(this)
    private val _viewModelStore = ViewModelStore()

    override val lifecycle: Lifecycle get() = lifecycleRegistry
    override val savedStateRegistry: SavedStateRegistry
        get() = savedStateRegistryController.savedStateRegistry
    override val viewModelStore: ViewModelStore get() = _viewModelStore

    init {
        savedStateRegistryController.performAttach()
        savedStateRegistryController.performRestore(null)
        lifecycleRegistry.handleLifecycleEvent(Lifecycle.Event.ON_CREATE)
    }

    // ─── State ───────────────────────────────────────────────────────────────

    private val windowManager = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    private var overlayView: ComposeView? = null

    // Create ViewModel once per SystemAlertWindowManager instance (bound to _viewModelStore)
    private val lockViewModel: LockViewModel by lazy {
        ViewModelProvider(this, LockViewModelFactory())[LockViewModel::class.java]
    }

    // ─── Public API ──────────────────────────────────────────────────────────

    /**
     * Draws the full-screen lock overlay over the active distracting app.
     */
    fun showOverlay(prayer: PrayerName) {
        if (overlayView != null) return // Already showing

        overlayView = ComposeView(context).apply {
            // Wire all ViewTree owners BEFORE setContent
            setViewTreeLifecycleOwner(this@SystemAlertWindowManager)
            setViewTreeSavedStateRegistryOwner(this@SystemAlertWindowManager)
            setViewTreeViewModelStoreOwner(this@SystemAlertWindowManager)

            setContent {
                MaterialTheme {
                    LockScreenOverlay(
                        viewModel = lockViewModel,
                        prayerName = prayer,
                        onDismissRequest = {
                            hideOverlay()
                            context.stopService(
                                android.content.Intent(context, AppLockForegroundService::class.java)
                            )
                        }
                    )
                }
            }
        }

        // FLAG_NOT_FOCUSABLE is intentionally NOT set so the keyboard can open
        // for the emergency bypass passcode dialog.
        val layoutParams = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            else
                @Suppress("DEPRECATION") WindowManager.LayoutParams.TYPE_PHONE,
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                    WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            softInputMode = WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE
        }

        try {
            lifecycleRegistry.handleLifecycleEvent(Lifecycle.Event.ON_START)
            lifecycleRegistry.handleLifecycleEvent(Lifecycle.Event.ON_RESUME)
            windowManager.addView(overlayView, layoutParams)
        } catch (e: Exception) {
            android.util.Log.e("SAWManager", "Failed to add window: ${e.message}")
            overlayView = null
        }
    }

    /**
     * Removes the overlay and pauses the Compose lifecycle.
     * IMPORTANT: disposeComposition() is called BEFORE removeView so that
     * DisposableEffect.onDispose callbacks (e.g. camera shutdown) fire synchronously.
     */
    fun hideOverlay() {
        overlayView?.let { view ->
            try {
                lifecycleRegistry.handleLifecycleEvent(Lifecycle.Event.ON_PAUSE)
                lifecycleRegistry.handleLifecycleEvent(Lifecycle.Event.ON_STOP)
                view.disposeComposition()       // triggers DisposableEffect.onDispose → shuts down camera
                windowManager.removeView(view)
            } catch (e: Exception) {
                android.util.Log.e("SAWManager", "Failed to remove window: ${e.message}")
            } finally {
                overlayView = null
            }
        }
    }

    /**
     * Call this when the service is destroyed to clean up the ViewModelStore.
     * Prevents memory leaks by clearing all ViewModel instances.
     */
    fun destroy() {
        hideOverlay()
        lifecycleRegistry.handleLifecycleEvent(Lifecycle.Event.ON_DESTROY)
        _viewModelStore.clear()
    }
}
