package com.salatguard.work;

import android.content.Context;
import androidx.work.WorkerParameters;
import com.salatguard.data.repository.PrayerTimesRepository;
import dagger.internal.DaggerGenerated;
import dagger.internal.QualifierMetadata;
import dagger.internal.ScopeMetadata;
import javax.annotation.processing.Generated;
import javax.inject.Provider;

@ScopeMetadata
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
public final class DailySchedulerWorker_Factory {
  private final Provider<PrayerTimesRepository> prayerTimesRepositoryProvider;

  private final Provider<WorkScheduler> workSchedulerProvider;

  public DailySchedulerWorker_Factory(Provider<PrayerTimesRepository> prayerTimesRepositoryProvider,
      Provider<WorkScheduler> workSchedulerProvider) {
    this.prayerTimesRepositoryProvider = prayerTimesRepositoryProvider;
    this.workSchedulerProvider = workSchedulerProvider;
  }

  public DailySchedulerWorker get(Context context, WorkerParameters workerParams) {
    return newInstance(context, workerParams, prayerTimesRepositoryProvider.get(), workSchedulerProvider.get());
  }

  public static DailySchedulerWorker_Factory create(
      Provider<PrayerTimesRepository> prayerTimesRepositoryProvider,
      Provider<WorkScheduler> workSchedulerProvider) {
    return new DailySchedulerWorker_Factory(prayerTimesRepositoryProvider, workSchedulerProvider);
  }

  public static DailySchedulerWorker newInstance(Context context, WorkerParameters workerParams,
      PrayerTimesRepository prayerTimesRepository, WorkScheduler workScheduler) {
    return new DailySchedulerWorker(context, workerParams, prayerTimesRepository, workScheduler);
  }
}
