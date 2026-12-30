/// Compara una respuesta con las alternativas separadas por una barra.
bool respuestaAceptada(String respuesta, String esperada) {
  String normalizar(String texto) => texto
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9áéíóúüñ]+'), ' ')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');

  final valor = normalizar(respuesta);
  if (valor.isEmpty) return false;
  String compactar(String texto) =>
      texto.toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');
  if (compactar(respuesta) == compactar(esperada)) return true;
  return esperada.split('/').any((opcion) => normalizar(opcion) == valor);
}
