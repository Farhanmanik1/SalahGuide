package com.example.salatguard_flutter

import android.app.*
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.util.Log
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.app.NotificationCompat
import java.util.*

/**
 * Two-state service:
 *   MONITORING  → checks every second if a restricted app is open during prayer time
 *   LOCKED      → overlay is on screen; ONLY removed when timer expires or oath taken
 *
 * Key fix: once LOCKED, we stop checking the foreground app entirely.
 * This prevents the overlay from removing itself because UsageStats
 * reports SalatGuard as the foreground app while our overlay is visible.
 */
class AppLockService : Service() {

    // ── State ──────────────────────────────────────────────────────────────
    private enum class State { MONITORING, LOCKED }
    private var state = State.MONITORING

    private var timer: Timer? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    // Window
    private var windowManager: WindowManager? = null
    private var overlayRoot: LinearLayout? = null
    private var countdownTv: TextView? = null

    // Prayer data
    private var prayerTimes = mutableMapOf<String, String>()   // "Fajr" -> "05:30"
    private var prayerWindowEndMs: Long = 0
    private var activePrayerName: String = "Prayer"
    private var snoozedUntilMs: Long = 0   // After oath unlock, don't re-lock until this time

    // ── Restricted apps ───────────────────────────────────────────────────
    private var restrictedApps = emptySet<String>()
    private var fullPhoneLock = false

    // System apps that are always allowed during full phone lock
    private val systemWhitelist = setOf(
        "com.example.salatguard_flutter",  // SalatGuard itself
        "android",                          // Android system
        "com.android.launcher",             // Default launcher
        "com.android.launcher3",            // Pixel launcher
        "com.google.android.launcher",      // Google launcher
        "com.android.dialer",               // Phone dialer
        "com.google.android.dialer",        // Google dialer
        "com.samsung.android.incallui",     // Samsung dialer
        "com.android.systemui",             // System UI
        "com.android.phone",                // Phone system process
        "com.google.android.gms",           // Google Play Services
        "com.google.android.apps.maps",     // Maps (emergency)
        "com.sec.android.app.launcher",     // Samsung launcher
        "com.google.android.apps.notifdots" // Notification dots
    )

    // ── Hadiths ──────────────────────────────────────────────────────────
    private data class Hadith(val arabic: String, val english: String, val ref: String)
    private val hadiths = listOf(
        Hadith("إِنَّمَا الأَعْمَالُ بِالنِّيَّاتِ", "Actions are but by intentions, and every person will have only what they intended.", "Bukhari"),
        Hadith("خَيْرُكُمْ مَنْ تَعَلَّمَ الْقُرْآنَ وَعَلَّمَهُ", "The best among you are those who learn the Quran and teach it.", "Bukhari"),
        Hadith("أَقْرَبُ مَا يَكُونُ الْعَبْدُ مِنْ رَبِّهِ وَهُوَ سَاجِدٌ", "The nearest a servant comes to his Lord is when he is prostrating.", "Muslim"),
        Hadith("الدُّعَاءُ هُوَ الْعِبَادَةُ", "Dua (supplication) is the essence of worship.", "Tirmidhi"),
        Hadith("إِنَّ اللَّهَ جَمِيلٌ يُحِبُّ الْجَمَال", "Indeed, Allah is Beautiful and He loves beauty.", "Muslim"),
        Hadith("مَنْ سَلَكَ طَرِيقًا يَلْتَمِسُ فِيهِ عِلْمًا سَهَّلَ اللَّهُ لَهُ طَرِيقًا إِلَى الْجَنَّةِ", "Whoever follows a path in pursuit of knowledge, Allah will make easy for him a path to Paradise.", "Muslim"),
        Hadith("الصَّلَاةُ نُورٌ", "Prayer is light.", "Muslim"),
        Hadith("بَيْنَ الرَّجُلِ وَبَيْنَ الشِّرْكِ وَالْكُفْرِ تَرْكُ الصَّلَاةِ", "Between a man and shirk and disbelief is the abandonment of prayer.", "Muslim"),
        Hadith("خَيْرُ النَّاسِ أَنْفَعُهُمْ لِلنَّاسِ", "The best of people are those who are most beneficial to people.", "Tabarani"),
        Hadith("الْكَلِمَةُ الطَّيِّبَةُ صَدَقَةٌ", "A good word is charity.", "Bukhari")
    )
    private var currentHadith = hadiths.random()

