// lib/services/alerta_service.dart

import '../main.dart';
import '../models/alerta.dart';

class AlertaService {
  // Obtener todas las alertas ordenadas por fecha
  Future<List<Alerta>> obtenerAlertas({int limite = 50}) async {
    final response = await supabase
        .from('alertas')
        .select()
        .order('created_at', ascending: false)
        .limit(limite);

    return (response as List).map((a) => Alerta.fromMap(a)).toList();
  }

  // Marcar una alerta como leída
  Future<void> marcarLeida(String alertaId) async {
    await supabase
        .from('alertas')
        .update({'leida': true})
        .eq('id', alertaId);
  }

  // Stream de alertas no leídas (para badge en tiempo real)
  Stream<List<Alerta>> streamAlertasNoLeidas() {
    return supabase
        .from('alertas')
        .stream(primaryKey: ['id'])
        .eq('leida', false)
        .map((rows) => rows.map((a) => Alerta.fromMap(a)).toList());
  }
}