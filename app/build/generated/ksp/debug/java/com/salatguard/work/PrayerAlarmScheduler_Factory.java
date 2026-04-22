package com.salatguard.work;

import android.content.Context;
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
public final class PrayerAlarmScheduler_Factory implements Factory<PrayerAlarmScheduler> {
  private final Provider<Context> contextProvider;

  public PrayerAlarmScheduler_Factory(Provider<Context> contextProvider) {
    this.contextProvider = contextProvider;
  }

  @Override
  public PrayerAlarmScheduler get() {
    return newInstance(contextProvider.get());
  }

  public static PrayerAlarmScheduler_Factory create(Provider<Context> contextProvider) {
    return new PrayerAlarmScheduler_Factory(contextProvider);
  }

  public static PrayerAlarmScheduler newInstance(Context context) {
    return new PrayerAlarmScheduler(context);
  }
}
