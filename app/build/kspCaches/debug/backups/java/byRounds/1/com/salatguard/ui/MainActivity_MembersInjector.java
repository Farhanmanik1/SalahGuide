package com.salatguard.ui;

import com.salatguard.data.repository.UserPreferencesRepository;
import com.salatguard.work.WorkScheduler;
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
public final class MainActivity_MembersInjector implements MembersInjector<MainActivity> {
  private final Provider<WorkScheduler> workSchedulerProvider;

  private final Provider<UserPreferencesRepository> userPreferencesRepositoryProvider;

  public MainActivity_MembersInjector(Provider<WorkScheduler> workSchedulerProvider,
      Provider<UserPreferencesRepository> userPreferencesRepositoryProvider) {
    this.workSchedulerProvider = workSchedulerProvider;
    this.userPreferencesRepositoryProvider = userPreferencesRepositoryProvider;
  }

  public static MembersInjector<MainActivity> create(Provider<WorkScheduler> workSchedulerProvider,
      Provider<UserPreferencesRepository> userPreferencesRepositoryProvider) {
    return new MainActivity_MembersInjector(workSchedulerProvider, userPreferencesRepositoryProvider);
  }

  @Override
  public void injectMembers(MainActivity instance) {
    injectWorkScheduler(instance, workSchedulerProvider.get());
    injectUserPreferencesRepository(instance, userPreferencesRepositoryProvider.get());
  }

  @InjectedFieldSignature("com.salatguard.ui.MainActivity.workScheduler")
  public static void injectWorkScheduler(MainActivity instance, WorkScheduler workScheduler) {
    instance.workScheduler = workScheduler;
  }

  @InjectedFieldSignature("com.salatguard.ui.MainActivity.userPreferencesRepository")
  public static void injectUserPreferencesRepository(MainActivity instance,
      UserPreferencesRepository userPreferencesRepository) {
    instance.userPreferencesRepository = userPreferencesRepository;
  }
}
