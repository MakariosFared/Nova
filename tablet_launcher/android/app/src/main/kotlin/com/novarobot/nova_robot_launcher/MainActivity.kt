package com.novarobot.nova_robot_launcher

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.os.BatteryManager
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.speech.tts.TextToSpeech
import android.view.View
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.Locale
import java.util.concurrent.Executors

class MainActivity : FlutterActivity(), TextToSpeech.OnInitListener {
    private val channelName = "com.novarobot.launcher/system"
    private val prefsName = "nova_robot_prefs"
    private val micPermReqCode = 4041
    private val bgExecutor = Executors.newSingleThreadExecutor()

    private var systemChannel: MethodChannel? = null
    private var tts: TextToSpeech? = null
    private var ttsReady = false
    private var speechRecognizer: SpeechRecognizer? = null
    private var pendingVoiceLocale: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        applyImmersiveMode()
        tts = TextToSpeech(this, this)
    }

    override fun onInit(status: Int) {
        ttsReady = (status == TextToSpeech.SUCCESS)
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) {
            applyImmersiveMode()
        }
    }

    override fun onDestroy() {
        speechRecognizer?.destroy()
        speechRecognizer = null
        tts?.stop()
        tts?.shutdown()
        bgExecutor.shutdownNow()
        super.onDestroy()
    }

    @Suppress("DEPRECATION")
    private fun applyImmersiveMode() {
        window.decorView.systemUiVisibility = (
            View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                or View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                or View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
                or View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
                or View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                or View.SYSTEM_UI_FLAG_FULLSCREEN
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == micPermReqCode) {
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            val locale = pendingVoiceLocale ?: "ar-EG"
            pendingVoiceLocale = null
            if (granted) {
                startNativeSpeech(locale)
            } else {
                sendVoiceEvent("error", mapOf("message" to "صلاحية المايك مرفوضة"))
            }
        }
    }

    private fun sendVoiceEvent(event: String, data: Map<String, Any> = emptyMap()) {
        runOnUiThread {
            systemChannel?.invokeMethod("onVoiceEvent", mapOf("event" to event, "data" to data))
        }
    }

    private fun startNativeSpeech(localeTag: String) {
        runOnUiThread {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
                checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED
            ) {
                pendingVoiceLocale = localeTag
                requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), micPermReqCode)
                return@runOnUiThread
            }

            if (!SpeechRecognizer.isRecognitionAvailable(this)) {
                sendVoiceEvent("error", mapOf("message" to "خدمة التعرف على الصوت غير متاحة على التابلت"))
                return@runOnUiThread
            }

            tts?.stop()
            speechRecognizer?.destroy()
            speechRecognizer = SpeechRecognizer.createSpeechRecognizer(this).apply {
                setRecognitionListener(object : RecognitionListener {
                    override fun onReadyForSpeech(params: Bundle?) {
                        sendVoiceEvent("listening", mapOf("active" to true))
                    }

                    override fun onBeginningOfSpeech() {}

                    override fun onRmsChanged(rmsdB: Float) {
                        val norm = ((rmsdB + 2f) / 12f).coerceIn(0f, 1f).toDouble()
                        sendVoiceEvent("rms", mapOf("level" to norm))
                    }

                    override fun onBufferReceived(buffer: ByteArray?) {}

                    override fun onEndOfSpeech() {
                        sendVoiceEvent("listening", mapOf("active" to false))
                    }

                    override fun onError(error: Int) {
                        sendVoiceEvent("listening", mapOf("active" to false))
                        val msg = when (error) {
                            SpeechRecognizer.ERROR_NO_MATCH -> "مسمعتش أمر واضح، جرب تاني"
                            SpeechRecognizer.ERROR_SPEECH_TIMEOUT -> "انتهى وقت الاستماع"
                            SpeechRecognizer.ERROR_NETWORK, SpeechRecognizer.ERROR_NETWORK_TIMEOUT -> "تأكد من اتصال الإنترنت للتعرف الصوتي"
                            SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> "محتاج صلاحية المايكروفون"
                            else -> "خطأ صوتي ($error)"
                        }
                        sendVoiceEvent("error", mapOf("message" to msg))
                    }

                    override fun onResults(results: Bundle?) {
                        sendVoiceEvent("listening", mapOf("active" to false))
                        val matches = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                        val text = matches?.firstOrNull()?.trim() ?: ""
                        if (text.isNotEmpty()) {
                            sendVoiceEvent("final", mapOf("text" to text))
                        }
                    }

                    override fun onPartialResults(partialResults: Bundle?) {
                        val matches = partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                        val text = matches?.firstOrNull()?.trim() ?: ""
                        if (text.isNotEmpty()) {
                            sendVoiceEvent("partial", mapOf("text" to text))
                        }
                    }

                    override fun onEvent(eventType: Int, params: Bundle?) {}
                })
            }

            val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                putExtra(RecognizerIntent.EXTRA_LANGUAGE, localeTag)
                putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, localeTag)
                putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
            }
            speechRecognizer?.startListening(intent)
        }
    }

    private fun stopNativeSpeech() {
        runOnUiThread {
            try {
                speechRecognizer?.stopListening()
                speechRecognizer?.cancel()
            } catch (_: Exception) {}
            sendVoiceEvent("listening", mapOf("active" to false))
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val prefs = getSharedPreferences(prefsName, Context.MODE_PRIVATE)

        systemChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        systemChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "startListening" -> {
                    val locale = call.argument<String>("locale") ?: "ar-EG"
                    startNativeSpeech(locale)
                    result.success(true)
                }

                "stopListening" -> {
                    stopNativeSpeech()
                    result.success(true)
                }

                "getInstalledApps" -> {
                    bgExecutor.execute {
                        val apps = queryLaunchableApps()
                        runOnUiThread { result.success(apps) }
                    }
                }

                "launchApp" -> {
                    val pkg = call.argument<String>("packageName")
                    if (pkg.isNullOrBlank()) {
                        result.success(false)
                    } else {
                        val intent = packageManager.getLaunchIntentForPackage(pkg)
                        if (intent != null) {
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    }
                }

                "launchSpacedesk" -> {
                    val pkg = findSpacedeskPackage()
                    if (pkg != null) {
                        val intent = packageManager.getLaunchIntentForPackage(pkg)
                        if (intent != null) {
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    } else {
                        try {
                            val marketIntent = Intent(
                                Intent.ACTION_VIEW,
                                android.net.Uri.parse("market://details?id=ph.spacedesk.beta")
                            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(marketIntent)
                        } catch (_: Exception) {}
                        result.success(false)
                    }
                }

                "hasSpacedesk" -> {
                    result.success(findSpacedeskPackage() != null)
                }

                "openHomeSettings" -> {
                    try {
                        startActivity(Intent(Settings.ACTION_HOME_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                        result.success(true)
                    } catch (e: Exception) {
                        startActivity(Intent(Settings.ACTION_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                        result.success(false)
                    }
                }

                "openAndroidSettings" -> {
                    startActivity(Intent(Settings.ACTION_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                    result.success(true)
                }

                "getTabletBattery" -> {
                    val intent = registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
                    val level = intent?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
                    val scale = intent?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
                    val status = intent?.getIntExtra(BatteryManager.EXTRA_STATUS, -1) ?: -1
                    val pct = if (level >= 0 && scale > 0) (level * 100) / scale else 100
                    val charging = status == BatteryManager.BATTERY_STATUS_CHARGING ||
                        status == BatteryManager.BATTERY_STATUS_FULL
                    result.success(mapOf("level" to pct, "charging" to charging))
                }

                "setScreenBrightness" -> {
                    val value = (call.argument<Double>("value") ?: 0.7).toFloat().coerceIn(0.05f, 1.0f)
                    val lp = window.attributes
                    lp.screenBrightness = value
                    window.attributes = lp
                    result.success(true)
                }

                "setKeepScreenOn" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: true
                    if (enabled) {
                        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    } else {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    }
                    result.success(true)
                }

                "speak" -> {
                    val text = call.argument<String>("text") ?: ""
                    if (ttsReady && text.isNotBlank()) {
                        val isArabic = text.any { it in '\u0600'..'\u06FF' }
                        val locale = if (isArabic) Locale("ar", "EG") else Locale.US
                        val langRes = tts?.setLanguage(locale)
                        if (langRes == TextToSpeech.LANG_MISSING_DATA || langRes == TextToSpeech.LANG_NOT_SUPPORTED) {
                            tts?.setLanguage(if (isArabic) Locale("ar") else Locale.ENGLISH)
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                            tts?.speak(text, TextToSpeech.QUEUE_FLUSH, null, "nova_utterance")
                        } else {
                            @Suppress("DEPRECATION")
                            tts?.speak(text, TextToSpeech.QUEUE_FLUSH, null)
                        }
                        result.success(true)
                    } else {
                        result.success(false)
                    }
                }

                "stopSpeaking" -> {
                    tts?.stop()
                    result.success(true)
                }

                "prefsGet" -> {
                    val key = call.argument<String>("key") ?: ""
                    val def = call.argument<String>("default") ?: ""
                    result.success(prefs.getString(key, def) ?: def)
                }

                "prefsSet" -> {
                    val key = call.argument<String>("key") ?: ""
                    val value = call.argument<String>("value") ?: ""
                    prefs.edit().putString(key, value).apply()
                    result.success(true)
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun findSpacedeskPackage(): String? {
        val candidates = listOf("ph.spacedesk.beta", "ph.spacedesk.viewer", "com.datronicsoft.spacedesk")
        for (pkg in candidates) {
            if (packageManager.getLaunchIntentForPackage(pkg) != null) return pkg
        }
        val mainIntent = Intent(Intent.ACTION_MAIN, null).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
        }
        val resolved = packageManager.queryIntentActivities(mainIntent, 0)
        for (ri in resolved) {
            val p = ri.activityInfo.packageName
            if (p.contains("spacedesk", ignoreCase = true)) return p
        }
        return null
    }

    private fun queryLaunchableApps(): List<Map<String, Any>> {
        val mainIntent = Intent(Intent.ACTION_MAIN, null).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
        }
        val resolved = packageManager.queryIntentActivities(mainIntent, 0)
        val result = mutableListOf<Map<String, Any>>()
        val seen = mutableSetOf<String>()

        for (ri in resolved) {
            val pkg = ri.activityInfo.packageName
            if (pkg == packageName || !seen.add(pkg)) continue
            val label = ri.loadLabel(packageManager)?.toString() ?: pkg
            val iconBytes = drawableToPngBytes(ri.loadIcon(packageManager))
            result.add(
                mapOf(
                    "name" to label,
                    "packageName" to pkg,
                    "icon" to iconBytes
                )
            )
        }
        result.sortBy { (it["name"] as String).lowercase(Locale.getDefault()) }
        return result
    }

    private fun drawableToPngBytes(drawable: Drawable): ByteArray {
        val size = 64
        val bitmap = if (drawable is BitmapDrawable && drawable.bitmap != null) {
            Bitmap.createScaledBitmap(drawable.bitmap, size, size, true)
        } else {
            val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bmp)
            drawable.setBounds(0, 0, canvas.width, canvas.height)
            drawable.draw(canvas)
            bmp
        }
        val stream = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 85, stream)
        return stream.toByteArray()
    }
}
