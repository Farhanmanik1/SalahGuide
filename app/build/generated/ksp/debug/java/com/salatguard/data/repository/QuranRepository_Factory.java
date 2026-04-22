package com.salatguard.data.repository;

import com.salatguard.data.remote.QuranApiService;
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
public final class QuranRepository_Factory implements Factory<QuranRepository> {
  private final Provider<QuranApiService> apiProvider;

  public QuranRepository_Factory(Provider<QuranApiService> apiProvider) {
    this.apiProvider = apiProvider;
  }

  @Override
  public QuranRepository get() {
    return newInstance(apiProvider.get());
  }

  public static QuranRepository_Factory create(Provider<QuranApiService> apiProvider) {
    return new QuranRepository_Factory(apiProvider);
  }

  public static QuranRepository newInstance(QuranApiService api) {
    return new QuranRepository(api);
  }
}
