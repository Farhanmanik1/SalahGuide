package com.salatguard;

import android.app.Activity;
import android.app.Service;
import android.content.Context;
import android.view.View;
import androidx.datastore.core.DataStore;
import androidx.datastore.preferences.core.Preferences;
import androidx.fragment.app.Fragment;
import androidx.hilt.work.HiltWorkerFactory;
import androidx.hilt.work.WorkerAssistedFactory;
import androidx.hilt.work.WorkerFactoryModule_ProvideFactoryFactory;
import androidx.lifecycle.SavedStateHandle;
import androidx.lifecycle.ViewModel;
import androidx.work.ListenableWorker;
import androidx.work.WorkerParameters;
import com.salatguard.data.local.AppDatabase;
import com.salatguard.data.local.PrayerDao;
import com.salatguard.data.remote.IslamicApiService;
import com.salatguard.data.remote.QuranApiService;
import com.salatguard.data.repository.LocationRepository;
import com.salatguard.data.repository.PrayerTimesRepository;
import com.salatguard.data.repository.QuranPreferencesRepository;
import com.salatguard.data.repository.QuranRepository;
import com.salatguard.data.repository.UserPreferencesRepository;
import com.salatguard.di.AppModule_ProvideApiKeyInterceptorFactory;
import com.salatguard.di.AppModule_ProvideAppDatabaseFactory;
import com.salatguard.di.AppModule_ProvideIslamicApiServiceFactory;
import com.salatguard.di.AppModule_ProvideMoshiFactory;
import com.salatguard.di.AppModule_ProvideOkHttpClientFactory;
import com.salatguard.di.AppModule_ProvidePrayerDaoFactory;
import com.salatguard.di.AppModule_ProvideQuranApiServiceFactory;
import com.salatguard.di.AppModule_ProvideQuranOkHttpClientFactory;
import com.salatguard.di.AppModule_ProvideQuranRetrofitFactory;
import com.salatguard.di.AppModule_ProvideRetrofitFactory;
import com.salatguard.di.DataStoreModule_ProvideDataStoreFactory;
import com.salatguard.receiver.BootReceiver;
import com.salatguard.receiver.BootReceiver_MembersInjector;
import com.salatguard.ui.MainActivity;
import com.salatguard.ui.MainActivity_MembersInjector;
import com.salatguard.ui.home.HomeViewModel;
import com.salatguard.ui.home.HomeViewModel_HiltModules;
import com.salatguard.ui.manualtimes.ManualTimesViewModel;
import com.salatguard.ui.manualtimes.ManualTimesViewModel_HiltModules;
import com.salatguard.ui.namaz.NamazViewModel;
import com.salatguard.ui.namaz.NamazViewModel_HiltModules;
import com.salatguard.ui.onboarding.OnboardingViewModel;
import com.salatguard.ui.onboarding.OnboardingViewModel_HiltModules;
import com.salatguard.ui.quran.QuranViewModel;
import com.salatguard.ui.quran.QuranViewModel_HiltModules;
import com.salatguard.ui.settings.SettingsViewModel;
import com.salatguard.ui.settings.SettingsViewModel_HiltModules;
import com.salatguard.work.DailySchedulerWorker;
import com.salatguard.work.DailySchedulerWorker_AssistedFactory;
import com.salatguard.work.PrayerAlarmScheduler;
import com.salatguard.work.PrayerTriggerWorker;
import com.salatguard.work.PrayerTriggerWorker_AssistedFactory;
import com.salatguard.work.WorkScheduler;
import com.squareup.moshi.Moshi;
import dagger.hilt.android.ActivityRetainedLifecycle;
import dagger.hilt.android.ViewModelLifecycle;
import dagger.hilt.android.internal.builders.ActivityComponentBuilder;
import dagger.hilt.android.internal.builders.ActivityRetainedComponentBuilder;
import dagger.hilt.android.internal.builders.FragmentComponentBuilder;
import dagger.hilt.android.internal.builders.ServiceComponentBuilder;
import dagger.hilt.android.internal.builders.ViewComponentBuilder;
import dagger.hilt.android.internal.builders.ViewModelComponentBuilder;
import dagger.hilt.android.internal.builders.ViewWithFragmentComponentBuilder;
import dagger.hilt.android.internal.lifecycle.DefaultViewModelFactories;
import dagger.hilt.android.internal.lifecycle.DefaultViewModelFactories_InternalFactoryFactory_Factory;
import dagger.hilt.android.internal.managers.ActivityRetainedComponentManager_LifecycleModule_ProvideActivityRetainedLifecycleFactory;
import dagger.hilt.android.internal.managers.SavedStateHandleHolder;
import dagger.hilt.android.internal.modules.ApplicationContextModule;
import dagger.hilt.android.internal.modules.ApplicationContextModule_ProvideContextFactory;
import dagger.internal.DaggerGenerated;
import dagger.internal.DoubleCheck;
import dagger.internal.IdentifierNameString;
import dagger.internal.KeepFieldType;
import dagger.internal.LazyClassKeyMap;
import dagger.internal.MapBuilder;
import dagger.internal.Preconditions;
import dagger.internal.Provider;
import dagger.internal.SingleCheck;
import java.util.Collections;
import java.util.Map;
import java.util.Set;
import javax.annotation.processing.Generated;
import okhttp3.Interceptor;
import okhttp3.OkHttpClient;
import retrofit2.Retrofit;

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
public final class DaggerSalatGuardApp_HiltComponents_SingletonC {
  private DaggerSalatGuardApp_HiltComponents_SingletonC() {
  }

