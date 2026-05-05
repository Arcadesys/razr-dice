package com.razrdice.razr_dice

import android.app.Presentation
import android.graphics.Color
import android.hardware.display.DisplayManager
import android.os.Bundle
import android.util.Log
import android.view.Display
import android.view.Gravity
import android.view.ViewGroup
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.content.ContextCompat
import androidx.window.area.WindowAreaCapability
import androidx.window.area.WindowAreaController
import androidx.window.area.WindowAreaInfo
import androidx.window.area.WindowAreaPresentationSessionCallback
import androidx.window.area.WindowAreaSessionPresenter
import androidx.window.core.ExperimentalWindowApi
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.onEach
import kotlinx.coroutines.launch
import java.io.File
import java.util.concurrent.Executor

private const val CHANNEL = "com.razrdice.razr_dice/dual_screen"
private const val LOG_TAG = "RazrDiceDualScreen"
private const val DEBUG_LOG_FILE = "dual_screen_debug.log"

@OptIn(ExperimentalWindowApi::class)
class MainActivity : FlutterActivity(), WindowAreaPresentationSessionCallback {

    private var windowAreaController: WindowAreaController? = null
    private var displayExecutor: Executor? = null
    private var windowAreaSession: WindowAreaSessionPresenter? = null
    private var windowAreaInfo: WindowAreaInfo? = null
    private var capabilityStatus: WindowAreaCapability.Status =
        WindowAreaCapability.Status.WINDOW_AREA_STATUS_UNSUPPORTED

    /// Fallback when WindowAreaController returns no areas (e.g. Motorola Razr): use DisplayManager + Presentation.
    private var presentationDisplay: Display? = null
    private var fallbackPresentation: Presentation? = null

