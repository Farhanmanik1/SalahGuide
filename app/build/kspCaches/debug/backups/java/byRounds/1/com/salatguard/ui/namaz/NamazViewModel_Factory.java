package com.salatguard.ui.namaz;

import dagger.internal.DaggerGenerated;
import dagger.internal.Factory;
import dagger.internal.QualifierMetadata;
import dagger.internal.ScopeMetadata;
import javax.annotation.processing.Generated;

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
public final class NamazViewModel_Factory implements Factory<NamazViewModel> {
  @Override
  public NamazViewModel get() {
    return newInstance();
  }

  public static NamazViewModel_Factory create() {
    return InstanceHolder.INSTANCE;
  }

  public static NamazViewModel newInstance() {
    return new NamazViewModel();
  }

  private static final class InstanceHolder {
    private static final NamazViewModel_Factory INSTANCE = new NamazViewModel_Factory();
  }
}
