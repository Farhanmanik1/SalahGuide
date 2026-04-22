package com.salatguard.di;

import com.salatguard.data.local.AppDatabase;
import com.salatguard.data.local.PrayerDao;
import dagger.internal.DaggerGenerated;
import dagger.internal.Factory;
import dagger.internal.Preconditions;
import dagger.internal.QualifierMetadata;
import dagger.internal.ScopeMetadata;
import javax.annotation.processing.Generated;
import javax.inject.Provider;

@ScopeMetadata("javax.inject.Singleton")
@QualifierMetadata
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
public final class AppModule_ProvidePrayerDaoFactory implements Factory<PrayerDao> {
  private final Provider<AppDatabase> dbProvider;

  public AppModule_ProvidePrayerDaoFactory(Provider<AppDatabase> dbProvider) {
    this.dbProvider = dbProvider;
  }

  @Override
  public PrayerDao get() {
    return providePrayerDao(dbProvider.get());
  }

  public static AppModule_ProvidePrayerDaoFactory create(Provider<AppDatabase> dbProvider) {
    return new AppModule_ProvidePrayerDaoFactory(dbProvider);
  }

  public static PrayerDao providePrayerDao(AppDatabase db) {
    return Preconditions.checkNotNullFromProvides(AppModule.INSTANCE.providePrayerDao(db));
  }
}
