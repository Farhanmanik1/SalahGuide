package com.salatguard.ui.settings;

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
public final class SettingsViewModel_Factory implements Factory<SettingsViewModel> {
  private final Provider<UserPreferencesRepository> userPrefsRepositoryProvider;

  public SettingsViewModel_Factory(
      Provider<UserPreferencesRepository> userPrefsRepositoryProvider) {
    this.userPrefsRepositoryProvider = userPrefsRepositoryProvider;
  }

  @Override
  public SettingsViewModel get() {
    return newInstance(userPrefsRepositoryProvider.get());
  }

  public static SettingsViewModel_Factory create(
      Provider<UserPreferencesRepository> userPrefsRepositoryProvider) {
    return new SettingsViewModel_Factory(userPrefsRepositoryProvider);
  }

  public static SettingsViewModel newInstance(UserPreferencesRepository userPrefsRepository) {
    return new SettingsViewModel(userPrefsRepository);
  }
}
