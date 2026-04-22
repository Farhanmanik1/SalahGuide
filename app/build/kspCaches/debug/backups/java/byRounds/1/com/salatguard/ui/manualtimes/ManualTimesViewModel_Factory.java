package com.salatguard.ui.manualtimes;

import com.salatguard.data.repository.UserPreferencesRepository;
import dagger.internal.DaggerGenerated;
import dagger.internal.Factory;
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
public final class ManualTimesViewModel_Factory implements Factory<ManualTimesViewModel> {
  private final Provider<UserPreferencesRepository> userPrefsRepositoryProvider;

  public ManualTimesViewModel_Factory(
      Provider<UserPreferencesRepository> userPrefsRepositoryProvider) {
    this.userPrefsRepositoryProvider = userPrefsRepositoryProvider;
  }

  @Override
  public ManualTimesViewModel get() {
    return newInstance(userPrefsRepositoryProvider.get());
  }

  public static ManualTimesViewModel_Factory create(
      Provider<UserPreferencesRepository> userPrefsRepositoryProvider) {
    return new ManualTimesViewModel_Factory(userPrefsRepositoryProvider);
  }

  public static ManualTimesViewModel newInstance(UserPreferencesRepository userPrefsRepository) {
    return new ManualTimesViewModel(userPrefsRepository);
  }
}
