package com.salatguard.ui.navigation

import androidx.compose.runtime.Composable
import androidx.navigation.NavHostController
import androidx.navigation.NavType
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.navArgument
import com.salatguard.ui.asma.AsmaScreen
import com.salatguard.ui.namaz.NamazGuideScreen
import com.salatguard.ui.hadith.HadithReaderScreen
import com.salatguard.ui.home.HomeScreen
import com.salatguard.ui.manualtimes.ManualTimesScreen
import com.salatguard.ui.onboarding.OnboardingScreen
import com.salatguard.ui.quran.QuranReaderScreen
import com.salatguard.ui.quran.QuranScreen
import com.salatguard.ui.settings.SettingsScreen
import com.salatguard.ui.tasbih.TasbihScreen

object NavRoutes {
    const val ONBOARDING    = "onboarding"
    const val HOME          = "home"
    const val SETTINGS      = "settings"
    const val MANUAL_TIMES  = "manual_times"
    const val TASBIH        = "tasbih"
    const val HADITH_READER = "hadith_reader"
    const val ASMA          = "asma"
    const val QURAN         = "quran"
    const val QURAN_READER  = "quran_reader/{surahNumber}/{scrollToAyah}"
    const val NAMAZ_GUIDE   = "namaz_guide"

    fun quranReaderRoute(surahNumber: Int, scrollToAyah: Int = 0) =
        "quran_reader/$surahNumber/$scrollToAyah"
}

@Composable
fun SalatGuardNavGraph(
    navController:    NavHostController,
    startDestination: String,
    onScheduleSync:   () -> Unit
) {
    NavHost(
        navController    = navController,
        startDestination = startDestination
    ) {
        composable(NavRoutes.ONBOARDING) {
            OnboardingScreen(
                onFinish = {
                    navController.navigate(NavRoutes.HOME) {
                        popUpTo(NavRoutes.ONBOARDING) { inclusive = true }
                    }
                }
            )
        }

        composable(NavRoutes.HOME) {
            HomeScreen(
                onNavigateToSettings    = { navController.navigate(NavRoutes.SETTINGS) },
                onNavigateToManualTimes = { navController.navigate(NavRoutes.MANUAL_TIMES) },
                onNavigateToTasbih      = { navController.navigate(NavRoutes.TASBIH) },
                onNavigateToHadiths     = { navController.navigate(NavRoutes.HADITH_READER) },
                onNavigateToAsma        = { navController.navigate(NavRoutes.ASMA) },
                onNavigateToQuran       = { navController.navigate(NavRoutes.QURAN) },
                onNavigateToNamazGuide  = { navController.navigate(NavRoutes.NAMAZ_GUIDE) },
                onScheduleSync          = onScheduleSync
            )
        }

        composable(NavRoutes.SETTINGS) {
            SettingsScreen(onNavigateBack = { navController.popBackStack() })
        }

        composable(NavRoutes.MANUAL_TIMES) {
            ManualTimesScreen(onNavigateBack = { navController.popBackStack() })
        }

        composable(NavRoutes.TASBIH) {
            TasbihScreen(onNavigateBack = { navController.popBackStack() })
        }

        composable(NavRoutes.HADITH_READER) {
            HadithReaderScreen(onNavigateBack = { navController.popBackStack() })
        }

        composable(NavRoutes.ASMA) {
            AsmaScreen(onNavigateBack = { navController.popBackStack() })
        }

        composable(NavRoutes.NAMAZ_GUIDE) {
            NamazGuideScreen(onNavigateBack = { navController.popBackStack() })
        }

        composable(NavRoutes.QURAN) {
            QuranScreen(
                onNavigateBack = { navController.popBackStack() },
                onOpenSurah    = { surahNumber, scrollToAyah ->
                    navController.navigate(NavRoutes.quranReaderRoute(surahNumber, scrollToAyah))
                }
            )
        }

        composable(
            route = NavRoutes.QURAN_READER,
            arguments = listOf(
                navArgument("surahNumber")  { type = NavType.IntType; defaultValue = 1 },
                navArgument("scrollToAyah") { type = NavType.IntType; defaultValue = 0 }
            )
        ) { backStack ->
            val surahNumber  = backStack.arguments?.getInt("surahNumber")  ?: 1
            val scrollToAyah = backStack.arguments?.getInt("scrollToAyah") ?: 0
            QuranReaderScreen(
                surahNumber    = surahNumber,
                scrollToAyah   = scrollToAyah,
                onNavigateBack = { navController.popBackStack() }
            )
        }
    }
}