    private val presentOperation = WindowAreaCapability.Operation.OPERATION_PRESENT_ON_AREA
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)

    private fun debugLogLine(line: String) {
        Log.d(LOG_TAG, line)
        try {
            val dir = getExternalFilesDir(null) ?: return
            File(dir, DEBUG_LOG_FILE).appendText("$line\n")
        } catch (_: Exception) {}
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getDualScreenStatus" -> {
                    // #region agent log
                    val m = statusToMap()
                    val line = "{\"hypothesisId\":\"A\",\"location\":\"MainActivity:getDualScreenStatus\",\"message\":\"returning status\",\"data\":{\"status\":\"${m["status"]}\",\"isActive\":${m["isActive"]}}}"
                    debugLogLine(line)
                    // #endregion
                    result.success(statusToMap())
                }
                "toggleDualScreen" -> {
                    toggleDualScreenMode()
                    result.success(statusToMap())
                }
                "getDualScreenDebugLog" -> {
                    try {
                        val dir = getExternalFilesDir(null)
                        val file = dir?.let { File(it, DEBUG_LOG_FILE) }
                        val text = file?.takeIf { it.exists() }?.readText() ?: ""
                        result.success(text)
                    } catch (e: Exception) {
                        result.success("")
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        displayExecutor = ContextCompat.getMainExecutor(this)
        windowAreaController = WindowAreaController.getOrCreate()
        startCapabilityFlow()
    }

    override fun onDestroy() {
        scope.cancel()
        windowAreaSession?.close()
        windowAreaSession = null
        fallbackPresentation?.dismiss()
        fallbackPresentation = null
        presentationDisplay = null
        super.onDestroy()
    }

    /// Returns a secondary display (e.g. cover) when WindowAreaController reports none. Used for Motorola Razr etc.
    private fun getSecondaryDisplay(): Display? {
        val dm = getSystemService(DisplayManager::class.java) ?: return null
        val defaultId = windowManager.defaultDisplay?.displayId ?: Display.DEFAULT_DISPLAY
        val other = dm.getDisplays().filter { it.displayId != defaultId }
        if (other.isEmpty()) return null
        // Prefer smallest display (likely the cover screen).
        return other.minByOrNull { d ->
            val m = android.util.DisplayMetrics()
            d.getRealMetrics(m)
            m.widthPixels * m.heightPixels
        }
    }

    private fun startCapabilityFlow() {
        val controller = windowAreaController ?: return
        val executor = displayExecutor ?: return
        scope.launch(Dispatchers.Main) {
            controller.windowAreaInfos
                .map { infos ->
                    // #region agent log
                    val hasRear = infos.any { it.type == WindowAreaInfo.Type.TYPE_REAR_FACING }
                    debugLogLine("{\"hypothesisId\":\"A,E\",\"location\":\"MainActivity:windowAreaInfos\",\"message\":\"flow infos\",\"data\":{\"count\":${infos.size},\"hasRearFacing\":$hasRear}}")
                    // #endregion
                    infos.firstOrNull { it.type == WindowAreaInfo.Type.TYPE_REAR_FACING }
                }
                .onEach { info -> windowAreaInfo = info }
                .map { info ->
                    info?.getCapability(presentOperation)?.status
                        ?: WindowAreaCapability.Status.WINDOW_AREA_STATUS_UNSUPPORTED
                }
                .distinctUntilChanged()
                .onEach { status ->
                    capabilityStatus = status
                    // #region agent log
                    debugLogLine("{\"hypothesisId\":\"A,E\",\"location\":\"MainActivity:capabilityFlow\",\"message\":\"status emitted\",\"data\":{\"status\":\"$status\",\"hasWindowAreaInfo\":${windowAreaInfo != null}}}")
                    // #endregion
                }
                .collect { }
        }
    }

    private fun statusToMap(): Map<String, Any> {
        val useWindowArea = windowAreaInfo != null
        if (useWindowArea) {
            val statusStr = when (capabilityStatus) {
                WindowAreaCapability.Status.WINDOW_AREA_STATUS_UNSUPPORTED -> "unsupported"
                WindowAreaCapability.Status.WINDOW_AREA_STATUS_UNAVAILABLE -> "unavailable"
                WindowAreaCapability.Status.WINDOW_AREA_STATUS_AVAILABLE -> "available"
                WindowAreaCapability.Status.WINDOW_AREA_STATUS_ACTIVE -> "active"
                else -> "unknown"
            }
            return mapOf(
                "status" to statusStr,
                "isActive" to (windowAreaSession != null),
            )
        }
        // Fallback: no WindowAreaController areas (e.g. Motorola Razr). Use DisplayManager + Presentation.
        val dm = getSystemService(DisplayManager::class.java)
        val displayCount = dm?.getDisplays()?.size ?: 0
        val secondary = getSecondaryDisplay()
        presentationDisplay = secondary
        val fallbackAvailable = secondary != null
        debugLogLine("{\"hypothesisId\":\"fallback\",\"location\":\"MainActivity:statusToMap\",\"message\":\"DisplayManager fallback\",\"data\":{\"displayCount\":$displayCount,\"secondaryDisplay\":${secondary != null}}}")
        val statusStr = if (fallbackAvailable) "available" else "unsupported"
        return mapOf(
            "status" to statusStr,
            "isActive" to (fallbackPresentation != null),
        )
    }

    private fun toggleDualScreenMode() {
        // #region agent log
        debugLogLine("{\"hypothesisId\":\"B\",\"location\":\"MainActivity:toggleDualScreenMode\",\"message\":\"toggle entered\",\"data\":{\"windowAreaInfoNull\":${windowAreaInfo == null},\"controllerNull\":${windowAreaController == null},\"sessionActive\":${windowAreaSession != null},\"fallbackPresentation\":${fallbackPresentation != null}}}")
        // #endregion
        if (windowAreaSession != null) {
            windowAreaSession?.close()
            return
        }
        if (fallbackPresentation != null) {
            fallbackPresentation?.dismiss()
            fallbackPresentation = null
            return
        }
        if (windowAreaInfo != null) {
            val info = windowAreaInfo!!
            val controller = windowAreaController!!
            val executor = displayExecutor!!
            // #region agent log
            debugLogLine("{\"hypothesisId\":\"C\",\"location\":\"MainActivity:toggleDualScreenMode\",\"message\":\"calling presentContentOnWindowArea\"}")
            // #endregion
            controller.presentContentOnWindowArea(
                token = info.token,
                activity = this,
                executor = executor,
                windowAreaPresentationSessionCallback = this,
            )
            return
        }
        // Fallback: show Presentation on secondary display (e.g. Motorola Razr cover).
        val display = presentationDisplay ?: getSecondaryDisplay()
        presentationDisplay = display
        if (display != null) {
            // #region agent log
            debugLogLine("{\"hypothesisId\":\"fallback\",\"location\":\"MainActivity:toggleDualScreenMode\",\"message\":\"showing Presentation on secondary display\"}")
            // #endregion
            val pres = object : Presentation(this, display) {
                override fun onDisplayRemoved() {
                    super.onDisplayRemoved()
                    fallbackPresentation = null
                }
            }
            pres.setOnDismissListener { fallbackPresentation = null }
            pres.setContentView(buildSecondScreenView(pres.context))
            pres.show()
            fallbackPresentation = pres
        }
    }

    override fun onSessionStarted(session: WindowAreaSessionPresenter) {
        // #region agent log
        debugLogLine("{\"hypothesisId\":\"C,D\",\"location\":\"MainActivity:onSessionStarted\",\"message\":\"session started\"}")
        // #endregion
        windowAreaSession = session
        val view = buildSecondScreenView(session.context)
        session.setContentView(view)
        // #region agent log
        debugLogLine("{\"hypothesisId\":\"D\",\"location\":\"MainActivity:onSessionStarted\",\"message\":\"setContentView called\"}")
        // #endregion
        Log.d(LOG_TAG, "Dual-screen session started")
    }

    override fun onSessionEnded(t: Throwable?) {
        if (t != null) Log.e(LOG_TAG, "Dual-screen session ended with error: ${t.message}")
        windowAreaSession = null
        Log.d(LOG_TAG, "Dual-screen session ended")
    }

    override fun onContainerVisibilityChanged(isVisible: Boolean) {
        Log.d(LOG_TAG, "Dual-screen container visible: $isVisible")
    }

    private fun buildSecondScreenView(androidContent: android.content.Context): android.view.View {
        val matchParent = ViewGroup.LayoutParams.MATCH_PARENT
        val wrapContent = ViewGroup.LayoutParams.WRAP_CONTENT
        val layout = LinearLayout(androidContent).apply {
            layoutParams = ViewGroup.LayoutParams(matchParent, matchParent)
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#121212"))
            setPadding(48, 48, 48, 48)
        }
        val title = TextView(androidContent).apply {
            text = "Razr Dice"
            setTextColor(Color.parseColor("#FFC107"))
            textSize = 28f
            setPadding(0, 0, 0, 16)
            layoutParams = LinearLayout.LayoutParams(wrapContent, wrapContent).apply {
                gravity = Gravity.CENTER_HORIZONTAL
            }
        }
        val subtitle = TextView(androidContent).apply {
            text = "Cover display — roll from the main screen"
            setTextColor(Color.parseColor("#B0B0B0"))
            textSize = 16f
            layoutParams = LinearLayout.LayoutParams(wrapContent, wrapContent).apply {
                gravity = Gravity.CENTER_HORIZONTAL
            }
        }
        layout.addView(title)
        layout.addView(subtitle)
        return layout
    }
}
