package com.example.lineupiq

import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity

/**
 * Mientras la app no está en primer plano, Android no puede guardar una imagen
 * de su pantalla: la vista previa de "apps recientes" sale en blanco y nadie ve
 * las estadísticas ahí. En primer plano la marca se quita, así que las capturas
 * de pantalla normales (por ejemplo, para compartir un box score) siguen
 * funcionando.
 */
class MainActivity : FlutterActivity() {
    override fun onPause() {
        window.setFlags(
            WindowManager.LayoutParams.FLAG_SECURE,
            WindowManager.LayoutParams.FLAG_SECURE,
        )
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }
}
