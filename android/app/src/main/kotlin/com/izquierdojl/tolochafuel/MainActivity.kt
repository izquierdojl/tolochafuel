package com.izquierdojl.tolochafuel

import android.content.Intent
import android.net.Uri
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val canalActualizacion = "com.izquierdojl.tolochafuel/actualizacion"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, canalActualizacion)
            .setMethodCallHandler { llamada, resultado ->
                when (llamada.method) {
                    "puedeInstalar" -> resultado.success(packageManager.canRequestPackageInstalls())
                    "pedirPermisoInstalacion" -> {
                        pedirPermisoInstalacion()
                        resultado.success(true)
                    }
                    "abrirInstalador" -> abrirInstalador(llamada, resultado)
                    else -> resultado.notImplemented()
                }
            }
    }

    private fun pedirPermisoInstalacion() {
        try {
            startActivity(
                Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:$packageName")
                )
            )
        } catch (_: Exception) {
            startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES))
        }
    }

    private fun abrirInstalador(llamada: MethodCall, resultado: MethodChannel.Result) {
        val ruta = llamada.argument<String>("ruta")
        if (ruta.isNullOrBlank()) {
            resultado.error("sin_archivo", "No se indicó el archivo a instalar.", null)
            return
        }
        val archivo = File(ruta)
        if (!archivo.exists()) {
            resultado.error("sin_archivo", "El archivo a instalar no existe.", null)
            return
        }
        try {
            val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", archivo)
            val intencion = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intencion)
            resultado.success(true)
        } catch (e: Exception) {
            resultado.error(
                "instalador",
                e.message ?: "No se pudo abrir el instalador.",
                null
            )
        }
    }
}
