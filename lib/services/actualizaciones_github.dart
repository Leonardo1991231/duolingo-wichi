import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'actualizaciones_http.dart';

const codigoInstalado = int.fromEnvironment('WICHI_BUILD_NUMBER');
const descargaAndroid =
    'https://github.com/Leonardo1991231/duolingo-wichi/releases/download/android-latest/app-release.apk';
const _lanzamiento =
    'https://api.github.com/repos/Leonardo1991231/duolingo-wichi/releases/tags/android-latest';

int? codigoDelLanzamiento(String cuerpo) {
  final coincidencia = RegExp(r'<!-- wichi-android-version-code:(\d+) -->')
      .firstMatch(cuerpo);
  final codigo = int.tryParse(coincidencia?.group(1) ?? '');
  return codigo != null && codigo > 0 ? codigo : null;
}

Future<int?> buscarActualizacion() async {
  if (kIsWeb ||
      defaultTargetPlatform != TargetPlatform.android ||
      codigoInstalado <= 0)
    return null;
  try {
    final preferencias = await SharedPreferences.getInstance();
    final ahora = DateTime.now().millisecondsSinceEpoch;
    final ultima = preferencias.getInt('actualizacion_ultima_consulta') ?? 0;
    int? codigo = preferencias.getInt('actualizacion_codigo_remoto');
    if (ultima <= 0 ||
        ahora < ultima ||
        ahora - ultima >= const Duration(hours: 6).inMilliseconds) {
      final cuerpo = await obtenerLanzamiento(_lanzamiento);
      final encontrado = cuerpo == null ? null : codigoDelLanzamiento(cuerpo);
      if (encontrado == null) return null;
      codigo = encontrado;
      await preferencias.setInt('actualizacion_codigo_remoto', codigo);
      await preferencias.setInt('actualizacion_ultima_consulta', ahora);
    }
    if (codigo == null || codigo <= codigoInstalado) return null;
    final mostrado = preferencias.getInt('actualizacion_codigo_mostrado');
    final fecha = preferencias.getInt('actualizacion_fecha_aviso') ?? 0;
    if (mostrado == codigo &&
        ahora >= fecha &&
        ahora - fecha < const Duration(hours: 24).inMilliseconds)
      return null;
    await preferencias.setInt('actualizacion_codigo_mostrado', codigo);
    await preferencias.setInt('actualizacion_fecha_aviso', ahora);
    return codigo;
  } catch (_) {
    // Sin conexión o con GitHub no disponible, la app sigue funcionando.
    return null;
  }
}