  public static Builder builder() {
    return new Builder();
  }

  public static final class Builder {
    private ApplicationContextModule applicationContextModule;

    private Builder() {
    }

    public Builder applicationContextModule(ApplicationContextModule applicationContextModule) {
      this.applicationContextModule = Preconditions.checkNotNull(applicationContextModule);
      return this;
    }

    public SalatGuardApp_HiltComponents.SingletonC build() {
      Preconditions.checkBuilderRequirement(applicationContextModule, ApplicationContextModule.class);
      return new SingletonCImpl(applicationContextModule);
    }
  }

  private static final class ActivityRetainedCBuilder implements SalatGuardApp_HiltComponents.ActivityRetainedC.Builder {
    private final SingletonCImpl singletonCImpl;

    private SavedStateHandleHolder savedStateHandleHolder;

    private ActivityRetainedCBuilder(SingletonCImpl singletonCImpl) {
      this.singletonCImpl = singletonCImpl;
    }

    @Override
    public ActivityRetainedCBuilder savedStateHandleHolder(
        SavedStateHandleHolder savedStateHandleHolder) {
      this.savedStateHandleHolder = Preconditions.checkNotNull(savedStateHandleHolder);
      return this;
    }

    @Override
    public SalatGuardApp_HiltComponents.ActivityRetainedC build() {
      Preconditions.checkBuilderRequirement(savedStateHandleHolder, SavedStateHandleHolder.class);
      return new ActivityRetainedCImpl(singletonCImpl, savedStateHandleHolder);
    }
  }

  private static final class ActivityCBuilder implements SalatGuardApp_HiltComponents.ActivityC.Builder {
    private final SingletonCImpl singletonCImpl;

    private final ActivityRetainedCImpl activityRetainedCImpl;

    private Activity activity;

    private ActivityCBuilder(SingletonCImpl singletonCImpl,
        ActivityRetainedCImpl activityRetainedCImpl) {
      this.singletonCImpl = singletonCImpl;
      this.activityRetainedCImpl = activityRetainedCImpl;
    }

    @Override
    public ActivityCBuilder activity(Activity activity) {
      this.activity = Preconditions.checkNotNull(activity);
      return this;
    }

    @Override
    public SalatGuardApp_HiltComponents.ActivityC build() {
      Preconditions.checkBuilderRequirement(activity, Activity.class);
      return new ActivityCImpl(singletonCImpl, activityRetainedCImpl, activity);
    }
  }

  private static final class FragmentCBuilder implements SalatGuardApp_HiltComponents.FragmentC.Builder {
    private final SingletonCImpl singletonCImpl;

    private final ActivityRetainedCImpl activityRetainedCImpl;

    private final ActivityCImpl activityCImpl;

    private Fragment fragment;

    private FragmentCBuilder(SingletonCImpl singletonCImpl,
        ActivityRetainedCImpl activityRetainedCImpl, ActivityCImpl activityCImpl) {
      this.singletonCImpl = singletonCImpl;
      this.activityRetainedCImpl = activityRetainedCImpl;
      this.activityCImpl = activityCImpl;
    }

    @Override
    public FragmentCBuilder fragment(Fragment fragment) {
      this.fragment = Preconditions.checkNotNull(fragment);
      return this;
    }

    @Override
    public SalatGuardApp_HiltComponents.FragmentC build() {
      Preconditions.checkBuilderRequirement(fragment, Fragment.class);
      return new FragmentCImpl(singletonCImpl, activityRetainedCImpl, activityCImpl, fragment);
    }
  }

  private static final class ViewWithFragmentCBuilder implements SalatGuardApp_HiltComponents.ViewWithFragmentC.Builder {
    private final SingletonCImpl singletonCImpl;

    private final ActivityRetainedCImpl activityRetainedCImpl;

    private final ActivityCImpl activityCImpl;

    private final FragmentCImpl fragmentCImpl;

    private View view;

    private ViewWithFragmentCBuilder(SingletonCImpl singletonCImpl,
        ActivityRetainedCImpl activityRetainedCImpl, ActivityCImpl activityCImpl,
        FragmentCImpl fragmentCImpl) {
      this.singletonCImpl = singletonCImpl;
      this.activityRetainedCImpl = activityRetainedCImpl;
      this.activityCImpl = activityCImpl;
      this.fragmentCImpl = fragmentCImpl;
    }

    @Override
    public ViewWithFragmentCBuilder view(View view) {
      this.view = Preconditions.checkNotNull(view);
      return this;
    }

    @Override
    public SalatGuardApp_HiltComponents.ViewWithFragmentC build() {
      Preconditions.checkBuilderRequirement(view, View.class);
      return new ViewWithFragmentCImpl(singletonCImpl, activityRetainedCImpl, activityCImpl, fragmentCImpl, view);
    }
  }

  private static final class ViewCBuilder implements SalatGuardApp_HiltComponents.ViewC.Builder {
    private final SingletonCImpl singletonCImpl;

    private final ActivityRetainedCImpl activityRetainedCImpl;

    private final ActivityCImpl activityCImpl;

    private View view;

