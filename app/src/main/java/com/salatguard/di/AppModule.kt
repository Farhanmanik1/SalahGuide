package com.salatguard.di

import android.content.Context
import androidx.room.Room
import com.salatguard.data.local.AppDatabase
import com.salatguard.data.local.PrayerDao
import com.salatguard.data.remote.IslamicApiService
import com.salatguard.data.remote.QuranApiService
import com.squareup.moshi.Moshi
import com.squareup.moshi.kotlin.reflect.KotlinJsonAdapterFactory
import dagger.Module
import dagger.Provides
import dagger.hilt.InstallIn
import dagger.hilt.android.qualifiers.ApplicationContext
import dagger.hilt.components.SingletonComponent
import okhttp3.Interceptor
import okhttp3.OkHttpClient
import okhttp3.logging.HttpLoggingInterceptor
import retrofit2.Retrofit
import retrofit2.converter.moshi.MoshiConverterFactory
import java.util.concurrent.TimeUnit
import javax.inject.Singleton

@Module
@InstallIn(SingletonComponent::class)
object AppModule {

    private const val ISLAMIC_API_BASE_URL = "https://islamicapi.com/"
    private const val ISLAMIC_API_KEY      = "DndnZPqMpetrGs2m4k1QYoRZQ01bJPDSGTQgB1wcK0aA9OrI"
    private const val QURAN_API_BASE_URL   = "https://api.alquran.cloud/"
    private const val DB_NAME             = "salatguard_db"

    // ── Networking ────────────────────────────────────────────────────────────

    /** Interceptor that appends api_key to every request automatically. */
    @Provides
    @Singleton
    fun provideApiKeyInterceptor(): Interceptor = Interceptor { chain ->
        val original = chain.request()
        val url = original.url.newBuilder()
            .addQueryParameter("api_key", ISLAMIC_API_KEY)
            .build()
        chain.proceed(original.newBuilder().url(url).build())
    }

    @Provides
    @Singleton
    fun provideOkHttpClient(apiKeyInterceptor: Interceptor): OkHttpClient {
        val logging = HttpLoggingInterceptor().apply {
            level = if (com.salatguard.BuildConfig.DEBUG)
                HttpLoggingInterceptor.Level.BODY
            else
                HttpLoggingInterceptor.Level.NONE
        }
        return OkHttpClient.Builder()
            .addInterceptor(apiKeyInterceptor)   // API key on every request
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
            .baseUrl(ISLAMIC_API_BASE_URL)
            .client(okHttpClient)
            .addConverterFactory(MoshiConverterFactory.create(moshi))
            .build()

    @Provides
    @Singleton
    fun provideIslamicApiService(retrofit: Retrofit): IslamicApiService =
        retrofit.create(IslamicApiService::class.java)

    // ── Quran API (alquran.cloud — no auth required) ──────────────────────────

    @Provides
    @Singleton
    @QuranRetrofit
    fun provideQuranOkHttpClient(): OkHttpClient =
        OkHttpClient.Builder()
            .addInterceptor(HttpLoggingInterceptor().apply {
                level = if (com.salatguard.BuildConfig.DEBUG)
                    HttpLoggingInterceptor.Level.BASIC
                else
                    HttpLoggingInterceptor.Level.NONE
            })
            .connectTimeout(30, java.util.concurrent.TimeUnit.SECONDS)
            .readTimeout(30, java.util.concurrent.TimeUnit.SECONDS)
            .build()

    @Provides
    @Singleton
    @QuranRetrofit
    fun provideQuranRetrofit(@QuranRetrofit quranClient: OkHttpClient, moshi: Moshi): Retrofit =
        Retrofit.Builder()
            .baseUrl(QURAN_API_BASE_URL)
            .client(quranClient)
            .addConverterFactory(MoshiConverterFactory.create(moshi))
            .build()

    @Provides
    @Singleton
    fun provideQuranApiService(@QuranRetrofit quranRetrofit: Retrofit): QuranApiService =
        quranRetrofit.create(QuranApiService::class.java)

    // ── Database ──────────────────────────────────────────────────────────────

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
