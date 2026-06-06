// lib/main.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'firebase_options.dart';
import 'supabase_config.dart';
import 'core/theme.dart';
import 'screens/login_screen.dart';
import 'services/notificacion_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializar Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Inicializar Supabase
  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );

  // Inicializar notificaciones FCM
  await NotificacionService.inicializar();

  // Inicializar locale español para fechas
  await initializeDateFormatting('es', null);

  runApp(const ACPBinesApp());
}

// Acceso global al cliente de Supabase
final supabase = Supabase.instance.client;

class ACPBinesApp extends StatelessWidget {
  const ACPBinesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ACP Bines',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const LoginScreen(),
    );
  }
}