    private ViewCBuilder(SingletonCImpl singletonCImpl, ActivityRetainedCImpl activityRetainedCImpl,
        ActivityCImpl activityCImpl) {
      this.singletonCImpl = singletonCImpl;
      this.activityRetainedCImpl = activityRetainedCImpl;
      this.activityCImpl = activityCImpl;
    }

    @Override
    public ViewCBuilder view(View view) {
      this.view = Preconditions.checkNotNull(view);
      return this;
    }

    @Override
    public SalatGuardApp_HiltComponents.ViewC build() {
      Preconditions.checkBuilderRequirement(view, View.class);
      return new ViewCImpl(singletonCImpl, activityRetainedCImpl, activityCImpl, view);
    }
  }

  private static final class ViewModelCBuilder implements SalatGuardApp_HiltComponents.ViewModelC.Builder {
    private final SingletonCImpl singletonCImpl;

    private final ActivityRetainedCImpl activityRetainedCImpl;

    private SavedStateHandle savedStateHandle;

    private ViewModelLifecycle viewModelLifecycle;

    private ViewModelCBuilder(SingletonCImpl singletonCImpl,
        ActivityRetainedCImpl activityRetainedCImpl) {
      this.singletonCImpl = singletonCImpl;
      this.activityRetainedCImpl = activityRetainedCImpl;
    }

    @Override
    public ViewModelCBuilder savedStateHandle(SavedStateHandle handle) {
      this.savedStateHandle = Preconditions.checkNotNull(handle);
      return this;
    }

    @Override
    public ViewModelCBuilder viewModelLifecycle(ViewModelLifecycle viewModelLifecycle) {
      this.viewModelLifecycle = Preconditions.checkNotNull(viewModelLifecycle);
      return this;
    }

    @Override
    public SalatGuardApp_HiltComponents.ViewModelC build() {
      Preconditions.checkBuilderRequirement(savedStateHandle, SavedStateHandle.class);
      Preconditions.checkBuilderRequirement(viewModelLifecycle, ViewModelLifecycle.class);
      return new ViewModelCImpl(singletonCImpl, activityRetainedCImpl, savedStateHandle, viewModelLifecycle);
    }
  }

  private static final class ServiceCBuilder implements SalatGuardApp_HiltComponents.ServiceC.Builder {
    private final SingletonCImpl singletonCImpl;

    private Service service;

    private ServiceCBuilder(SingletonCImpl singletonCImpl) {
      this.singletonCImpl = singletonCImpl;
    }

    @Override
    public ServiceCBuilder service(Service service) {
      this.service = Preconditions.checkNotNull(service);
      return this;
    }

    @Override
    public SalatGuardApp_HiltComponents.ServiceC build() {
      Preconditions.checkBuilderRequirement(service, Service.class);
      return new ServiceCImpl(singletonCImpl, service);
    }
  }

  private static final class ViewWithFragmentCImpl extends SalatGuardApp_HiltComponents.ViewWithFragmentC {
    private final SingletonCImpl singletonCImpl;

    private final ActivityRetainedCImpl activityRetainedCImpl;

    private final ActivityCImpl activityCImpl;

    private final FragmentCImpl fragmentCImpl;

    private final ViewWithFragmentCImpl viewWithFragmentCImpl = this;

    private ViewWithFragmentCImpl(SingletonCImpl singletonCImpl,
        ActivityRetainedCImpl activityRetainedCImpl, ActivityCImpl activityCImpl,
        FragmentCImpl fragmentCImpl, View viewParam) {
      this.singletonCImpl = singletonCImpl;
      this.activityRetainedCImpl = activityRetainedCImpl;
      this.activityCImpl = activityCImpl;
      this.fragmentCImpl = fragmentCImpl;


    }
  }

  private static final class FragmentCImpl extends SalatGuardApp_HiltComponents.FragmentC {
    private final SingletonCImpl singletonCImpl;

    private final ActivityRetainedCImpl activityRetainedCImpl;

    private final ActivityCImpl activityCImpl;

    private final FragmentCImpl fragmentCImpl = this;

    private FragmentCImpl(SingletonCImpl singletonCImpl,
        ActivityRetainedCImpl activityRetainedCImpl, ActivityCImpl activityCImpl,
        Fragment fragmentParam) {
      this.singletonCImpl = singletonCImpl;
      this.activityRetainedCImpl = activityRetainedCImpl;
      this.activityCImpl = activityCImpl;


    }

    @Override
    public DefaultViewModelFactories.InternalFactoryFactory getHiltInternalFactoryFactory() {
      return activityCImpl.getHiltInternalFactoryFactory();
    }

    @Override
    public ViewWithFragmentComponentBuilder viewWithFragmentComponentBuilder() {
      return new ViewWithFragmentCBuilder(singletonCImpl, activityRetainedCImpl, activityCImpl, fragmentCImpl);
    }
  }

  private static final class ViewCImpl extends SalatGuardApp_HiltComponents.ViewC {
    private final SingletonCImpl singletonCImpl;

    private final ActivityRetainedCImpl activityRetainedCImpl;

    private final ActivityCImpl activityCImpl;

    private final ViewCImpl viewCImpl = this;

    private ViewCImpl(SingletonCImpl singletonCImpl, ActivityRetainedCImpl activityRetainedCImpl,
        ActivityCImpl activityCImpl, View viewParam) {
      this.singletonCImpl = singletonCImpl;
      this.activityRetainedCImpl = activityRetainedCImpl;
      this.activityCImpl = activityCImpl;


    }
  }

