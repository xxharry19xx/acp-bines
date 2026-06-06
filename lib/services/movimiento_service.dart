// lib/services/movimiento_service.dart

import '../main.dart';
import '../models/movimiento.dart';

class MovimientoService {
  // Registrar envío campo → packing
  Future<String> registrarEnvioCampoPacking({
    required String sectorId,
    required String modulo,
    required String placa,
    required String tipoBines,
    required int cantidad,
    required String trabajadorId,
  }) async {
    final response = await supabase.rpc('registrar_envio_campo_packing', params: {
      'p_sector_id':     sectorId,
      'p_modulo':        modulo,
      'p_placa':         placa,
      'p_tipo_bines':    tipoBines,
      'p_cantidad':      cantidad,
      'p_trabajador_id': trabajadorId,
    });
    return response as String;
  }

  // Registrar envío packing → campo
  Future<String> registrarEnvioPackingCampo({
    required String sectorId,
    required String modulo,
    required String placa,
    required int cantidad,
    required String trabajadorId,
  }) async {
    final response = await supabase.rpc('registrar_envio_packing_campo', params: {
      'p_sector_id':     sectorId,
      'p_modulo':        modulo,
      'p_placa':         placa,
      'p_cantidad':      cantidad,
      'p_trabajador_id': trabajadorId,
    });
    return response as String;
  }

  // Marcar movimiento como recibido
  Future<void> marcarRecibido(String movimientoId) async {
    await supabase.rpc('marcar_movimiento_recibido', params: {
      'p_movimiento_id': movimientoId,
    });
  }

  // Historial del día para un sector (Auxiliar Campo)
  // Trae TODOS los movimientos del sector: enviados y recibidos
  Future<List<Movimiento>> historialHoy(String sectorId) async {
    final hoy    = DateTime.now();
    final inicio = DateTime(hoy.year, hoy.month, hoy.day).toIso8601String();

    final response = await supabase
        .from('movimientos')
        .select()
        .eq('sector_id', sectorId)
        .gte('created_at', inicio)
        .order('created_at', ascending: false);

    return (response as List).map((m) => Movimiento.fromMap(m)).toList();
  }

  // Historial del día para packing
  // Trae TODOS los movimientos del día (campo→packing y packing→campo)
  Future<List<Movimiento>> historialPackingHoy() async {
    final hoy    = DateTime.now();
    final inicio = DateTime(hoy.year, hoy.month, hoy.day).toIso8601String();

    final response = await supabase
        .from('movimientos')
        .select()
        .gte('created_at', inicio)
        .order('created_at', ascending: false);

    return (response as List).map((m) => Movimiento.fromMap(m)).toList();
  }

  // Stream de movimientos packing→campo en tránsito hacia un sector
  // (para el banner del Auxiliar de Campo)
  Stream<List<Movimiento>> streamMovimientosEnTransito(String sectorId) {
    return supabase
        .from('movimientos')
        .stream(primaryKey: ['id'])
        .eq('sector_id', sectorId)
        .map((rows) => rows
            .map((m) => Movimiento.fromMap(m))
            .where((m) =>
                m.tipo == TipoMovimiento.envioPackingCampo &&
                m.estado == EstadoMovimiento.enTransito)
            .toList());
  }
}