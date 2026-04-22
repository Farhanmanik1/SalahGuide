package com.salatguard.di

import javax.inject.Qualifier

/** Qualifier for the Quran-specific Retrofit / OkHttpClient (api.alquran.cloud). */
@Qualifier
@Retention(AnnotationRetention.BINARY)
annotation class QuranRetrofit