  private static final class ActivityCImpl extends SalatGuardApp_HiltComponents.ActivityC {
    private final SingletonCImpl singletonCImpl;

    private final ActivityRetainedCImpl activityRetainedCImpl;

    private final ActivityCImpl activityCImpl = this;

    private ActivityCImpl(SingletonCImpl singletonCImpl,
        ActivityRetainedCImpl activityRetainedCImpl, Activity activityParam) {
      this.singletonCImpl = singletonCImpl;
      this.activityRetainedCImpl = activityRetainedCImpl;


    }

    @Override
    public void injectMainActivity(MainActivity mainActivity) {
      injectMainActivity2(mainActivity);
    }

    @Override
    public DefaultViewModelFactories.InternalFactoryFactory getHiltInternalFactoryFactory() {
      return DefaultViewModelFactories_InternalFactoryFactory_Factory.newInstance(getViewModelKeys(), new ViewModelCBuilder(singletonCImpl, activityRetainedCImpl));
    }

    @Override
    public Map<Class<?>, Boolean> getViewModelKeys() {
      return LazyClassKeyMap.<Boolean>of(MapBuilder.<String, Boolean>newMapBuilder(6).put(LazyClassKeyProvider.com_salatguard_ui_home_HomeViewModel, HomeViewModel_HiltModules.KeyModule.provide()).put(LazyClassKeyProvider.com_salatguard_ui_manualtimes_ManualTimesViewModel, ManualTimesViewModel_HiltModules.KeyModule.provide()).put(LazyClassKeyProvider.com_salatguard_ui_namaz_NamazViewModel, NamazViewModel_HiltModules.KeyModule.provide()).put(LazyClassKeyProvider.com_salatguard_ui_onboarding_OnboardingViewModel, OnboardingViewModel_HiltModules.KeyModule.provide()).put(LazyClassKeyProvider.com_salatguard_ui_quran_QuranViewModel, QuranViewModel_HiltModules.KeyModule.provide()).put(LazyClassKeyProvider.com_salatguard_ui_settings_SettingsViewModel, SettingsViewModel_HiltModules.KeyModule.provide()).build());
    }

    @Override
    public ViewModelComponentBuilder getViewModelComponentBuilder() {
      return new ViewModelCBuilder(singletonCImpl, activityRetainedCImpl);
    }

    @Override
    public FragmentComponentBuilder fragmentComponentBuilder() {
      return new FragmentCBuilder(singletonCImpl, activityRetainedCImpl, activityCImpl);
    }

    @Override
    public ViewComponentBuilder viewComponentBuilder() {
      return new ViewCBuilder(singletonCImpl, activityRetainedCImpl, activityCImpl);
    }

    private MainActivity injectMainActivity2(MainActivity instance) {
      MainActivity_MembersInjector.injectWorkScheduler(instance, singletonCImpl.workSchedulerProvider.get());
      MainActivity_MembersInjector.injectUserPreferencesRepository(instance, singletonCImpl.userPreferencesRepositoryProvider.get());
      return instance;
    }

    @IdentifierNameString
    private static final class LazyClassKeyProvider {
      static String com_salatguard_ui_namaz_NamazViewModel = "com.salatguard.ui.namaz.NamazViewModel";

      static String com_salatguard_ui_onboarding_OnboardingViewModel = "com.salatguard.ui.onboarding.OnboardingViewModel";

      static String com_salatguard_ui_manualtimes_ManualTimesViewModel = "com.salatguard.ui.manualtimes.ManualTimesViewModel";

      static String com_salatguard_ui_settings_SettingsViewModel = "com.salatguard.ui.settings.SettingsViewModel";

      static String com_salatguard_ui_home_HomeViewModel = "com.salatguard.ui.home.HomeViewModel";

      static String com_salatguard_ui_quran_QuranViewModel = "com.salatguard.ui.quran.QuranViewModel";

      @KeepFieldType
      NamazViewModel com_salatguard_ui_namaz_NamazViewModel2;

      @KeepFieldType
      OnboardingViewModel com_salatguard_ui_onboarding_OnboardingViewModel2;

      @KeepFieldType
      ManualTimesViewModel com_salatguard_ui_manualtimes_ManualTimesViewModel2;

      @KeepFieldType
      SettingsViewModel com_salatguard_ui_settings_SettingsViewModel2;

      @KeepFieldType
      HomeViewModel com_salatguard_ui_home_HomeViewModel2;

      @KeepFieldType
      QuranViewModel com_salatguard_ui_quran_QuranViewModel2;
    }
  }

  private static final class ViewModelCImpl extends SalatGuardApp_HiltComponents.ViewModelC {
    private final SingletonCImpl singletonCImpl;

    private final ActivityRetainedCImpl activityRetainedCImpl;

    private final ViewModelCImpl viewModelCImpl = this;

    private Provider<HomeViewModel> homeViewModelProvider;

    private Provider<ManualTimesViewModel> manualTimesViewModelProvider;

    private Provider<NamazViewModel> namazViewModelProvider;

    private Provider<OnboardingViewModel> onboardingViewModelProvider;

    private Provider<QuranViewModel> quranViewModelProvider;

    private Provider<SettingsViewModel> settingsViewModelProvider;

