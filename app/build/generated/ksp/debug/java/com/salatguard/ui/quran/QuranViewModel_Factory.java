package com.salatguard.ui.quran;

import com.salatguard.data.repository.QuranPreferencesRepository;
import com.salatguard.data.repository.QuranRepository;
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
public final class QuranViewModel_Factory implements Factory<QuranViewModel> {
  private final Provider<QuranRepository> quranRepositoryProvider;

  private final Provider<QuranPreferencesRepository> quranPrefsRepositoryProvider;

  public QuranViewModel_Factory(Provider<QuranRepository> quranRepositoryProvider,
      Provider<QuranPreferencesRepository> quranPrefsRepositoryProvider) {
    this.quranRepositoryProvider = quranRepositoryProvider;
    this.quranPrefsRepositoryProvider = quranPrefsRepositoryProvider;
  }

  @Override
  public QuranViewModel get() {
    return newInstance(quranRepositoryProvider.get(), quranPrefsRepositoryProvider.get());
  }

  public static QuranViewModel_Factory create(Provider<QuranRepository> quranRepositoryProvider,
      Provider<QuranPreferencesRepository> quranPrefsRepositoryProvider) {
    return new QuranViewModel_Factory(quranRepositoryProvider, quranPrefsRepositoryProvider);
  }

  public static QuranViewModel newInstance(QuranRepository quranRepository,
      QuranPreferencesRepository quranPrefsRepository) {
    return new QuranViewModel(quranRepository, quranPrefsRepository);
  }
}
