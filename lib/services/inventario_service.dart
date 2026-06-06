// lib/services/inventario_service.dart

import '../main.dart';
import '../models/inventario.dart';
import '../models/sector.dart';

class InventarioService {
  // Obtener inventario de un sector
  Future<Inventario?> obtenerInventario(String sectorId) async {
    final response = await supabase
        .from('inventario')
        .select()
        .eq('sector_id', sectorId)
        .maybeSingle();

    if (response == null) return null;
    return Inventario.fromMap(response);
  }

  // Stream en tiempo real del inventario de un sector
  Stream<Inventario> streamInventario(String sectorId) {
    return supabase
        .from('inventario')
        .stream(primaryKey: ['id'])
        .eq('sector_id', sectorId)
        .map((rows) {
          if (rows.isEmpty) throw Exception('Sin inventario para sector $sectorId');
          return Inventario.fromMap(rows.first);
        });
  }

  // Obtener todos los sectores activos
  Future<List<Sector>> obtenerSectores() async {
    final response = await supabase
        .from('sectores')
        .select()
        .eq('activo', true)
        .order('codigo');

    return (response as List).map((s) => Sector.fromMap(s)).toList();
  }
}