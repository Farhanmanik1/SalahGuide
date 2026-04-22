package com.salatguard;

import androidx.hilt.work.HiltWorkerFactory;
import dagger.MembersInjector;
import dagger.internal.DaggerGenerated;
import dagger.internal.InjectedFieldSignature;
import dagger.internal.QualifierMetadata;
import javax.annotation.processing.Generated;
import javax.inject.Provider;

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
public final class SalatGuardApp_MembersInjector implements MembersInjector<SalatGuardApp> {
  private final Provider<HiltWorkerFactory> workerFactoryProvider;

  public SalatGuardApp_MembersInjector(Provider<HiltWorkerFactory> workerFactoryProvider) {
    this.workerFactoryProvider = workerFactoryProvider;
  }

  public static MembersInjector<SalatGuardApp> create(
      Provider<HiltWorkerFactory> workerFactoryProvider) {
    return new SalatGuardApp_MembersInjector(workerFactoryProvider);
  }

  @Override
  public void injectMembers(SalatGuardApp instance) {
    injectWorkerFactory(instance, workerFactoryProvider.get());
  }

  @InjectedFieldSignature("com.salatguard.SalatGuardApp.workerFactory")
  public static void injectWorkerFactory(SalatGuardApp instance, HiltWorkerFactory workerFactory) {
    instance.workerFactory = workerFactory;
  }
}
