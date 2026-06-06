// lib/models/trabajador.dart

enum RolTrabajador { admin, auxiliarCampo, auxiliarPacking }

class Trabajador {
  final String id;
  final String nombre;
  final String dni;
  final RolTrabajador rol;
  final String? sectorId;
  final String? modulo;
  final bool activo;

  const Trabajador({
    required this.id,
    required this.nombre,
    required this.dni,
    required this.rol,
    this.sectorId,
    this.modulo,
    this.activo = true,
  });

  factory Trabajador.fromMap(Map<String, dynamic> map) {
    return Trabajador(
      id:       map['id'] as String,
      nombre:   map['nombre'] as String,
      dni:      map['dni'] as String,
      rol:      _rolFromString(map['rol'] as String),
      sectorId: map['sector_id'] as String?,
      modulo:   map['modulo'] as String?,
      activo:   map['activo'] as bool? ?? true,
    );
  }

  static RolTrabajador _rolFromString(String rol) {
    switch (rol) {
      case 'admin':             return RolTrabajador.admin;
      case 'auxiliar_campo':    return RolTrabajador.auxiliarCampo;
      case 'auxiliar_packing':  return RolTrabajador.auxiliarPacking;
      default: throw Exception('Rol desconocido: $rol');
    }
  }
}