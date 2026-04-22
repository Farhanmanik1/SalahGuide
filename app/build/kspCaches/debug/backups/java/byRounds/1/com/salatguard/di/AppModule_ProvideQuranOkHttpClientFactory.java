package com.salatguard.di;

import dagger.internal.DaggerGenerated;
import dagger.internal.Factory;
import dagger.internal.Preconditions;
import dagger.internal.QualifierMetadata;
import dagger.internal.ScopeMetadata;
import javax.annotation.processing.Generated;
import okhttp3.OkHttpClient;

@ScopeMetadata("javax.inject.Singleton")
@QualifierMetadata("com.salatguard.di.QuranRetrofit")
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
public final class AppModule_ProvideQuranOkHttpClientFactory implements Factory<OkHttpClient> {
  @Override
  public OkHttpClient get() {
    return provideQuranOkHttpClient();
  }

  public static AppModule_ProvideQuranOkHttpClientFactory create() {
    return InstanceHolder.INSTANCE;
  }

  public static OkHttpClient provideQuranOkHttpClient() {
    return Preconditions.checkNotNullFromProvides(AppModule.INSTANCE.provideQuranOkHttpClient());
  }

  private static final class InstanceHolder {
    private static final AppModule_ProvideQuranOkHttpClientFactory INSTANCE = new AppModule_ProvideQuranOkHttpClientFactory();
  }
}
