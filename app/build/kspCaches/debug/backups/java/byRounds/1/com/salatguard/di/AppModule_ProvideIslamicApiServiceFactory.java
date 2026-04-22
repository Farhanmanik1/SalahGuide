package com.salatguard.di;

import com.salatguard.data.remote.IslamicApiService;
import dagger.internal.DaggerGenerated;
import dagger.internal.Factory;
import dagger.internal.Preconditions;
import dagger.internal.QualifierMetadata;
import dagger.internal.ScopeMetadata;
import javax.annotation.processing.Generated;
import javax.inject.Provider;
import retrofit2.Retrofit;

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
public final class AppModule_ProvideIslamicApiServiceFactory implements Factory<IslamicApiService> {
  private final Provider<Retrofit> retrofitProvider;

  public AppModule_ProvideIslamicApiServiceFactory(Provider<Retrofit> retrofitProvider) {
    this.retrofitProvider = retrofitProvider;
  }

  @Override
  public IslamicApiService get() {
    return provideIslamicApiService(retrofitProvider.get());
  }

  public static AppModule_ProvideIslamicApiServiceFactory create(
      Provider<Retrofit> retrofitProvider) {
    return new AppModule_ProvideIslamicApiServiceFactory(retrofitProvider);
  }

  public static IslamicApiService provideIslamicApiService(Retrofit retrofit) {
    return Preconditions.checkNotNullFromProvides(AppModule.INSTANCE.provideIslamicApiService(retrofit));
  }
}
