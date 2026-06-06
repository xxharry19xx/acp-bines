// lib/models/alerta.dart

enum TipoAlerta { vaciosEscasos, exportablesListos }

class Alerta {
  final String id;
  final String sectorId;
  final TipoAlerta tipo;
  final String mensaje;
  final bool leida;
  final int? valorActual;
  final int? valorUmbral;
  final DateTime createdAt;

  const Alerta({
    required this.id,
    required this.sectorId,
    required this.tipo,
    required this.mensaje,
    required this.leida,
    this.valorActual,
    this.valorUmbral,
    required this.createdAt,
  });

  factory Alerta.fromMap(Map<String, dynamic> map) {
    return Alerta(
      id:          map['id'] as String,
      sectorId:    map['sector_id'] as String,
      tipo:        map['tipo'] == 'vacios_escasos'
                     ? TipoAlerta.vaciosEscasos
                     : TipoAlerta.exportablesListos,
      mensaje:     map['mensaje'] as String,
      leida:       map['leida'] as bool? ?? false,
      valorActual: map['valor_actual'] as int?,
      valorUmbral: map['valor_umbral'] as int?,
      createdAt:   DateTime.parse(map['created_at'] as String),
    );
  }
}