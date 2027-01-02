import 'dart:convert';
import 'dart:io';

Future<String?> obtenerLanzamiento(String url) async {
  final cliente = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    return await (() async {
      final solicitud = await cliente.getUrl(Uri.parse(url));
      solicitud.headers.set(
        HttpHeaders.acceptHeader,
        'application/vnd.github+json',
      );
      final respuesta = await solicitud.close();
      if (respuesta.statusCode != HttpStatus.ok) return null;
      final datos = <int>[];
      await for (final parte in respuesta) {
        if (datos.length + parte.length > 262144) return null;
        datos.addAll(parte);
      }
      final json = jsonDecode(utf8.decode(datos));
      if (json is! Map<String, dynamic> || json['draft'] == true) return null;
      final cuerpo = json['body'];
      return cuerpo is String ? cuerpo : null;
    })().timeout(const Duration(seconds: 12));
  } finally {
    cliente.close(force: true);
  }
}