    private ViewModelCImpl(SingletonCImpl singletonCImpl,
        ActivityRetainedCImpl activityRetainedCImpl, SavedStateHandle savedStateHandleParam,
        ViewModelLifecycle viewModelLifecycleParam) {
      this.singletonCImpl = singletonCImpl;
      this.activityRetainedCImpl = activityRetainedCImpl;

      initialize(savedStateHandleParam, viewModelLifecycleParam);

    }

    @SuppressWarnings("unchecked")
    private void initialize(final SavedStateHandle savedStateHandleParam,
        final ViewModelLifecycle viewModelLifecycleParam) {
      this.homeViewModelProvider = new SwitchingProvider<>(singletonCImpl, activityRetainedCImpl, viewModelCImpl, 0);
      this.manualTimesViewModelProvider = new SwitchingProvider<>(singletonCImpl, activityRetainedCImpl, viewModelCImpl, 1);
      this.namazViewModelProvider = new SwitchingProvider<>(singletonCImpl, activityRetainedCImpl, viewModelCImpl, 2);
      this.onboardingViewModelProvider = new SwitchingProvider<>(singletonCImpl, activityRetainedCImpl, viewModelCImpl, 3);
      this.quranViewModelProvider = new SwitchingProvider<>(singletonCImpl, activityRetainedCImpl, viewModelCImpl, 4);
      this.settingsViewModelProvider = new SwitchingProvider<>(singletonCImpl, activityRetainedCImpl, viewModelCImpl, 5);
    }

    @Override
    public Map<Class<?>, javax.inject.Provider<ViewModel>> getHiltViewModelMap() {
      return LazyClassKeyMap.<javax.inject.Provider<ViewModel>>of(MapBuilder.<String, javax.inject.Provider<ViewModel>>newMapBuilder(6).put(LazyClassKeyProvider.com_salatguard_ui_home_HomeViewModel, ((Provider) homeViewModelProvider)).put(LazyClassKeyProvider.com_salatguard_ui_manualtimes_ManualTimesViewModel, ((Provider) manualTimesViewModelProvider)).put(LazyClassKeyProvider.com_salatguard_ui_namaz_NamazViewModel, ((Provider) namazViewModelProvider)).put(LazyClassKeyProvider.com_salatguard_ui_onboarding_OnboardingViewModel, ((Provider) onboardingViewModelProvider)).put(LazyClassKeyProvider.com_salatguard_ui_quran_QuranViewModel, ((Provider) quranViewModelProvider)).put(LazyClassKeyProvider.com_salatguard_ui_settings_SettingsViewModel, ((Provider) settingsViewModelProvider)).build());
    }

    @Override
    public Map<Class<?>, Object> getHiltViewModelAssistedMap() {
      return Collections.<Class<?>, Object>emptyMap();
    }

    @IdentifierNameString
    private static final class LazyClassKeyProvider {
      static String com_salatguard_ui_home_HomeViewModel = "com.salatguard.ui.home.HomeViewModel";

      static String com_salatguard_ui_namaz_NamazViewModel = "com.salatguard.ui.namaz.NamazViewModel";

      static String com_salatguard_ui_quran_QuranViewModel = "com.salatguard.ui.quran.QuranViewModel";

      static String com_salatguard_ui_manualtimes_ManualTimesViewModel = "com.salatguard.ui.manualtimes.ManualTimesViewModel";

      static String com_salatguard_ui_onboarding_OnboardingViewModel = "com.salatguard.ui.onboarding.OnboardingViewModel";

      static String com_salatguard_ui_settings_SettingsViewModel = "com.salatguard.ui.settings.SettingsViewModel";

      @KeepFieldType
      HomeViewModel com_salatguard_ui_home_HomeViewModel2;

      @KeepFieldType
      NamazViewModel com_salatguard_ui_namaz_NamazViewModel2;

      @KeepFieldType
      QuranViewModel com_salatguard_ui_quran_QuranViewModel2;

      @KeepFieldType
      ManualTimesViewModel com_salatguard_ui_manualtimes_ManualTimesViewModel2;

      @KeepFieldType
      OnboardingViewModel com_salatguard_ui_onboarding_OnboardingViewModel2;

      @KeepFieldType
      SettingsViewModel com_salatguard_ui_settings_SettingsViewModel2;
    }

    private static final class SwitchingProvider<T> implements Provider<T> {
      private final SingletonCImpl singletonCImpl;

      private final ActivityRetainedCImpl activityRetainedCImpl;

      private final ViewModelCImpl viewModelCImpl;

      private final int id;

      SwitchingProvider(SingletonCImpl singletonCImpl, ActivityRetainedCImpl activityRetainedCImpl,
          ViewModelCImpl viewModelCImpl, int id) {
        this.singletonCImpl = singletonCImpl;
        this.activityRetainedCImpl = activityRetainedCImpl;
        this.viewModelCImpl = viewModelCImpl;
        this.id = id;
      }

