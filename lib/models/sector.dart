// lib/models/sector.dart

class Sector {
  final String id;
  final String nombre;
  final String codigo;
  final String? ubicacion;
  final int umbralMinimoVacios;
  final int umbralExportables;
  final bool activo;

  const Sector({
    required this.id,
    required this.nombre,
    required this.codigo,
    this.ubicacion,
    this.umbralMinimoVacios = 20,
    this.umbralExportables = 40,
    this.activo = true,
  });

  factory Sector.fromMap(Map<String, dynamic> map) {
    return Sector(
      id:                 map['id'] as String,
      nombre:             map['nombre'] as String,
      codigo:             map['codigo'] as String,
      ubicacion:          map['ubicacion'] as String?,
      umbralMinimoVacios: map['umbral_minimo_vacios'] as int? ?? 20,
      umbralExportables:  map['umbral_exportables'] as int? ?? 40,
      activo:             map['activo'] as bool? ?? true,
    );
  }
}