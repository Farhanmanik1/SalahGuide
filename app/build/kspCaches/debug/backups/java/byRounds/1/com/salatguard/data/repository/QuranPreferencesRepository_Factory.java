package com.salatguard.data.repository;

import androidx.datastore.core.DataStore;
import androidx.datastore.preferences.core.Preferences;
import dagger.internal.DaggerGenerated;
import dagger.internal.Factory;
import dagger.internal.QualifierMetadata;
import dagger.internal.ScopeMetadata;
import javax.annotation.processing.Generated;
import javax.inject.Provider;

@ScopeMetadata("javax.inject.Singleton")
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
public final class QuranPreferencesRepository_Factory implements Factory<QuranPreferencesRepository> {
  private final Provider<DataStore<Preferences>> dataStoreProvider;

  public QuranPreferencesRepository_Factory(Provider<DataStore<Preferences>> dataStoreProvider) {
    this.dataStoreProvider = dataStoreProvider;
  }

  @Override
  public QuranPreferencesRepository get() {
    return newInstance(dataStoreProvider.get());
  }

  public static QuranPreferencesRepository_Factory create(
      Provider<DataStore<Preferences>> dataStoreProvider) {
    return new QuranPreferencesRepository_Factory(dataStoreProvider);
  }

  public static QuranPreferencesRepository newInstance(DataStore<Preferences> dataStore) {
    return new QuranPreferencesRepository(dataStore);
  }
}
