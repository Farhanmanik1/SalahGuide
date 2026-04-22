package com.salatguard.di;

import com.squareup.moshi.Moshi;
import dagger.internal.DaggerGenerated;
import dagger.internal.Factory;
import dagger.internal.Preconditions;
import dagger.internal.QualifierMetadata;
import dagger.internal.ScopeMetadata;
import javax.annotation.processing.Generated;
import javax.inject.Provider;
import okhttp3.OkHttpClient;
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
public final class AppModule_ProvideQuranRetrofitFactory implements Factory<Retrofit> {
  private final Provider<OkHttpClient> quranClientProvider;

  private final Provider<Moshi> moshiProvider;

  public AppModule_ProvideQuranRetrofitFactory(Provider<OkHttpClient> quranClientProvider,
      Provider<Moshi> moshiProvider) {
    this.quranClientProvider = quranClientProvider;
    this.moshiProvider = moshiProvider;
  }

  @Override
  public Retrofit get() {
    return provideQuranRetrofit(quranClientProvider.get(), moshiProvider.get());
  }

  public static AppModule_ProvideQuranRetrofitFactory create(
      Provider<OkHttpClient> quranClientProvider, Provider<Moshi> moshiProvider) {
    return new AppModule_ProvideQuranRetrofitFactory(quranClientProvider, moshiProvider);
  }

  public static Retrofit provideQuranRetrofit(OkHttpClient quranClient, Moshi moshi) {
    return Preconditions.checkNotNullFromProvides(AppModule.INSTANCE.provideQuranRetrofit(quranClient, moshi));
  }
}
