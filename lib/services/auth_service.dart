// lib/services/auth_service.dart

import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart';
import '../models/trabajador.dart';
import 'notificacion_service.dart';

class AuthService {
  static const _keyTrabajadorId = 'trabajador_id';
  static const _keyNombre       = 'trabajador_nombre';
  static const _keyRol          = 'trabajador_rol';
  static const _keySectorId     = 'trabajador_sector_id';
  static const _keyModulo       = 'trabajador_modulo';

  // Login por DNI
  Future<Trabajador?> loginConDni(String dni) async {
    if (dni.length != 8) return null;

    final response = await supabase
        .from('trabajadores')
        .select()
        .eq('dni', dni)
        .eq('activo', true)
        .maybeSingle();

    if (response == null) return null;

    final trabajador = Trabajador.fromMap(response);
    await _guardarSesion(trabajador);

    // Guardar token FCM en Supabase
    final token = await NotificacionService.obtenerToken();
    if (token != null) {
      await actualizarFcmToken(trabajador.id, token);
    }

    // Escuchar renovación del token
    NotificacionService.escucharRenovacionToken((nuevoToken) {
      actualizarFcmToken(trabajador.id, nuevoToken);
    });

    return trabajador;
  }

  // Guardar sesión localmente
  Future<void> _guardarSesion(Trabajador t) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyTrabajadorId, t.id);
    await prefs.setString(_keyNombre, t.nombre);
    await prefs.setString(_keyRol, t.rol.name);
    if (t.sectorId != null) await prefs.setString(_keySectorId, t.sectorId!);
    if (t.modulo != null)   await prefs.setString(_keyModulo, t.modulo!);
  }

  // Recuperar sesión guardada al abrir la app
    Future<Trabajador?> sesionActual() async {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString(_keyTrabajadorId);
      if (id == null) return null;

      final response = await supabase
          .from('trabajadores')
          .select()
          .eq('id', id)
          .eq('activo', true)
          .maybeSingle();

      if (response == null) {
        await cerrarSesion();
        return null;
      }

      final trabajador = Trabajador.fromMap(response);

      // Si es auxiliar de campo, siempre pedir sector al inicio
      // No restaurar sesión directamente al panel
      if (trabajador.rol == RolTrabajador.auxiliarCampo) {
        return null;
      }

      return trabajador;
    }

  // Cerrar sesión
  Future<void> cerrarSesion() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  // Actualizar token FCM en Supabase
  Future<void> actualizarFcmToken(String trabajadorId, String token) async {
    await supabase
        .from('trabajadores')
        .update({'fcm_token': token})
        .eq('id', trabajadorId);
  }
}