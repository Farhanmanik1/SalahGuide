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
public final class DailySchedulerWorker_AssistedFactory_Impl implements DailySchedulerWorker_AssistedFactory {
  private final DailySchedulerWorker_Factory delegateFactory;

  DailySchedulerWorker_AssistedFactory_Impl(DailySchedulerWorker_Factory delegateFactory) {
    this.delegateFactory = delegateFactory;
  }

  @Override
  public DailySchedulerWorker create(Context p0, WorkerParameters p1) {
    return delegateFactory.get(p0, p1);
  }

  public static Provider<DailySchedulerWorker_AssistedFactory> create(
      DailySchedulerWorker_Factory delegateFactory) {
    return InstanceFactory.create(new DailySchedulerWorker_AssistedFactory_Impl(delegateFactory));
  }

  public static dagger.internal.Provider<DailySchedulerWorker_AssistedFactory> createFactoryProvider(
      DailySchedulerWorker_Factory delegateFactory) {
    return InstanceFactory.create(new DailySchedulerWorker_AssistedFactory_Impl(delegateFactory));
  }
}