      @SuppressWarnings("unchecked")
      @Override
      public T get() {
        switch (id) {
          case 0: // com.salatguard.ui.home.HomeViewModel 
          return (T) new HomeViewModel(ApplicationContextModule_ProvideContextFactory.provideContext(singletonCImpl.applicationContextModule), singletonCImpl.prayerTimesRepositoryProvider.get(), singletonCImpl.userPreferencesRepositoryProvider.get(), singletonCImpl.prayerAlarmSchedulerProvider.get());

          case 1: // com.salatguard.ui.manualtimes.ManualTimesViewModel 
          return (T) new ManualTimesViewModel(singletonCImpl.userPreferencesRepositoryProvider.get());

          case 2: // com.salatguard.ui.namaz.NamazViewModel 
          return (T) new NamazViewModel();

          case 3: // com.salatguard.ui.onboarding.OnboardingViewModel 
          return (T) new OnboardingViewModel(singletonCImpl.userPreferencesRepositoryProvider.get());

          case 4: // com.salatguard.ui.quran.QuranViewModel 
          return (T) new QuranViewModel(singletonCImpl.quranRepositoryProvider.get(), singletonCImpl.quranPreferencesRepositoryProvider.get());

          case 5: // com.salatguard.ui.settings.SettingsViewModel 
          return (T) new SettingsViewModel(singletonCImpl.userPreferencesRepositoryProvider.get());

          default: throw new AssertionError(id);
        }
      }
    }
  }

  private static final class ActivityRetainedCImpl extends SalatGuardApp_HiltComponents.ActivityRetainedC {
    private final SingletonCImpl singletonCImpl;

    private final ActivityRetainedCImpl activityRetainedCImpl = this;

    private Provider<ActivityRetainedLifecycle> provideActivityRetainedLifecycleProvider;

    private ActivityRetainedCImpl(SingletonCImpl singletonCImpl,
        SavedStateHandleHolder savedStateHandleHolderParam) {
      this.singletonCImpl = singletonCImpl;

      initialize(savedStateHandleHolderParam);

    }

    @SuppressWarnings("unchecked")
    private void initialize(final SavedStateHandleHolder savedStateHandleHolderParam) {
      this.provideActivityRetainedLifecycleProvider = DoubleCheck.provider(new SwitchingProvider<ActivityRetainedLifecycle>(singletonCImpl, activityRetainedCImpl, 0));
    }

    @Override
    public ActivityComponentBuilder activityComponentBuilder() {
      return new ActivityCBuilder(singletonCImpl, activityRetainedCImpl);
    }

    @Override
    public ActivityRetainedLifecycle getActivityRetainedLifecycle() {
      return provideActivityRetainedLifecycleProvider.get();
    }

    private static final class SwitchingProvider<T> implements Provider<T> {
      private final SingletonCImpl singletonCImpl;

      private final ActivityRetainedCImpl activityRetainedCImpl;

      private final int id;

      SwitchingProvider(SingletonCImpl singletonCImpl, ActivityRetainedCImpl activityRetainedCImpl,
          int id) {
        this.singletonCImpl = singletonCImpl;
        this.activityRetainedCImpl = activityRetainedCImpl;
        this.id = id;
      }

      @SuppressWarnings("unchecked")
      @Override
      public T get() {
        switch (id) {
          case 0: // dagger.hilt.android.ActivityRetainedLifecycle 
          return (T) ActivityRetainedComponentManager_LifecycleModule_ProvideActivityRetainedLifecycleFactory.provideActivityRetainedLifecycle();

          default: throw new AssertionError(id);
        }
      }
    }
  }

  private static final class ServiceCImpl extends SalatGuardApp_HiltComponents.ServiceC {
    private final SingletonCImpl singletonCImpl;

    private final ServiceCImpl serviceCImpl = this;

    private ServiceCImpl(SingletonCImpl singletonCImpl, Service serviceParam) {
      this.singletonCImpl = singletonCImpl;


    }
  }

  private static final class SingletonCImpl extends SalatGuardApp_HiltComponents.SingletonC {
    private final ApplicationContextModule applicationContextModule;

    private final SingletonCImpl singletonCImpl = this;

    private Provider<Interceptor> provideApiKeyInterceptorProvider;

    private Provider<OkHttpClient> provideOkHttpClientProvider;

    private Provider<Moshi> provideMoshiProvider;

    private Provider<Retrofit> provideRetrofitProvider;

    private Provider<IslamicApiService> provideIslamicApiServiceProvider;

    private Provider<AppDatabase> provideAppDatabaseProvider;

    private Provider<PrayerDao> providePrayerDaoProvider;

    private Provider<DataStore<Preferences>> provideDataStoreProvider;

    private Provider<LocationRepository> locationRepositoryProvider;

    private Provider<UserPreferencesRepository> userPreferencesRepositoryProvider;

    private Provider<PrayerTimesRepository> prayerTimesRepositoryProvider;

    private Provider<WorkScheduler> workSchedulerProvider;

    private Provider<DailySchedulerWorker_AssistedFactory> dailySchedulerWorker_AssistedFactoryProvider;

    private Provider<PrayerTriggerWorker_AssistedFactory> prayerTriggerWorker_AssistedFactoryProvider;

    private Provider<PrayerAlarmScheduler> prayerAlarmSchedulerProvider;

    private Provider<OkHttpClient> provideQuranOkHttpClientProvider;

    private Provider<Retrofit> provideQuranRetrofitProvider;

    private Provider<QuranApiService> provideQuranApiServiceProvider;

    private Provider<QuranRepository> quranRepositoryProvider;

    private Provider<QuranPreferencesRepository> quranPreferencesRepositoryProvider;

