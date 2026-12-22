package co.appkarate.app_karate

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.RejectedExecutionException

class MainActivity : FlutterActivity() {
    // Sounds may overlap (a hyoshigi right after the gong's tail), so each
    // one gets its own worker; the UI thread never waits for audio.
    private val soundExecutor: ExecutorService = Executors.newCachedThreadPool()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SCREEN_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "keepOn") {
                    val enabled = call.arguments as? Boolean ?: false
                    if (enabled) {
                        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    } else {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    }
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SOUND_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "playPcm") {
                    val pcm = call.argument<ByteArray>("pcm")
                    val sampleRate = call.argument<Int>("sampleRate")
                    if (pcm == null || pcm.isEmpty() || sampleRate == null || sampleRate <= 0) {
                        result.error("bad_arguments", "pcm and sampleRate are required", null)
                    } else {
                        // After onDestroy the activity is going away: silence.
                        if (!soundExecutor.isShutdown) {
                            try {
                                soundExecutor.execute { playPcm(pcm, sampleRate) }
                            } catch (_: RejectedExecutionException) {
                                // Shut down between the check and the call.
                            }
                        }
                        result.success(null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        // Interrupts workers sleeping through a sound; each still releases
        // its track in `finally`.
        soundExecutor.shutdownNow()
        super.onDestroy()
    }

    /**
     * Plays 16-bit mono PCM once and releases the track; runs off the UI thread.
     * Sleeping for the sound's length is simpler and more reliable than a
     * playback marker on a static track, which some devices never report.
     */
    private fun playPcm(pcm: ByteArray, sampleRate: Int) {
        var track: AudioTrack? = null
        try {
            // Media usage follows the media volume, the same as the voice, so
            // the gong is as loud as the spoken commands.
            track = AudioTrack.Builder()
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build(),
                )
                .setAudioFormat(
                    AudioFormat.Builder()
                        .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                        .setSampleRate(sampleRate)
                        .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                        .build(),
                )
                .setTransferMode(AudioTrack.MODE_STATIC)
                .setBufferSizeInBytes(pcm.size)
                .build()
            track.write(pcm, 0, pcm.size)
            track.play()
            val durationMs = pcm.size / 2 * 1000L / sampleRate
            Thread.sleep(durationMs + RELEASE_MARGIN_MS)
            track.stop()
        } catch (_: InterruptedException) {
            // Shut down mid-sound (onDestroy): keep the flag for the pool.
            Thread.currentThread().interrupt()
        } catch (_: Exception) {
            // No sound is better than a crash mid-practice.
        } finally {
            track?.release()
        }
    }

    companion object {
        private const val SCREEN_CHANNEL = "co.appkarate.app_karate/screen"
        private const val SOUND_CHANNEL = "co.appkarate.app_karate/sound"
        private const val RELEASE_MARGIN_MS = 150L
    }
}
