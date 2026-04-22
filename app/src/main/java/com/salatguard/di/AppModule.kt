package com.salatguard.di

import android.content.Context
import androidx.room.Room
import com.salatguard.data.local.AppDatabase
import com.salatguard.data.local.PrayerDao
import com.salatguard.data.remote.AladhanApiService
import com.squareup.moshi.Moshi
import com.squareup.moshi.kotlin.reflect.KotlinJsonAdapterFactory
import dagger.Module
import dagger.Provides
import dagger.hilt.InstallIn
import dagger.hilt.android.qualifiers.ApplicationContext
import dagger.hilt.components.SingletonComponent
import okhttp3.OkHttpClient
import okhttp3.logging.HttpLoggingInterceptor
import retrofit2.Retrofit
import retrofit2.converter.moshi.MoshiConverterFactory
import java.util.concurrent.TimeUnit
import javax.inject.Singleton

/**
 * NetworkModule — Hilt module providing all network & database singletons.
 * Installed in SingletonComponent so these live for the entire app lifetime.
 */
@Module
@InstallIn(SingletonComponent::class)
object AppModule {

    private const val ALADHAN_BASE_URL = "https://api.aladhan.com/"
    private const val DB_NAME = "salatguard_db"

    // -------------------------------------------------------------------------
    // Networking
    // -------------------------------------------------------------------------

    @Provides
    @Singleton
    fun provideOkHttpClient(): OkHttpClient {
        val logging = HttpLoggingInterceptor().apply {
            // Only log body in debug builds
            level = if (com.salatguard.BuildConfig.DEBUG)
                HttpLoggingInterceptor.Level.BODY
            else
                HttpLoggingInterceptor.Level.NONE
        }
        return OkHttpClient.Builder()
            .addInterceptor(logging)
            .connectTimeout(30, TimeUnit.SECONDS)
            .readTimeout(30, TimeUnit.SECONDS)
            .build()
    }

    @Provides
    @Singleton
    fun provideMoshi(): Moshi = Moshi.Builder()
        .addLast(KotlinJsonAdapterFactory())
        .build()

    @Provides
    @Singleton
    fun provideRetrofit(okHttpClient: OkHttpClient, moshi: Moshi): Retrofit =
        Retrofit.Builder()
            .baseUrl(ALADHAN_BASE_URL)
            .client(okHttpClient)
            .addConverterFactory(MoshiConverterFactory.create(moshi))
            .build()

    @Provides
    @Singleton
    fun provideAladhanApiService(retrofit: Retrofit): AladhanApiService =
        retrofit.create(AladhanApiService::class.java)

    // -------------------------------------------------------------------------
    // Database
    // -------------------------------------------------------------------------

    @Provides
    @Singleton
    fun provideAppDatabase(@ApplicationContext context: Context): AppDatabase =
        Room.databaseBuilder(context, AppDatabase::class.java, DB_NAME)
            .fallbackToDestructiveMigration()
            .build()

    @Provides
    @Singleton
    fun providePrayerDao(db: AppDatabase): PrayerDao = db.prayerDao()
}
