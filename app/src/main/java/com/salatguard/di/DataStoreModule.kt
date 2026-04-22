package com.salatguard.di

import android.content.Context
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.preferencesDataStore
import dagger.Module
import dagger.Provides
import dagger.hilt.InstallIn
import dagger.hilt.android.qualifiers.ApplicationContext
import dagger.hilt.components.SingletonComponent
import javax.inject.Singleton

// Top-level extension — DataStore is created once per process
private val Context.dataStore: DataStore<Preferences> by preferencesDataStore(
    name = "salatguard_prefs"
)

/**
 * Hilt module providing the [DataStore<Preferences>] singleton.
 *
 * Separated from [AppModule] to keep concerns isolated and to allow
 * test replacements via [TestInstallIn].
 */
@Module
@InstallIn(SingletonComponent::class)
object DataStoreModule {

    @Provides
    @Singleton
    fun provideDataStore(@ApplicationContext context: Context): DataStore<Preferences> =
        context.dataStore
}
