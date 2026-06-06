// lib/models/inventario.dart

class Inventario {
  final String id;
  final String sectorId;
  final int totalBinesPacking;
  final int exportables;
  final int descarte;
  final int deshidratado;
  final int binesVacios;
  final int binesVaciosDisponibles;
  final DateTime updatedAt;

  const Inventario({
    required this.id,
    required this.sectorId,
    required this.totalBinesPacking,
    required this.exportables,
    required this.descarte,
    required this.deshidratado,
    required this.binesVacios,
    required this.binesVaciosDisponibles,
    required this.updatedAt,
  });

  factory Inventario.fromMap(Map<String, dynamic> map) {
    return Inventario(
      id:                     map['id'] as String,
      sectorId:               map['sector_id'] as String,
      totalBinesPacking:      map['total_bines_packing'] as int? ?? 0,
      exportables:            map['exportables'] as int? ?? 0,
      descarte:               map['descarte'] as int? ?? 0,
      deshidratado:           map['deshidratado'] as int? ?? 0,
      binesVacios:            map['bines_vacios'] as int? ?? 0,
      binesVaciosDisponibles: map['bines_vacios_disponibles'] as int? ?? 0,
      updatedAt:              DateTime.parse(map['updated_at'] as String),
    );
  }
}