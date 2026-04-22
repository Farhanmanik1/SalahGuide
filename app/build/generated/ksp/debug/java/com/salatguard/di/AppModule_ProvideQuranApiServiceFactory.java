package com.salatguard.di;

import com.salatguard.data.remote.QuranApiService;
import dagger.internal.DaggerGenerated;
import dagger.internal.Factory;
import dagger.internal.Preconditions;
import dagger.internal.QualifierMetadata;
import dagger.internal.ScopeMetadata;
import javax.annotation.processing.Generated;
import javax.inject.Provider;
import retrofit2.Retrofit;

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
public final class AppModule_ProvideQuranApiServiceFactory implements Factory<QuranApiService> {
  private final Provider<Retrofit> quranRetrofitProvider;

  public AppModule_ProvideQuranApiServiceFactory(Provider<Retrofit> quranRetrofitProvider) {
    this.quranRetrofitProvider = quranRetrofitProvider;
  }

  @Override
  public QuranApiService get() {
    return provideQuranApiService(quranRetrofitProvider.get());
  }

  public static AppModule_ProvideQuranApiServiceFactory create(
      Provider<Retrofit> quranRetrofitProvider) {
    return new AppModule_ProvideQuranApiServiceFactory(quranRetrofitProvider);
  }

  public static QuranApiService provideQuranApiService(Retrofit quranRetrofit) {
    return Preconditions.checkNotNullFromProvides(AppModule.INSTANCE.provideQuranApiService(quranRetrofit));
  }
}
