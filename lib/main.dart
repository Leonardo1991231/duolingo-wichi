import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'quiz_data.dart';
import 'services/experiencia_app.dart';
import 'screens/pantalla_bienvenida.dart';
import 'widgets/zorro_asistente.dart';
import 'widgets/aviso_actualizacion.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final usuario = FirebaseAuth.instance.currentUser;
  await PerfilUsuario.cargarProgreso(userId: usuario?.uid);
  if (usuario != null) {
    try {
      await PerfilUsuario.sincronizarCuenta(usuario);
    } catch (error) {
      debugPrint('No se pudo sincronizar el progreso con Firebase: $error');
    }
  }
  ExperienciaApp.instancia.escuchar();
  runApp(const WichiFacilApp());
}

class WichiFacilApp extends StatelessWidget {
  const WichiFacilApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ExperienciaApp.instancia,
      builder: (context, _) => MaterialApp(
        navigatorKey: zorroNavigatorKey,
        debugShowCheckedModeBanner: false,
        title: (ExperienciaApp.instancia.datos?['nombreApp'] ?? 'Wichí Fácil')
            .toString(),
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: ExperienciaApp.instancia.acento,
            brightness: Brightness.dark,
          ),
          scaffoldBackgroundColor: const Color(0xFF071B30),
          useMaterial3: true,
        ),
        home: AvisoAlIniciar(
          navegador: zorroNavigatorKey,
          child: const PantallaBienvenida(),
        ),
      ),
    );
  }
}
