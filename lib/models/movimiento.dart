// lib/models/movimiento.dart

enum TipoMovimiento { envioCampoPacking, envioPackingCampo }
enum EstadoMovimiento { enTransito, recibido }

class Movimiento {
  final String id;
  final TipoMovimiento tipo;
  final String sectorId;
  final String? modulo;
  final String placaTrailer;
  final String? tipoBines;
  final int cantidad;
  final String trabajadorId;
  final EstadoMovimiento estado;
  final DateTime createdAt;
  final DateTime? recibidoAt;

  const Movimiento({
    required this.id,
    required this.tipo,
    required this.sectorId,
    this.modulo,
    required this.placaTrailer,
    this.tipoBines,
    required this.cantidad,
    required this.trabajadorId,
    required this.estado,
    required this.createdAt,
    this.recibidoAt,
  });

  factory Movimiento.fromMap(Map<String, dynamic> map) {
    return Movimiento(
      id:           map['id'] as String,
      tipo:         map['tipo'] == 'envio_campo_packing'
                      ? TipoMovimiento.envioCampoPacking
                      : TipoMovimiento.envioPackingCampo,
      sectorId:     map['sector_id'] as String,
      modulo:       map['modulo'] as String?,
      placaTrailer: map['placa_trailer'] as String,
      tipoBines:    map['tipo_bines'] as String?,
      cantidad:     map['cantidad'] as int,
      trabajadorId: map['trabajador_id'] as String,
      estado:       map['estado'] == 'recibido'
                      ? EstadoMovimiento.recibido
                      : EstadoMovimiento.enTransito,
      createdAt:    DateTime.parse(map['created_at'] as String),
      recibidoAt:   map['recibido_at'] != null
                      ? DateTime.parse(map['recibido_at'] as String)
                      : null,
    );
  }
}