    companion object {
        const val CHANNEL_ID = "SalatGuardLock"
        const val ACTION_START = "ACTION_START"
        const val ACTION_STOP  = "ACTION_STOP"
        const val NOTIF_ID = 1001
        const val LOCK_DURATION_MS = 15 * 60 * 1000L   // 15 minutes
    }

    // ── Lifecycle ─────────────────────────────────────────────────────────
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // startForeground MUST be called on every onStartCommand
        startForeground(NOTIF_ID, buildNotification())
        loadFromPrefs()
        when (intent?.action) {
            ACTION_START -> { parseTimes(intent); startMonitoring() }
            ACTION_STOP  -> shutdownService()
            else         -> startMonitoring()   // restarted by system
        }
        return START_STICKY
    }

    override fun onDestroy() {
        super.onDestroy()
        timer?.cancel()
        mainHandler.post { destroyOverlay() }
    }

    // ── Timer / State Machine ─────────────────────────────────────────────
    private fun startMonitoring() {
        if (timer != null) return
        state = State.MONITORING
        timer = Timer("SalatGuardTimer", true)
        timer?.scheduleAtFixedRate(object : TimerTask() {
            override fun run() { tick() }
        }, 0L, 1000L)
        Log.d("SalatGuard", "Monitoring started")
    }

    private fun tick() {
        when (state) {
            State.MONITORING -> {
                // Skip if we're in a snooze period (user already took oath)
                if (System.currentTimeMillis() < snoozedUntilMs) return
                val prayer = getCurrentActivePrayer() ?: return
                val app    = getTopApp()             ?: return

                val shouldBlock = if (fullPhoneLock) {
                    // Full lock mode: block everything except system whitelist
                    app !in systemWhitelist
                } else {
                    // Selective mode: only block user's selected apps
                    app in restrictedApps
                }

                if (shouldBlock) {
                    Log.d("SalatGuard", "LOCK triggered: prayer=$prayer app=$app")
                    activePrayerName = prayer
                    currentHadith = hadiths.random() // Pick new one each time it locks
                    state = State.LOCKED
                    mainHandler.post { showLockOverlay() }
                }
            }
            State.LOCKED -> {
                val remaining = prayerWindowEndMs - System.currentTimeMillis()
                if (remaining <= 0) {
                    // Prayer window over — auto-unlock
                    Log.d("SalatGuard", "Timer expired, unlocking")
                    state = State.MONITORING
                    mainHandler.post { destroyOverlay() }
                } else {
                    // Update the countdown every tick
                    mainHandler.post { refreshCountdown(remaining) }
                }
            }
        }
    }

    /** Called by the "oath confirmed" button — unlocks immediately */
    private fun emergencyUnlock() {
        Log.d("SalatGuard", "Emergency unlock via oath — snoozing until prayer window ends")
        // Snooze for the rest of the prayer window so it doesn't re-lock
        snoozedUntilMs = prayerWindowEndMs
        state = State.MONITORING

        // Save snooze state to prefs
        val prefs = getSharedPreferences("AppLockPrefs", Context.MODE_PRIVATE)
        prefs.edit().putLong("snoozedUntilMs", snoozedUntilMs).apply()

        mainHandler.post { destroyOverlay() }
    }

    private fun shutdownService() {
        timer?.cancel(); timer = null
        mainHandler.post { destroyOverlay() }
        stopForeground(true); stopSelf()
    }

    // ── Prayer time helpers ───────────────────────────────────────────────
    private fun parseTimes(intent: Intent) {
        val prefs = getSharedPreferences("AppLockPrefs", Context.MODE_PRIVATE)
        val editor = prefs.edit()

        listOf("fajr" to "Fajr", "dhuhr" to "Dhuhr", "asr" to "Asr",
               "maghrib" to "Maghrib", "isha" to "Isha").forEach { (key, name) ->
            intent.getStringExtra(key)?.let { 
                prayerTimes[name] = it 
                editor.putString(name, it)
            }
        }
        
        // Read blocked apps from intent extras
        val blockedAppsList = intent.getStringArrayListExtra("blockedApps")
        if (blockedAppsList != null) {
            restrictedApps = blockedAppsList.toSet()
            editor.putStringSet("restrictedApps", restrictedApps)
        }
        
        // Read full phone lock flag
        if (intent.hasExtra("fullPhoneLock")) {
            fullPhoneLock = intent.getBooleanExtra("fullPhoneLock", false)
            editor.putBoolean("fullPhoneLock", fullPhoneLock)
        }
        
        editor.apply()
        Log.d("SalatGuard", "Times loaded: $prayerTimes, Blocked apps: $restrictedApps, Full lock: $fullPhoneLock")
    }

    private fun loadFromPrefs() {
        val prefs = getSharedPreferences("AppLockPrefs", Context.MODE_PRIVATE)
        listOf("Fajr", "Dhuhr", "Asr", "Maghrib", "Isha").forEach { name ->
            prefs.getString(name, null)?.let { prayerTimes[name] = it }
        }
        restrictedApps = prefs.getStringSet("restrictedApps", emptySet()) ?: emptySet()
        fullPhoneLock = prefs.getBoolean("fullPhoneLock", false)
        snoozedUntilMs = prefs.getLong("snoozedUntilMs", 0)
    }

    private fun getCurrentActivePrayer(): String? {
        if (prayerTimes.isEmpty()) return null
        val now = System.currentTimeMillis()
        for ((name, time) in prayerTimes) {
            val parts = time.split(":"); if (parts.size != 2) continue
            val h = parts[0].toIntOrNull() ?: continue
            val m = parts[1].toIntOrNull() ?: continue
            val startMs = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, h); set(Calendar.MINUTE, m)
                set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
            }.timeInMillis
            val endMs = startMs + LOCK_DURATION_MS
            if (now in startMs..endMs) {
                prayerWindowEndMs = endMs
                return name
            }
        }
        return null
    }

    // ── Foreground app detection ──────────────────────────────────────────
    private var lastKnownTopApp: String? = null

    private fun getTopApp(): String? {
        try {
            val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
            val now = System.currentTimeMillis()

            // If we don't know the top app (e.g. service just started), query the last 15 minutes to find what's open.
            // Otherwise, just query the last 2 seconds to efficiently catch instant changes.
            val queryStart = if (lastKnownTopApp == null) now - (15 * 60 * 1000) else now - 2_000

            var hasRecentEvents = false
            try {
                val events = usm.queryEvents(queryStart, now)
                val event = android.app.usage.UsageEvents.Event()
                while (events.hasNextEvent()) {
                    hasRecentEvents = true
                    events.getNextEvent(event)
                    if (event.eventType == android.app.usage.UsageEvents.Event.ACTIVITY_RESUMED) {
                        lastKnownTopApp = event.packageName
                    } else if (event.eventType == android.app.usage.UsageEvents.Event.ACTIVITY_PAUSED ||
                               event.eventType == android.app.usage.UsageEvents.Event.ACTIVITY_STOPPED) {
                        if (lastKnownTopApp == event.packageName) {
                            lastKnownTopApp = null
                        }
                    }
                }
            } catch (_: Exception) {}

            // Strategy 1: Highly reliable stateful tracking
            if (lastKnownTopApp != null) {
                Log.d("SalatGuard", "topApp (stateful)=${lastKnownTopApp}")
                return lastKnownTopApp
            }

            // Strategy 2: Fallback to daily aggregate if NO recent events occurred and cache is mysteriously empty
            if (!hasRecentEvents) {
                val topApp = usm.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, now - 60_000, now)
                    ?.filter { it.lastTimeUsed > 0 }
                    ?.maxByOrNull { it.lastTimeUsed }
                    ?.packageName
                Log.d("SalatGuard", "topApp (fallback)=${topApp}")
                return topApp
            }

            return null
        } catch (e: Exception) {
            Log.e("SalatGuard", "getTopApp failed", e)
            return null
        }
    }

    // ── Overlay creation ──────────────────────────────────────────────────
    private fun showLockOverlay() {
        if (overlayRoot != null) return     // already showing
        try {
            val winType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            else
                @Suppress("DEPRECATION") WindowManager.LayoutParams.TYPE_SYSTEM_ALERT

            // No FLAG_NOT_FOCUSABLE — we need touch/click events for buttons
            val params = WindowManager.LayoutParams(
                WindowManager.LayoutParams.MATCH_PARENT,
                WindowManager.LayoutParams.MATCH_PARENT,
                winType,
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                        WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON,
                PixelFormat.OPAQUE
            )

            val root = buildMainLockView()
            windowManager?.addView(root, params)
            overlayRoot = root
            Log.d("SalatGuard", "Overlay added to WindowManager ✓")
        } catch (e: Exception) {
            Log.e("SalatGuard", "Failed to add overlay", e)
            state = State.MONITORING   // reset on failure
        }
    }

    private fun destroyOverlay() {
        try {
            overlayRoot?.let { windowManager?.removeView(it) }
        } catch (_: Exception) {}
        overlayRoot = null
        countdownTv = null
    }

    // ── Views ─────────────────────────────────────────────────────────────
    private fun buildMainLockView(): LinearLayout {
        val outer = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(Color.parseColor("#FF0D2314"))
        }

        val center = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f
            )
        }
        center.addView(label("\uD83D\uDD4C", 68f, Color.WHITE))
        center.addView(label("Time for $activePrayerName\n$activePrayerName کا وقت ہو گیا ہے", 24f, Color.WHITE, bold = true)
            .pad(0, 24, 0, 0))
        center.addView(label("\u0627\u0644\u0635\u064E\u0651\u0644\u0627\u0629\u064F \u062E\u064E\u064A\u0652\u0631\u064C \u0645\u0650\u0646\u064E \u0627\u0644\u0646\u064E\u0651\u0648\u0652\u0645\u0650", 16f, gold())
            .pad(0, 10, 0, 0))
        center.addView(label("Put your phone down and pray.\nاپنا فون نیچے رکھیں اور نماز پڑھیں۔\nMay Allah accept your salah.",
            13f, Color.parseColor("#AAFFFFFF")).pad(48, 16, 48, 0))
        center.addView(label("Unlocks in (انلاک ہونے میں)", 12f, Color.parseColor("#77FFFFFF"))
            .pad(0, 36, 0, 4))
        val cd = label("15:00", 52f, gold(), mono = true)
        countdownTv = cd
        refreshCountdown((prayerWindowEndMs - System.currentTimeMillis()).coerceAtLeast(0))
        center.addView(cd)

        // Hadith Section
        val hBox = vBox(Color.parseColor("#1AFFFFFF"), Gravity.CENTER)
            .marginPad(40, 24, 40, 0, 20, 20, 20, 20)
        hBox.addView(label("📜 Hadith of the Moment", 12f, gold(), bold = true).pad(0,0,0,8))
        hBox.addView(label(currentHadith.arabic, 16f, Color.WHITE, bold = true))
        hBox.addView(label("\"${currentHadith.english}\"", 13f, Color.parseColor("#DDFFFFFF")).pad(0, 8, 0, 4))
        hBox.addView(label("— ${currentHadith.ref}", 11f, gold()))
        center.addView(hBox)

        outer.addView(center)

        addBottomButtons(outer)
        return outer
    }

    private fun swapToOathView(root: LinearLayout) {
        root.removeAllViews()
        root.setBackgroundColor(Color.parseColor("#FF180000"))
        root.gravity = Gravity.CENTER

        root.addView(label("⚠️ Emergency Override\nہنگامی صورتحال", 20f,
            Color.parseColor("#FFFF4444"), bold = true).pad(32, 60, 32, 0))

        root.addView(label(
            "Read the following oath before Allah (SWT).\nOnly proceed for a REAL emergency.\nاللہ (SWT) کے سامنے درج ذیل حلف پڑھیں۔ صرف حقیقی مجبوری کے لیے آگے بڑھیں۔",
            12f, Color.parseColor("#CCFFFFFF")).pad(32, 16, 32, 0))

        // Oath box
        val box = vBox(Color.parseColor("#FF2A0000"), Gravity.CENTER)
            .marginPad(32, 20, 32, 0, 28, 24, 28, 24)
        box.addView(label("وَاللَّهِ الْعَظِيمِ", 20f, gold(), bold = true))
        box.addView(label(
            "\"I swear by Allah the Most High that this is\n" +
            "a genuine emergency. I am not using this oath\n" +
            "to escape my prayer out of desire or laziness.\n" +
            "Allah witnesses my heart and I will be judged.\"\n\n" +
            "\"میں اللہ تعالیٰ کی قسم کھاتا ہوں کہ یہ ایک حقیقی مجبوری ہے۔ میں اس حلف کو اپنی خواہش یا سستی کی وجہ سے نماز سے بچنے کے لیے استعمال نہیں کر رہا ہوں۔ اللہ میرے دل کا گواہ ہے اور میرا احتساب ہوگا۔\"",
            12f, Color.parseColor("#DDFFFFFF")).pad(0, 12, 0, 0))
        root.addView(box)

        root.addView(label("A false oath (يمين غموس) is a major sin (كبيرة).\nجھوٹی قسم ایک کبیرہ گناہ ہے۔",
            11f, Color.parseColor("#88FFFFFF")).pad(32, 12, 32, 4))

        // Confirm — red
        val confirmBtn = chip("أُقسم بالله  —  I swear — میں قسم کھاتا ہوں",
            Color.parseColor("#FFCC0000"), Color.WHITE)
        confirmBtn.setOnClickListener { emergencyUnlock() }
        root.addView(confirmBtn.marginPad(32, 20, 32, 0, 36, 36, 36, 36))

        // Cancel — clearly grey with white text
        val cancelBtn = chip("✕  No, take me back (نہیں، واپس جائیں)",
            Color.parseColor("#FF3A3A3A"), Color.WHITE)
        cancelBtn.setOnClickListener {
            root.removeAllViews()
            root.setBackgroundColor(Color.parseColor("#FF0D2314"))
            root.gravity = Gravity.CENTER
            buildMainLockContent(root)
        }
        root.addView(cancelBtn.marginPad(32, 12, 32, 40, 36, 36, 36, 36))
    }

    /** Used when returning from the oath/prayer screen — rebuilds the full lock layout inside root */
    private fun buildMainLockContent(root: LinearLayout) {
        root.orientation = LinearLayout.VERTICAL
        root.gravity = Gravity.TOP
        root.setBackgroundColor(Color.parseColor("#FF0D2314"))

        // Centered content area (weighted)
        val center = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f
            )
        }
        center.addView(label("\uD83D\uDD4C", 68f, Color.WHITE))
        center.addView(label("Time for $activePrayerName\n$activePrayerName کا وقت ہو گیا ہے", 24f, Color.WHITE, bold = true).pad(0, 24, 0, 0))
        center.addView(label("\u0627\u0644\u0635\u064E\u0651\u0644\u0627\u0629\u064F \u062E\u064E\u064A\u0652\u0631\u064C \u0645\u0650\u0646\u064E \u0627\u0644\u0646\u064E\u0651\u0648\u0652\u0645\u0650", 16f, gold()).pad(0, 10, 0, 0))
        center.addView(label("Put your phone down and pray.\nاپنا فون نیچے رکھیں اور نماز پڑھیں۔\nMay Allah accept your salah.",
            13f, Color.parseColor("#AAFFFFFF")).pad(48, 16, 48, 0))
        center.addView(label("Unlocks in (انلاک ہونے میں)", 12f, Color.parseColor("#77FFFFFF")).pad(0, 36, 0, 4))
        val cd = label("15:00", 52f, gold(), mono = true)
        countdownTv = cd
        refreshCountdown((prayerWindowEndMs - System.currentTimeMillis()).coerceAtLeast(0))
        center.addView(cd)

        // Hadith Section
        val hBox = vBox(Color.parseColor("#1AFFFFFF"), Gravity.CENTER)
            .marginPad(40, 24, 40, 0, 20, 20, 20, 20)
        hBox.addView(label("📜 Hadith of the Moment", 12f, gold(), bold = true).pad(0,0,0,8))
        hBox.addView(label(currentHadith.arabic, 16f, Color.WHITE, bold = true))
        hBox.addView(label("\"${currentHadith.english}\"", 13f, Color.parseColor("#DDFFFFFF")).pad(0, 8, 0, 4))
        hBox.addView(label("— ${currentHadith.ref}", 11f, gold()))
        center.addView(hBox)

        root.addView(center)

        // Bottom buttons row
        addBottomButtons(root)
    }

    /** Adds the two bottom action buttons (prayer confirmed + emergency) to a container */
    private fun addBottomButtons(container: LinearLayout) {
        // Green: I prayed Namaz
        val prayerBtn = chip(
            "\uD83C\uDF19  I prayed Namaz (میں نے نماز پڑھ لی)",
            Color.parseColor("#FF1B6B3A"),   // dark green
            Color.WHITE
        ).also {
            it.textSize = 14f
            it.isClickable = true; it.isFocusable = true
            it.layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).also { lp -> lp.setMargins(40, 0, 40, 12) }
            it.setPadding(0, 34, 0, 34)
            it.setOnClickListener { _ ->
                val root = overlayRoot ?: return@setOnClickListener
                swapToPrayerOathView(root)
            }
        }
        container.addView(prayerBtn)

        // Gold: Emergency Access
        val emergencyBtn = chip(
            "\u26A0\uFE0F  Emergency Access (ہنگامی رسائی)",
            Color.parseColor("#FFD4AF37"),   // gold
            Color.parseColor("#FF1A1A1A")
        ).also {
            it.textSize = 14f
            it.isClickable = true; it.isFocusable = true
            it.layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).also { lp -> lp.setMargins(40, 0, 40, 60) }
            it.setPadding(0, 34, 0, 34)
            it.setOnClickListener { _ ->
                val root = overlayRoot ?: return@setOnClickListener
                swapToOathView(root)
            }
        }
        container.addView(emergencyBtn)
    }

    private fun refreshCountdown(remainingMs: Long) {
        val mins = (remainingMs / 60000).toInt()
        val secs = ((remainingMs % 60000) / 1000).toInt()
        countdownTv?.text = "%02d:%02d".format(mins, secs)
    }

    private fun swapToPrayerOathView(root: LinearLayout) {
        root.removeAllViews()
        root.gravity = Gravity.CENTER
        root.setBackgroundColor(Color.parseColor("#FF001A0A"))

        root.addView(label("\uD83D\uDE4F", 52f, Color.WHITE).pad(0, 60, 0, 0))
        root.addView(label("Confirm Your Prayer\nاپنی نماز کی تصدیق کریں", 20f, Color.WHITE, bold = true).pad(32, 16, 32, 0))
        root.addView(label(
            "Before unlocking, swear by Allah (SWT)\nthat you have completed your prayer:\nانلاک کرنے سے پہلے، اللہ (SWT) کی قسم کھائیں کہ آپ نے نماز مکمل کر لی ہے:",
            12f, Color.parseColor("#CCFFFFFF")).pad(32, 14, 32, 0))

        val box = vBox(Color.parseColor("#FF002A12"), Gravity.CENTER)
            .marginPad(32, 16, 32, 0, 28, 20, 28, 20)
        box.addView(label("\u0648\u064E\u0627\u0644\u0644\u064E\u0651\u0647\u0650 \u0627\u0644\u0652\u0639\u064E\u0638\u0650\u064A\u0645\u0650", 20f, gold(), bold = true))
        box.addView(label(
            "\"I swear by Allah the Most High that I have\n" +
            "completed my $activePrayerName prayer sincerely\n" +
            "and am now closing this app. Allah is my witness.\"\n\n" +
            "\"میں اللہ تعالیٰ کی قسم کھاتا ہوں کہ میں نے اپنی $activePrayerName کی نماز خلوص نیت سے مکمل کر لی ہے اور اب اس ایپ کو بند کر رہا ہوں۔ اللہ میرا گواہ ہے۔\"",
            12f, Color.parseColor("#DDFFFFFF")).pad(0, 12, 0, 0))
        root.addView(box)

        root.addView(label("May Allah accept your prayer. \u2665\nاللہ آپ کی نماز قبول فرمائے۔",
            12f, gold()).pad(32, 10, 32, 4))

        // Confirm prayer — green
        val confirmBtn = chip(
            "\uD83C\uDF19  \u0623\u064F\u0642\u0633\u0645 \u0628\u0627\u0644\u0644\u0647  \u2014  I prayed (میں نے پڑھ لی)",
            Color.parseColor("#FF1B6B3A"), Color.WHITE)
        confirmBtn.setOnClickListener { emergencyUnlock() }
        root.addView(confirmBtn.marginPad(32, 16, 32, 0, 36, 36, 36, 36))

        // Cancel — back to lock
        val cancelBtn = chip("\u2715  Cancel \u2014 Return (واپس جائیں)",
            Color.parseColor("#FF3A3A3A"), Color.WHITE)
        cancelBtn.setOnClickListener {
            root.removeAllViews()
            buildMainLockContent(root)
        }
        root.addView(cancelBtn.marginPad(32, 12, 32, 40, 36, 36, 36, 36))
    }

    // ── View helpers ──────────────────────────────────────────────────────
    private fun label(text: String, size: Float, color: Int,
                      bold: Boolean = false, mono: Boolean = false) =
        TextView(this).apply {
            this.text = text; textSize = size; setTextColor(color)
            gravity = Gravity.CENTER
            if (bold) typeface = Typeface.DEFAULT_BOLD
            if (mono) typeface = Typeface.MONOSPACE
        }

    private fun chip(text: String, bg: Int, fg: Int) =
        TextView(this).apply {
            this.text = text; textSize = 14f; setTextColor(fg)
            setBackgroundColor(bg); gravity = Gravity.CENTER
            typeface = Typeface.DEFAULT_BOLD
        }

    private fun vBox(bg: Int, g: Int = Gravity.CENTER) =
        LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL; gravity = g
            setBackgroundColor(bg)
        }

    private fun space(h: Int) = View(this).also { it.minimumHeight = h }

    private fun gold() = Color.parseColor("#FFD4AF37")

    // Extension helpers
    private fun TextView.pad(l: Int, t: Int, r: Int, b: Int): TextView {
        setPadding(l, t, r, b); return this
    }

    private fun LinearLayout.marginPad(
        ml: Int, mt: Int, mr: Int, mb: Int,
        pl: Int, pt: Int, pr: Int, pb: Int
    ): LinearLayout {
        val lp = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            LinearLayout.LayoutParams.WRAP_CONTENT
        )
        lp.setMargins(ml, mt, mr, mb)
        layoutParams = lp
        setPadding(pl, pt, pr, pb)
        return this
    }

    private fun TextView.marginPad(
        ml: Int, mt: Int, mr: Int, mb: Int,
        pl: Int, pt: Int, pr: Int, pb: Int
    ): TextView {
        val lp = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            LinearLayout.LayoutParams.WRAP_CONTENT
        )
        lp.setMargins(ml, mt, mr, mb)
        layoutParams = lp
        setPadding(pl, pt, pr, pb)
        return this
    }

    // ── Notification ──────────────────────────────────────────────────────
    private fun buildNotification(): Notification =
        NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("SalatGuard Active")
            .setContentText("Prayer lock is monitoring.")
            .setSmallIcon(android.R.drawable.ic_lock_idle_lock)
            .setOngoing(true).build()

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel(CHANNEL_ID, "App Lock", NotificationManager.IMPORTANCE_LOW)
            (getSystemService(NotificationManager::class.java)).createNotificationChannel(ch)
        }
    }
}