    private SingletonCImpl(ApplicationContextModule applicationContextModuleParam) {
      this.applicationContextModule = applicationContextModuleParam;
      initialize(applicationContextModuleParam);

    }

    private Map<String, javax.inject.Provider<WorkerAssistedFactory<? extends ListenableWorker>>> mapOfStringAndProviderOfWorkerAssistedFactoryOf(
        ) {
      return MapBuilder.<String, javax.inject.Provider<WorkerAssistedFactory<? extends ListenableWorker>>>newMapBuilder(2).put("com.salatguard.work.DailySchedulerWorker", ((Provider) dailySchedulerWorker_AssistedFactoryProvider)).put("com.salatguard.work.PrayerTriggerWorker", ((Provider) prayerTriggerWorker_AssistedFactoryProvider)).build();
    }

    private HiltWorkerFactory hiltWorkerFactory() {
      return WorkerFactoryModule_ProvideFactoryFactory.provideFactory(mapOfStringAndProviderOfWorkerAssistedFactoryOf());
    }

    @SuppressWarnings("unchecked")
    private void initialize(final ApplicationContextModule applicationContextModuleParam) {
      this.provideApiKeyInterceptorProvider = DoubleCheck.provider(new SwitchingProvider<Interceptor>(singletonCImpl, 5));
      this.provideOkHttpClientProvider = DoubleCheck.provider(new SwitchingProvider<OkHttpClient>(singletonCImpl, 4));
      this.provideMoshiProvider = DoubleCheck.provider(new SwitchingProvider<Moshi>(singletonCImpl, 6));
      this.provideRetrofitProvider = DoubleCheck.provider(new SwitchingProvider<Retrofit>(singletonCImpl, 3));
      this.provideIslamicApiServiceProvider = DoubleCheck.provider(new SwitchingProvider<IslamicApiService>(singletonCImpl, 2));
      this.provideAppDatabaseProvider = DoubleCheck.provider(new SwitchingProvider<AppDatabase>(singletonCImpl, 8));
      this.providePrayerDaoProvider = DoubleCheck.provider(new SwitchingProvider<PrayerDao>(singletonCImpl, 7));
      this.provideDataStoreProvider = DoubleCheck.provider(new SwitchingProvider<DataStore<Preferences>>(singletonCImpl, 10));
      this.locationRepositoryProvider = DoubleCheck.provider(new SwitchingProvider<LocationRepository>(singletonCImpl, 9));
      this.userPreferencesRepositoryProvider = DoubleCheck.provider(new SwitchingProvider<UserPreferencesRepository>(singletonCImpl, 11));
      this.prayerTimesRepositoryProvider = DoubleCheck.provider(new SwitchingProvider<PrayerTimesRepository>(singletonCImpl, 1));
      this.workSchedulerProvider = DoubleCheck.provider(new SwitchingProvider<WorkScheduler>(singletonCImpl, 12));
      this.dailySchedulerWorker_AssistedFactoryProvider = SingleCheck.provider(new SwitchingProvider<DailySchedulerWorker_AssistedFactory>(singletonCImpl, 0));
      this.prayerTriggerWorker_AssistedFactoryProvider = SingleCheck.provider(new SwitchingProvider<PrayerTriggerWorker_AssistedFactory>(singletonCImpl, 13));
      this.prayerAlarmSchedulerProvider = DoubleCheck.provider(new SwitchingProvider<PrayerAlarmScheduler>(singletonCImpl, 14));
      this.provideQuranOkHttpClientProvider = DoubleCheck.provider(new SwitchingProvider<OkHttpClient>(singletonCImpl, 18));
      this.provideQuranRetrofitProvider = DoubleCheck.provider(new SwitchingProvider<Retrofit>(singletonCImpl, 17));
      this.provideQuranApiServiceProvider = DoubleCheck.provider(new SwitchingProvider<QuranApiService>(singletonCImpl, 16));
      this.quranRepositoryProvider = DoubleCheck.provider(new SwitchingProvider<QuranRepository>(singletonCImpl, 15));
      this.quranPreferencesRepositoryProvider = DoubleCheck.provider(new SwitchingProvider<QuranPreferencesRepository>(singletonCImpl, 19));
    }

    @Override
    public void injectSalatGuardApp(SalatGuardApp salatGuardApp) {
      injectSalatGuardApp2(salatGuardApp);
    }

    @Override
    public void injectBootReceiver(BootReceiver bootReceiver) {
      injectBootReceiver2(bootReceiver);
    }

    @Override
    public UserPreferencesRepository getUserPreferencesRepository() {
      return userPreferencesRepositoryProvider.get();
    }

    @Override
    public Set<Boolean> getDisableFragmentGetContextFix() {
      return Collections.<Boolean>emptySet();
    }

    @Override
    public ActivityRetainedComponentBuilder retainedComponentBuilder() {
      return new ActivityRetainedCBuilder(singletonCImpl);
    }

    @Override
    public ServiceComponentBuilder serviceComponentBuilder() {
      return new ServiceCBuilder(singletonCImpl);
    }

    private SalatGuardApp injectSalatGuardApp2(SalatGuardApp instance) {
      SalatGuardApp_MembersInjector.injectWorkerFactory(instance, hiltWorkerFactory());
      return instance;
    }

    private BootReceiver injectBootReceiver2(BootReceiver instance) {
      BootReceiver_MembersInjector.injectWorkScheduler(instance, workSchedulerProvider.get());
      return instance;
    }

