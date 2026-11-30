package br.com.voleiin

import android.Manifest
import android.app.NotificationManager
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    // Estado da permissão de notificações (docs/ui/telas.md, 10.4 e 10.6;
    // research R13 de specs/012-notificacoes-etapa-a). O pedido em si é do
    // firebase_messaging; daqui vem só o que o plugin não diz: se houve
    // recusa e se o pedido ainda aparece.
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "br.com.voleiin/notifications")
            .setMethodCallHandler { call, result ->
                if (call.method != "state") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val sdk = Build.VERSION.SDK_INT
                val askable = sdk >= Build.VERSION_CODES.TIRAMISU
                val manager = getSystemService(NotificationManager::class.java)
                result.success(
                    mapOf(
                        "sdk" to sdk,
                        "enabled" to manager.areNotificationsEnabled(),
                        "granted" to (!askable ||
                            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                            PackageManager.PERMISSION_GRANTED),
                        "rationale" to (askable &&
                            shouldShowRequestPermissionRationale(Manifest.permission.POST_NOTIFICATIONS)),
                    ),
                )
            }
    }
}
