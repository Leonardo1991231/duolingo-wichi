import 'package:flutter/material.dart';

import '../quiz_data.dart';
import '../services/experiencia_app.dart';
import 'pantalla_diccionario.dart';
import 'pantalla_ejercicio.dart';
import 'pantalla_juego_infantil.dart';
import 'pantalla_perfil.dart';

class PantallaInicioConfigurada extends StatelessWidget {
  final ValueChanged<String> abrir;
  const PantallaInicioConfigurada({super.key, required this.abrir});

  @override
  Widget build(BuildContext context) {
    final config = ExperienciaApp.instancia;
    final datos = config.datos ?? {};
    final logo = (datos['logo'] ?? '').toString();
    return Scaffold(
      appBar: AppBar(
        title: Text((datos['nombreApp'] ?? 'Wichí Fácil').toString()),
        actions: [
          IconButton(
            tooltip: 'Perfil',
            icon: const Icon(Icons.account_circle),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const PantallaPerfil()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (logo.startsWith('https://'))
            Image.network(
              logo,
              height: 120,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          Text(
            (datos['inicioTexto'] ?? 'Explorá Wichí Fácil').toString(),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 18),
          for (final menu in config.menus)
            if (menu['destino'] != 'inicio' && menu['accesoInicio'] != false)
              Card(
                child: ListTile(
                  leading: Icon(ExperienciaApp.icono(menu['icono'])),
                  title: Text(menu['nombre'].toString()),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => abrir(menu['destino'].toString()),
                ),
              ),
        ],
      ),
    );
  }
}

class PantallaProgresoConfigurado extends StatelessWidget {
  const PantallaProgresoConfigurado({super.key});

  @override
  Widget build(BuildContext context) {
    final lecciones = ExperienciaApp.instancia.lecciones;
    String clave(Map<String, dynamic> l) =>
        (l['progreso'] ?? l['nombre']).toString();
    final completas = lecciones
        .where((l) => PerfilUsuario.leccionCompletada(clave(l)))
        .length;
    return Scaffold(
      appBar: AppBar(title: const Text('Tu progreso')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('$completas de ${lecciones.length} misiones completadas'),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: lecciones.isEmpty ? 0 : completas / lecciones.length,
          ),
          const SizedBox(height: 16),
          for (final l in lecciones)
            ListTile(
              leading: Icon(
                PerfilUsuario.leccionCompletada(clave(l))
                    ? Icons.check_circle
                    : Icons.menu_book,
              ),
              title: Text(l['nombre'].toString()),
            ),
        ],
      ),
    );
  }
}

class PantallaLeccionesConfiguradas extends StatelessWidget {
  const PantallaLeccionesConfiguradas({super.key});

  @override
  Widget build(BuildContext context) {
    final lecciones = ExperienciaApp.instancia.lecciones;
    return Scaffold(
      appBar: AppBar(title: const Text('Aprendé paso a paso')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final leccion in lecciones)
            _ActividadTarjeta(
              datos: leccion,
              alAbrir: () => abrirPreguntas(context, leccion),
            ),
          ListTile(
            leading: const Icon(Icons.menu_book),
            title: const Text('Diccionario comunitario'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PantallaDiccionario(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

void abrirPreguntas(BuildContext context, Map<String, dynamic> datos) {
  final preguntas = ExperienciaApp.preguntasDe(datos['preguntas']);
  if (preguntas.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Esta actividad todavía no tiene preguntas.'),
      ),
    );
    return;
  }
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PantallaEjercicio(
        preguntas: preguntas,
        nombreModulo: (datos['progreso'] ?? datos['nombre']).toString(),
      ),
    ),
  );
}

class ActividadesConfiguradas extends StatelessWidget {
  const ActividadesConfiguradas({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Juegos')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final juego in ExperienciaApp.instancia.juegos)
          _ActividadTarjeta(
            datos: juego,
            alAbrir: () => _jugar(context, juego),
          ),
      ],
    ),
  );

  void _jugar(BuildContext context, Map<String, dynamic> juego) {
    if (juego['tipo'] != 'memoria') {
      abrirPreguntas(context, juego);
      return;
    }
    final raw = juego['parejas'];
    final parejas = <(String, String)>[
      if (raw is List)
        for (final par in raw)
          if (par is List && par.length == 2)
            (par[0].toString(), par[1].toString()),
    ];
    if (parejas.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PantallaJuegoInfantil(parejas: parejas),
      ),
    );
  }
}

class _ActividadTarjeta extends StatelessWidget {
  final Map<String, dynamic> datos;
  final VoidCallback alAbrir;
  const _ActividadTarjeta({required this.datos, required this.alAbrir});

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: const Icon(Icons.play_circle_outline),
      title: Text((datos['nombre'] ?? '').toString()),
      subtitle: Text((datos['descripcion'] ?? '').toString()),
      trailing: const Icon(Icons.chevron_right),
      onTap: alAbrir,
    ),
  );
}

class PantallaPaginaConfigurada extends StatelessWidget {
  final String id;
  const PantallaPaginaConfigurada({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    final pagina = ExperienciaApp.instancia.paginas.firstWhere(
      (p) => p['id'] == id,
      orElse: () => <String, dynamic>{},
    );
    final imagen = (pagina['imagen'] ?? '').toString();
    return Scaffold(
      appBar: AppBar(title: Text((pagina['nombre'] ?? '').toString())),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (imagen.startsWith('https://'))
            Image.network(
              imagen,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          Text((pagina['texto'] ?? '').toString()),
        ],
      ),
    );
  }
}