    private static final class SwitchingProvider<T> implements Provider<T> {
      private final SingletonCImpl singletonCImpl;

      private final int id;

      SwitchingProvider(SingletonCImpl singletonCImpl, int id) {
        this.singletonCImpl = singletonCImpl;
        this.id = id;
      }

      @SuppressWarnings("unchecked")
      @Override
      public T get() {
        switch (id) {
          case 0: // com.salatguard.work.DailySchedulerWorker_AssistedFactory 
          return (T) new DailySchedulerWorker_AssistedFactory() {
            @Override
            public DailySchedulerWorker create(Context context, WorkerParameters workerParams) {
              return new DailySchedulerWorker(context, workerParams, singletonCImpl.prayerTimesRepositoryProvider.get(), singletonCImpl.workSchedulerProvider.get());
            }
          };

          case 1: // com.salatguard.data.repository.PrayerTimesRepository 
          return (T) new PrayerTimesRepository(ApplicationContextModule_ProvideContextFactory.provideContext(singletonCImpl.applicationContextModule), singletonCImpl.provideIslamicApiServiceProvider.get(), singletonCImpl.providePrayerDaoProvider.get(), singletonCImpl.locationRepositoryProvider.get(), singletonCImpl.userPreferencesRepositoryProvider.get());

          case 2: // com.salatguard.data.remote.IslamicApiService 
          return (T) AppModule_ProvideIslamicApiServiceFactory.provideIslamicApiService(singletonCImpl.provideRetrofitProvider.get());

          case 3: // retrofit2.Retrofit 
          return (T) AppModule_ProvideRetrofitFactory.provideRetrofit(singletonCImpl.provideOkHttpClientProvider.get(), singletonCImpl.provideMoshiProvider.get());

          case 4: // okhttp3.OkHttpClient 
          return (T) AppModule_ProvideOkHttpClientFactory.provideOkHttpClient(singletonCImpl.provideApiKeyInterceptorProvider.get());

          case 5: // okhttp3.Interceptor 
          return (T) AppModule_ProvideApiKeyInterceptorFactory.provideApiKeyInterceptor();

          case 6: // com.squareup.moshi.Moshi 
          return (T) AppModule_ProvideMoshiFactory.provideMoshi();

          case 7: // com.salatguard.data.local.PrayerDao 
          return (T) AppModule_ProvidePrayerDaoFactory.providePrayerDao(singletonCImpl.provideAppDatabaseProvider.get());

          case 8: // com.salatguard.data.local.AppDatabase 
          return (T) AppModule_ProvideAppDatabaseFactory.provideAppDatabase(ApplicationContextModule_ProvideContextFactory.provideContext(singletonCImpl.applicationContextModule));

          case 9: // com.salatguard.data.repository.LocationRepository 
          return (T) new LocationRepository(ApplicationContextModule_ProvideContextFactory.provideContext(singletonCImpl.applicationContextModule), singletonCImpl.provideDataStoreProvider.get());

          case 10: // androidx.datastore.core.DataStore<androidx.datastore.preferences.core.Preferences> 
          return (T) DataStoreModule_ProvideDataStoreFactory.provideDataStore(ApplicationContextModule_ProvideContextFactory.provideContext(singletonCImpl.applicationContextModule));

          case 11: // com.salatguard.data.repository.UserPreferencesRepository 
          return (T) new UserPreferencesRepository(singletonCImpl.provideDataStoreProvider.get());

          case 12: // com.salatguard.work.WorkScheduler 
          return (T) new WorkScheduler(ApplicationContextModule_ProvideContextFactory.provideContext(singletonCImpl.applicationContextModule));

          case 13: // com.salatguard.work.PrayerTriggerWorker_AssistedFactory 
          return (T) new PrayerTriggerWorker_AssistedFactory() {
            @Override
            public PrayerTriggerWorker create(Context context2, WorkerParameters workerParams2) {
              return new PrayerTriggerWorker(context2, workerParams2);
            }
          };

          case 14: // com.salatguard.work.PrayerAlarmScheduler 
          return (T) new PrayerAlarmScheduler(ApplicationContextModule_ProvideContextFactory.provideContext(singletonCImpl.applicationContextModule));

          case 15: // com.salatguard.data.repository.QuranRepository 
          return (T) new QuranRepository(singletonCImpl.provideQuranApiServiceProvider.get());

          case 16: // com.salatguard.data.remote.QuranApiService 
          return (T) AppModule_ProvideQuranApiServiceFactory.provideQuranApiService(singletonCImpl.provideQuranRetrofitProvider.get());

          case 17: // @com.salatguard.di.QuranRetrofit retrofit2.Retrofit 
          return (T) AppModule_ProvideQuranRetrofitFactory.provideQuranRetrofit(singletonCImpl.provideQuranOkHttpClientProvider.get(), singletonCImpl.provideMoshiProvider.get());

          case 18: // @com.salatguard.di.QuranRetrofit okhttp3.OkHttpClient 
          return (T) AppModule_ProvideQuranOkHttpClientFactory.provideQuranOkHttpClient();

          case 19: // com.salatguard.data.repository.QuranPreferencesRepository 
          return (T) new QuranPreferencesRepository(singletonCImpl.provideDataStoreProvider.get());

          default: throw new AssertionError(id);
        }
      }
    }
  }
}
