package com.snakesslither.snakes_slither

import androidx.core.splashscreen.SplashScreenViewProvider

/** Fades the system splash into Flutter frame 0 so the handoff is invisible. */
object SplashExit {
    private const val FADE_MS = 120L

    fun play(provider: SplashScreenViewProvider) {
        provider.view.animate()
            .alpha(0f)
            .setDuration(FADE_MS)
            .withEndAction { provider.remove() }
            .start()
    }
}
