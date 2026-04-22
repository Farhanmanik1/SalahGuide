package com.salatguard.ui

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.navigation.compose.rememberNavController
import com.salatguard.data.repository.UserPreferencesRepository
import com.salatguard.ui.navigation.NavRoutes
import com.salatguard.ui.navigation.SalatGuardNavGraph
import com.salatguard.work.WorkScheduler
import dagger.hilt.android.AndroidEntryPoint
import javax.inject.Inject

@AndroidEntryPoint
class MainActivity : ComponentActivity() {

    @Inject
    lateinit var workScheduler: WorkScheduler

    @Inject
    lateinit var userPreferencesRepository: UserPreferencesRepository

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        setContent {
            MaterialTheme {
                val navController = rememberNavController()
                
                // Read the initial state to decide start destination
                // In a production app, we might want a splash screen while this loads.
                val isOnboardingDone by userPreferencesRepository.isOnboardingDone.collectAsState(initial = null)

                Surface(
                    modifier = Modifier.fillMaxSize(),
                    color = MaterialTheme.colorScheme.background
                ) {
                    // Wait until we know the onboarding state before rendering the NavGraph
                    if (isOnboardingDone != null) {
                        val startDest = if (isOnboardingDone == true) NavRoutes.HOME else NavRoutes.ONBOARDING
                        
                        SalatGuardNavGraph(
                            navController = navController,
                            startDestination = startDest,
                            onScheduleSync = { workScheduler.scheduleImmediateSync() }
                        )
                    }
                }
            }
        }
    }
}
