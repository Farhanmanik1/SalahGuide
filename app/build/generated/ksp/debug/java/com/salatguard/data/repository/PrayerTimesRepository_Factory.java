package com.salatguard.data.repository;

import android.content.Context;
import com.salatguard.data.local.PrayerDao;
import com.salatguard.data.remote.IslamicApiService;
import dagger.internal.DaggerGenerated;
import dagger.internal.Factory;
import dagger.internal.QualifierMetadata;
import dagger.internal.ScopeMetadata;
import javax.annotation.processing.Generated;
import javax.inject.Provider;

@ScopeMetadata("javax.inject.Singleton")
@QualifierMetadata("dagger.hilt.android.qualifiers.ApplicationContext")
@DaggerGenerated
@Generated(
    value = "dagger.internal.codegen.ComponentProcessor",
    comments = "https://dagger.dev"
)
@SuppressWarnings({
    "unchecked",
    "rawtypes",
    "KotlinInternal",
    "KotlinInternalInJava",
    "cast"
})
public final class PrayerTimesRepository_Factory implements Factory<PrayerTimesRepository> {
  private final Provider<Context> contextProvider;

  private final Provider<IslamicApiService> apiServiceProvider;

  private final Provider<PrayerDao> prayerDaoProvider;

  private final Provider<LocationRepository> locationRepositoryProvider;

  private final Provider<UserPreferencesRepository> userPrefsRepositoryProvider;

  public PrayerTimesRepository_Factory(Provider<Context> contextProvider,
      Provider<IslamicApiService> apiServiceProvider, Provider<PrayerDao> prayerDaoProvider,
      Provider<LocationRepository> locationRepositoryProvider,
      Provider<UserPreferencesRepository> userPrefsRepositoryProvider) {
    this.contextProvider = contextProvider;
    this.apiServiceProvider = apiServiceProvider;
    this.prayerDaoProvider = prayerDaoProvider;
    this.locationRepositoryProvider = locationRepositoryProvider;
    this.userPrefsRepositoryProvider = userPrefsRepositoryProvider;
  }

  @Override
  public PrayerTimesRepository get() {
    return newInstance(contextProvider.get(), apiServiceProvider.get(), prayerDaoProvider.get(), locationRepositoryProvider.get(), userPrefsRepositoryProvider.get());
  }

  public static PrayerTimesRepository_Factory create(Provider<Context> contextProvider,
      Provider<IslamicApiService> apiServiceProvider, Provider<PrayerDao> prayerDaoProvider,
      Provider<LocationRepository> locationRepositoryProvider,
      Provider<UserPreferencesRepository> userPrefsRepositoryProvider) {
    return new PrayerTimesRepository_Factory(contextProvider, apiServiceProvider, prayerDaoProvider, locationRepositoryProvider, userPrefsRepositoryProvider);
  }

  public static PrayerTimesRepository newInstance(Context context, IslamicApiService apiService,
      PrayerDao prayerDao, LocationRepository locationRepository,
      UserPreferencesRepository userPrefsRepository) {
    return new PrayerTimesRepository(context, apiService, prayerDao, locationRepository, userPrefsRepository);
  }
}
