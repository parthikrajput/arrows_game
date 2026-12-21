package com.snakesslither.snakes_slither

import androidx.core.splashscreen.SplashScreenViewProvider

/** Fades the system splash into Flutter frame 0. Both are the same plain
 *  paper colour, so nothing is seen and no blur is needed. */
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
