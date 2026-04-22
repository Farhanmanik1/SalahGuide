package com.salatguard.ui.home;

import android.content.Context;
import com.salatguard.data.repository.PrayerTimesRepository;
import com.salatguard.data.repository.UserPreferencesRepository;
import com.salatguard.work.PrayerAlarmScheduler;
import dagger.internal.DaggerGenerated;
import dagger.internal.Factory;
import dagger.internal.QualifierMetadata;
import dagger.internal.ScopeMetadata;
import javax.annotation.processing.Generated;
import javax.inject.Provider;

@ScopeMetadata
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
public final class HomeViewModel_Factory implements Factory<HomeViewModel> {
  private final Provider<Context> appContextProvider;

  private final Provider<PrayerTimesRepository> prayerTimesRepositoryProvider;

  private final Provider<UserPreferencesRepository> userPreferencesRepositoryProvider;

  private final Provider<PrayerAlarmScheduler> prayerAlarmSchedulerProvider;

  public HomeViewModel_Factory(Provider<Context> appContextProvider,
      Provider<PrayerTimesRepository> prayerTimesRepositoryProvider,
      Provider<UserPreferencesRepository> userPreferencesRepositoryProvider,
      Provider<PrayerAlarmScheduler> prayerAlarmSchedulerProvider) {
    this.appContextProvider = appContextProvider;
    this.prayerTimesRepositoryProvider = prayerTimesRepositoryProvider;
    this.userPreferencesRepositoryProvider = userPreferencesRepositoryProvider;
    this.prayerAlarmSchedulerProvider = prayerAlarmSchedulerProvider;
  }

  @Override
  public HomeViewModel get() {
    return newInstance(appContextProvider.get(), prayerTimesRepositoryProvider.get(), userPreferencesRepositoryProvider.get(), prayerAlarmSchedulerProvider.get());
  }

  public static HomeViewModel_Factory create(Provider<Context> appContextProvider,
      Provider<PrayerTimesRepository> prayerTimesRepositoryProvider,
      Provider<UserPreferencesRepository> userPreferencesRepositoryProvider,
      Provider<PrayerAlarmScheduler> prayerAlarmSchedulerProvider) {
    return new HomeViewModel_Factory(appContextProvider, prayerTimesRepositoryProvider, userPreferencesRepositoryProvider, prayerAlarmSchedulerProvider);
  }

  public static HomeViewModel newInstance(Context appContext,
      PrayerTimesRepository prayerTimesRepository,
      UserPreferencesRepository userPreferencesRepository,
      PrayerAlarmScheduler prayerAlarmScheduler) {
    return new HomeViewModel(appContext, prayerTimesRepository, userPreferencesRepository, prayerAlarmScheduler);
  }
}
