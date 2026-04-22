package com.salatguard

import android.app.Application
import androidx.hilt.work.HiltWorkerFactory
import androidx.work.Configuration
import dagger.hilt.android.HiltAndroidApp
import javax.inject.Inject

/**
 * SalatGuardApp — Application entry point.
 *
 * Annotated with @HiltAndroidApp to trigger Hilt's code generation.
 * Implements [Configuration.Provider] to initialize WorkManager with
 * Hilt's [HiltWorkerFactory], enabling dependency injection inside Workers.
 *
 * NOTE: The default WorkManager initializer is removed in AndroidManifest.xml
 * (via InitializationProvider meta-data removal) so this custom init takes over.
 */
@HiltAndroidApp
class SalatGuardApp : Application(), Configuration.Provider {

    @Inject
    lateinit var workerFactory: HiltWorkerFactory

    override val workManagerConfiguration: Configuration
        get() = Configuration.Builder()
            .setWorkerFactory(workerFactory)
            .setMinimumLoggingLevel(android.util.Log.INFO)
            .build()
}
