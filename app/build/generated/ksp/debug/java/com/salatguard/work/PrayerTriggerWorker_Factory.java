package com.salatguard.work;

import android.content.Context;
import androidx.work.WorkerParameters;
import dagger.internal.DaggerGenerated;
import dagger.internal.QualifierMetadata;
import dagger.internal.ScopeMetadata;
import javax.annotation.processing.Generated;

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
public final class PrayerTriggerWorker_Factory {
  public PrayerTriggerWorker_Factory() {
  }

  public PrayerTriggerWorker get(Context context, WorkerParameters workerParams) {
    return newInstance(context, workerParams);
  }

  public static PrayerTriggerWorker_Factory create() {
    return new PrayerTriggerWorker_Factory();
  }

  public static PrayerTriggerWorker newInstance(Context context, WorkerParameters workerParams) {
    return new PrayerTriggerWorker(context, workerParams);
  }
}
