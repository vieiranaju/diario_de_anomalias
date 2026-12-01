package br.edu.diario.diario_de_anomalias

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.Intent
import android.content.pm.PackageManager
import android.location.LocationManager
import android.net.Uri
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.Settings
import androidx.core.content.FileProvider
import androidx.core.location.LocationManagerCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val camera = 101
    private val localizacao = 102
    private val captura = 103
    private var respostaCamera: MethodChannel.Result? = null
    private var respostaLocal: MethodChannel.Result? = null
    private var fotoTemporaria: File? = null
    private var buscaLocal: CancellationSignal? = null
    private val handler = Handler(Looper.getMainLooper())
    private val tempoLimite = Runnable {
        buscaLocal?.cancel()
        encerrarLocal("Tempo de busca esgotado. Tente novamente em local aberto.")
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "diario/recursos")
            .setMethodCallHandler { chamada, resposta ->
                when (chamada.method) {
                    "tirarFoto" -> iniciarCamera(resposta)
                    "buscarLocalizacao" -> iniciarLocal(resposta)
                    "guardarFoto" -> guardarFoto(chamada.arguments as String, resposta)
                    "configuracoes" -> abrirConfiguracoes(resposta)
                    else -> resposta.notImplemented()
                }
            }
    }

    private fun temPermissao(permissao: String) =
        checkSelfPermission(permissao) == PackageManager.PERMISSION_GRANTED

    private fun iniciarCamera(resposta: MethodChannel.Result) {
        respostaCamera = resposta
        if (temPermissao(Manifest.permission.CAMERA)) abrirCamera()
        else requestPermissions(arrayOf(Manifest.permission.CAMERA), camera)
    }

    private fun abrirCamera() {
        try {
            val pasta = File(cacheDir, "capturas").apply { mkdirs() }
            val arquivo = File.createTempFile("ocorrencia_", ".jpg", pasta)
            fotoTemporaria = arquivo
            val uri = FileProvider.getUriForFile(this, "$packageName.fotos", arquivo)
            val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE).apply {
                putExtra(MediaStore.EXTRA_OUTPUT, uri)
                clipData = ClipData.newRawUri("Foto da ocorrência", uri)
                addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivityForResult(intent, captura)
        } catch (erro: Exception) {
            fotoTemporaria?.delete()
            fotoTemporaria = null
            respostaCamera?.error("camera", "Não foi possível abrir a câmera.", null)
            respostaCamera = null
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != captura) return

        val foto = fotoTemporaria
        if (resultCode == RESULT_OK && foto != null && foto.length() > 0) {
            respostaCamera?.success(foto.absolutePath)
        } else {
            foto?.delete()
            if (resultCode == RESULT_OK) {
                respostaCamera?.error("foto_vazia", "A câmera não devolveu uma foto.", null)
            } else {
                respostaCamera?.success(null)
            }
        }
        fotoTemporaria = null
        respostaCamera = null
    }

    private fun guardarFoto(caminho: String, resposta: MethodChannel.Result) {
        try {
            val original = File(caminho)
            val pasta = File(filesDir, "evidencias").apply { mkdirs() }
            val destino = original.copyTo(File(pasta, original.name), overwrite = true)
            resposta.success(destino.absolutePath)
        } catch (erro: Exception) {
            resposta.error("salvar_foto", "Não foi possível guardar a foto.", null)
        }
    }

    private fun iniciarLocal(resposta: MethodChannel.Result) {
        respostaLocal = resposta
        if (temPermissao(Manifest.permission.ACCESS_COARSE_LOCATION)) buscarLocal()
        else requestPermissions(
            arrayOf(
                Manifest.permission.ACCESS_FINE_LOCATION,
                Manifest.permission.ACCESS_COARSE_LOCATION
            ),
            localizacao
        )
    }

    private fun buscarLocal() {
        val gerenciador = getSystemService(LocationManager::class.java)
        val ativos = gerenciador.getProviders(true)
        val precisa = temPermissao(Manifest.permission.ACCESS_FINE_LOCATION)
        val provedor = when {
            precisa && LocationManager.GPS_PROVIDER in ativos -> LocationManager.GPS_PROVIDER
            LocationManager.NETWORK_PROVIDER in ativos -> LocationManager.NETWORK_PROVIDER
            "fused" in ativos -> "fused"
            else -> null
        }
        if (provedor == null) {
            encerrarLocal("Localização indisponível. Ligue a localização nos ajustes do Android.")
            return
        }

        val sinal = CancellationSignal()
        buscaLocal = sinal
        handler.postDelayed(tempoLimite, 15000)
        try {
            LocationManagerCompat.getCurrentLocation(
                gerenciador, provedor, sinal, { handler.post(it) }
            ) { local ->
                if (buscaLocal != sinal) return@getCurrentLocation
                if (local == null) {
                    encerrarLocal("Não foi possível encontrar a localização. Tente novamente.")
                } else {
                    respostaLocal?.success(mapOf(
                        "latitude" to local.latitude,
                        "longitude" to local.longitude
                    ))
                    limparBusca()
                }
            }
        } catch (erro: Exception) {
            encerrarLocal("Não foi possível buscar a localização.")
        }
    }

    private fun encerrarLocal(mensagem: String) {
        respostaLocal?.error("localizacao", mensagem, null)
        limparBusca()
    }

    private fun limparBusca() {
        handler.removeCallbacks(tempoLimite)
        respostaLocal = null
        buscaLocal = null
    }

    override fun onRequestPermissionsResult(
        requestCode: Int, permissions: Array<out String>, grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        when (requestCode) {
            camera -> if (temPermissao(Manifest.permission.CAMERA)) abrirCamera() else {
                respostaCamera?.error("permissao", "Sem permissão de câmera. Você pode salvar sem foto.", null)
                respostaCamera = null
            }
            localizacao -> if (temPermissao(Manifest.permission.ACCESS_COARSE_LOCATION)) buscarLocal()
            else encerrarLocal("Sem permissão de localização. Você pode salvar sem coordenadas.")
        }
    }

    private fun abrirConfiguracoes(resposta: MethodChannel.Result) {
        try {
            startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")))
            resposta.success(null)
        } catch (erro: ActivityNotFoundException) {
            resposta.error("ajustes", "Não foi possível abrir os ajustes.", null)
        }
    }

    override fun onDestroy() {
        buscaLocal?.cancel()
        limparBusca()
        super.onDestroy()
    }
}
