
package com.example.mira

import android.content.Context
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.util.Log

object MiraAlarmPlayer {

    private var player: MediaPlayer? = null
    private val handler = Handler(Looper.getMainLooper())

    private val stopTask = Runnable {
        stop()
    }

    fun play(
        context: Context,
        soundIndex: Int,
        durationSeconds: Int
    ) {
        require(soundIndex in 0..2) {
            "Invalid alarm sound."
        }

        require(durationSeconds in listOf(15, 30, 60)) {
            "Invalid alarm duration."
        }

        stop()

        // Silent mode
        if (soundIndex == 2) return

        val soundResource = when (soundIndex) {
            0 -> R.raw.mira_gentle_bell
            1 -> R.raw.mira_chime
            else -> return
        }

        val mediaPlayer = MediaPlayer()

        try {
            mediaPlayer.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(
                        AudioAttributes.CONTENT_TYPE_SONIFICATION
                    )
                    .build()
            )

            val soundUri = Uri.parse(
                "android.resource://${context.packageName}/$soundResource"
            )

            mediaPlayer.setDataSource(context, soundUri)
            mediaPlayer.isLooping = true

            mediaPlayer.setOnErrorListener { failedPlayer, _, _ ->
                if (player === failedPlayer) {
                    stop()
                }
                true
            }

            // Keep the CPU awake during alarm playback
            mediaPlayer.setWakeMode(
                context,
                PowerManager.PARTIAL_WAKE_LOCK
            )

            mediaPlayer.prepare()
            player = mediaPlayer
            mediaPlayer.start()

            // Automatically stop when the duration expires
            handler.postDelayed(
                stopTask,
                durationSeconds * 1000L
            )

            Log.d(
                "MiraAlarmPlayer",
                "Alarm started for $durationSeconds seconds."
            )

        } catch (error: Exception) {
            player = null
            mediaPlayer.release()

            Log.e(
                "MiraAlarmPlayer",
                "Alarm playback failed.",
                error
            )

            throw error
        }
    }

    fun stop() {
        handler.removeCallbacks(stopTask)

        val currentPlayer = player
        player = null

        currentPlayer?.release()

        Log.d(
            "MiraAlarmPlayer",
            "Alarm stopped."
        )
    }

    fun isPlaying(): Boolean {
        return player?.isPlaying == true
    }
}
