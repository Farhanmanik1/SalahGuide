package com.salatguard.work;

import android.content.Context;
import androidx.work.WorkerParameters;
import dagger.internal.DaggerGenerated;
import dagger.internal.InstanceFactory;
import javax.annotation.processing.Generated;
import javax.inject.Provider;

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
public final class PrayerTriggerWorker_AssistedFactory_Impl implements PrayerTriggerWorker_AssistedFactory {
  private final PrayerTriggerWorker_Factory delegateFactory;

  PrayerTriggerWorker_AssistedFactory_Impl(PrayerTriggerWorker_Factory delegateFactory) {
    this.delegateFactory = delegateFactory;
  }

  @Override
  public PrayerTriggerWorker create(Context p0, WorkerParameters p1) {
    return delegateFactory.get(p0, p1);
  }

  public static Provider<PrayerTriggerWorker_AssistedFactory> create(
      PrayerTriggerWorker_Factory delegateFactory) {
    return InstanceFactory.create(new PrayerTriggerWorker_AssistedFactory_Impl(delegateFactory));
  }

  public static dagger.internal.Provider<PrayerTriggerWorker_AssistedFactory> createFactoryProvider(
      PrayerTriggerWorker_Factory delegateFactory) {
    return InstanceFactory.create(new PrayerTriggerWorker_AssistedFactory_Impl(delegateFactory));
  }
}
