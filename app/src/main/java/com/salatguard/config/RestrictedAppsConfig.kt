package com.salatguard.config

/**
 * Static configuration for the app-locking engine.
 *
 * RESTRICTED_PACKAGES — Opening any of these will trigger the lock overlay.
 * WHITELISTED_PACKAGES — These are NEVER locked, no matter what.
 *                        Includes emergency services, phone, system UI.
 *
 * Play Store note: The restricted list targets social media / entertainment only.
 * Productivity and system apps are NOT restricted.
 */
object RestrictedAppsConfig {

    /**
     * Apps that will be covered by the lock overlay during prayer time.
     * User can add to this list via Settings (stored in DataStore) in a future update.
     */
    val RESTRICTED_PACKAGES: Set<String> = setOf(
        // Social Media
        "com.instagram.android",
        "com.zhiliaoapp.musically",       // TikTok (global)
        "com.ss.android.ugc.trill",        // TikTok (some regions)
        "com.twitter.android",             // X (Twitter)
        "com.facebook.katana",             // Facebook
        "com.facebook.lite",               // Facebook Lite
        "com.snapchat.android",            // Snapchat
        "com.reddit.frontpage",            // Reddit

        // Video / Streaming
        "com.google.android.youtube",      // YouTube
        "com.netflix.mediaclient",         // Netflix
        "com.amazon.avod.thirdpartyclient",// Prime Video
        "com.disney.disneyplus",           // Disney+

        // Short-form Video
        "com.google.android.apps.youtube.unplugged", // YouTube Kids
        "tv.twitch.android.app",           // Twitch

        // Gaming Platforms
        "com.vng.pubgmobile",              // PUBG Mobile
        "com.activision.callofduty.shooter", // Call of Duty Mobile
        "com.epicgames.fortnite",           // Fortnite
        "com.kiloo.subwaysurf",             // Subway Surfers

        // Dating
        "com.tinder",
        "com.badoo.mobile",

        // Security Bypass Prevention
        "com.android.settings"             // Prevent user from Force Stopping the app
    )

    /**
     * Apps that are ALWAYS allowed — overlay will never appear while these are in foreground.
     *
     * This covers Google Play compliance requirements for:
     *  - Emergency services access (phone, SOS)
     *  - Core device functions (launcher, settings)
     *  - Navigation (maps) for safety
     */
    val WHITELISTED_PACKAGES: Set<String> = setOf(
        // Phone / Dialer
        "com.android.dialer",
        "com.google.android.dialer",
        "com.samsung.android.dialer",
        "com.oneplus.dialer",

        // Emergency SOS (various OEMs)
        "com.android.phone",
        "com.sec.android.app.emergencymode",  // Samsung

        // SMS (for emergency comms)
        "com.android.mms",
        "com.google.android.apps.messaging",
        "com.samsung.android.messaging",

        // Navigation & Maps (safety)
        "com.google.android.apps.maps",
        "com.waze",

        // System / Launcher
        "com.android.launcher",
        "com.google.android.apps.nexuslauncher",
        "com.android.systemui",
        "com.sec.android.app.launcher",       // Samsung
        "com.miui.home",                       // Xiaomi

        // Settings (moved to restricted to prevent bypass)
        // "com.android.settings",

        // SalatGuard itself — never cover our own UI
        "com.salatguard",

        // Accessibility / Medical
        "com.android.accessibility.suite",
    )

    /**
     * Returns true if [packageName] is in the restricted list AND NOT in the whitelist.
     */
    fun isRestricted(packageName: String): Boolean =
        packageName in RESTRICTED_PACKAGES && packageName !in WHITELISTED_PACKAGES

    /**
     * Returns true if [packageName] should NEVER be locked.
     */
    fun isWhitelisted(packageName: String): Boolean =
        packageName in WHITELISTED_PACKAGES
}
