package com.salatguard.ui.onboarding;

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
public final class OnboardingViewModel_Factory implements Factory<OnboardingViewModel> {
  private final Provider<UserPreferencesRepository> userPrefsRepositoryProvider;

  public OnboardingViewModel_Factory(
      Provider<UserPreferencesRepository> userPrefsRepositoryProvider) {
    this.userPrefsRepositoryProvider = userPrefsRepositoryProvider;
  }

  @Override
  public OnboardingViewModel get() {
    return newInstance(userPrefsRepositoryProvider.get());
  }

  public static OnboardingViewModel_Factory create(
      Provider<UserPreferencesRepository> userPrefsRepositoryProvider) {
    return new OnboardingViewModel_Factory(userPrefsRepositoryProvider);
  }

  public static OnboardingViewModel newInstance(UserPreferencesRepository userPrefsRepository) {
    return new OnboardingViewModel(userPrefsRepository);
  }
}
