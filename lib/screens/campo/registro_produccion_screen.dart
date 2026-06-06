// lib/screens/campo/registro_produccion_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../core/theme.dart';
import '../../models/trabajador.dart';
import '../../main.dart';

class RegistroProduccionScreen extends StatefulWidget {
  final Trabajador trabajador;
  final bool esAdmin;
  final String? sectorIdAdmin;   // solo si es admin editando un sector

  const RegistroProduccionScreen({
    super.key,
    required this.trabajador,
    this.esAdmin = false,
    this.sectorIdAdmin,
  });

  @override
  State<RegistroProduccionScreen> createState() => _RegistroProduccionScreenState();
}

class _RegistroProduccionScreenState extends State<RegistroProduccionScreen> {
  final _expoCtrl  = TextEditingController(text: '0');
  final _descCtrl  = TextEditingController(text: '0');
  final _deshiCtrl = TextEditingController(text: '0');
  final _obsCtrl   = TextEditingController();

  List<Map<String, dynamic>> _historial = [];
  Map<String, dynamic>? _inventarioActual;
  bool _guardando  = false;
  bool _cargando   = true;

  String get _sectorId =>
      widget.esAdmin && widget.sectorIdAdmin != null
          ? widget.sectorIdAdmin!
          : widget.trabajador.sectorId ?? '';

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  @override
  void dispose() {
    _expoCtrl.dispose();
    _descCtrl.dispose();
    _deshiCtrl.dispose();
    _obsCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarDatos() async {
    setState(() => _cargando = true);
    try {
      // Inventario actual
      final inv = await supabase
          .from('inventario')
          .select()
          .eq('sector_id', _sectorId)
          .maybeSingle();

      // Historial del día
      final hoy    = DateTime.now();
      final inicio = DateTime(hoy.year, hoy.month, hoy.day).toIso8601String();

      final hist = await supabase
          .from('registro_produccion')
          .select('*, trabajadores(nombre)')
          .eq('sector_id', _sectorId)
          .gte('created_at', inicio)
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          _inventarioActual = inv;
          _historial        = List<Map<String, dynamic>>.from(hist);
          _cargando         = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _cargando = false);
    }
  }

  int get _expoVal  => int.tryParse(_expoCtrl.text)  ?? 0;
  int get _descVal  => int.tryParse(_descCtrl.text)  ?? 0;
  int get _deshiVal => int.tryParse(_deshiCtrl.text) ?? 0;
  int get _totalNuevo => _expoVal + _descVal + _deshiVal;

  int get _vaciosActuales =>
      (_inventarioActual?['bines_vacios_disponibles'] as int?) ?? 0;

  int get _vaciosTras => _vaciosActuales - _totalNuevo;

  bool get _puedeGuardar =>
      _totalNuevo > 0 &&
      _vaciosTras >= 0 &&
      !_guardando;

  Future<void> _guardar() async {
    if (!_puedeGuardar) return;
    setState(() => _guardando = true);

    try {
      await supabase.rpc('registrar_produccion', params: {
        'p_sector_id':     _sectorId,
        'p_trabajador_id': widget.trabajador.id,
        'p_exportables':   _expoVal,
        'p_descarte':      _descVal,
        'p_deshidratado':  _deshiVal,
        'p_observacion':   _obsCtrl.text.trim().isEmpty ? null : _obsCtrl.text.trim(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Producción registrada correctamente'),
            backgroundColor: AppColors.verdeMedio,
          ),
        );
        // Limpiar formulario
        _expoCtrl.text  = '0';
        _descCtrl.text  = '0';
        _deshiCtrl.text = '0';
        _obsCtrl.clear();
        await _cargarDatos();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: AppColors.rojo,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Widget _buildCampoNumero({
    required String label,
    required TextEditingController ctrl,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500,
                color: AppColors.grisMedio, letterSpacing: 0.5)),
        const SizedBox(height: 6),
        TextFormField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: color),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.grisClaro,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.grisBorde, width: 1.5),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.grisBorde, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: color, width: 1.5),
            ),
          ),
          onChanged: (_) => setState(() {}),
          onTap: () {
            if (ctrl.text == '0') ctrl.clear();
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.grisClaro,
      appBar: AppBar(
        backgroundColor: AppColors.verdeOscuro,
        title: const Text('Registrar Producción'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _cargarDatos,
          ),
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator(color: AppColors.verdeMedio))
          : RefreshIndicator(
              onRefresh: _cargarDatos,
              color: AppColors.verdeMedio,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [

                  // ── Inventario actual ──
                  if (_inventarioActual != null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('INVENTARIO ACTUAL',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                                    color: AppColors.verdeOscuro, letterSpacing: 0.5)),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                _MiniStat(label: 'Exportables',
                                    valor: _inventarioActual!['exportables'] ?? 0,
                                    color: AppColors.verdeOscuro),
                                _MiniStat(label: 'Descarte',
                                    valor: _inventarioActual!['descarte'] ?? 0,
                                    color: const Color(0xFFE65100)),
                                _MiniStat(label: 'Deshidratado',
                                    valor: _inventarioActual!['deshidratado'] ?? 0,
                                    color: AppColors.azul),
                                _MiniStat(label: 'Vacíos disp.',
                                    valor: _inventarioActual!['bines_vacios_disponibles'] ?? 0,
                                    color: AppColors.verdeMedio,
                                    destacado: true),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),

                  // ── Formulario de registro ──
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('NUEVO REGISTRO',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                                  color: AppColors.verdeOscuro, letterSpacing: 0.5)),
                          const SizedBox(height: 14),

                          // Tres campos en fila
                          Row(
                            children: [
                              Expanded(child: _buildCampoNumero(
                                  label: 'EXPORTABLE',
                                  ctrl: _expoCtrl,
                                  color: AppColors.verdeOscuro)),
                              const SizedBox(width: 10),
                              Expanded(child: _buildCampoNumero(
                                  label: 'DESCARTE',
                                  ctrl: _descCtrl,
                                  color: const Color(0xFFE65100))),
                              const SizedBox(width: 10),
                              Expanded(child: _buildCampoNumero(
                                  label: 'DESHID.',
                                  ctrl: _deshiCtrl,
                                  color: AppColors.azul)),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Observación opcional
                          const Text('OBSERVACIÓN (opcional)',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500,
                                  color: AppColors.grisMedio, letterSpacing: 0.5)),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _obsCtrl,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              hintText: 'Ej: Cosecha del módulo norte',
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Preview resultado
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _vaciosTras < 0
                                  ? AppColors.rojoClaro
                                  : AppColors.verdeClaro,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: _vaciosTras < 0
                                    ? AppColors.rojo
                                    : AppColors.verdeAcento.withOpacity(0.4),
                              ),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('Total a registrar:',
                                        style: TextStyle(fontSize: 12,
                                            color: _vaciosTras < 0
                                                ? AppColors.rojo
                                                : AppColors.verdeOscuro)),
                                    Text('$_totalNuevo bines',
                                        style: TextStyle(fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: _vaciosTras < 0
                                                ? AppColors.rojo
                                                : AppColors.verdeOscuro)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('Vacíos disponibles tras registro:',
                                        style: TextStyle(fontSize: 12,
                                            color: _vaciosTras < 0
                                                ? AppColors.rojo
                                                : AppColors.grisMedio)),
                                    Text('$_vaciosTras',
                                        style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: _vaciosTras < 0
                                                ? AppColors.rojo
                                                : AppColors.verdeMedio)),
                                  ],
                                ),
                                if (_vaciosTras < 0)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 6),
                                    child: Text(
                                      '⚠️ No hay suficientes bines vacíos disponibles.',
                                      style: TextStyle(fontSize: 11, color: AppColors.rojo,
                                          fontWeight: FontWeight.w500),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ── Botón guardar ──
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _puedeGuardar ? _guardar : null,
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Registrar producción',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _puedeGuardar
                            ? AppColors.verdeMedio : AppColors.grisBorde,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── Historial del día ──
                  Row(
                    children: [
                      const Icon(Icons.history, size: 14, color: AppColors.verdeOscuro),
                      const SizedBox(width: 6),
                      const Text('HISTORIAL DE HOY',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                              color: AppColors.verdeOscuro, letterSpacing: 0.5)),
                    ],
                  ),
                  const SizedBox(height: 8),

                  _historial.isEmpty
                      ? Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Center(
                              child: Text('Sin registros hoy',
                                  style: TextStyle(color: AppColors.grisMedio, fontSize: 13)),
                            ),
                          ),
                        )
                      : Card(
                          child: Column(
                            children: [
                              // Encabezado tabla
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                decoration: const BoxDecoration(
                                  color: AppColors.verdeOscuro,
                                  borderRadius: BorderRadius.only(
                                    topLeft: Radius.circular(14),
                                    topRight: Radius.circular(14),
                                  ),
                                ),
                                child: Row(
                                  children: const [
                                    Expanded(flex: 2, child: Text('Hora',
                                        style: TextStyle(color: Colors.white,
                                            fontSize: 11, fontWeight: FontWeight.w600))),
                                    Expanded(child: Text('Expo',
                                        style: TextStyle(color: Colors.white,
                                            fontSize: 11, fontWeight: FontWeight.w600),
                                        textAlign: TextAlign.center)),
                                    Expanded(child: Text('Desc',
                                        style: TextStyle(color: Colors.white,
                                            fontSize: 11, fontWeight: FontWeight.w600),
                                        textAlign: TextAlign.center)),
                                    Expanded(child: Text('Deshi',
                                        style: TextStyle(color: Colors.white,
                                            fontSize: 11, fontWeight: FontWeight.w600),
                                        textAlign: TextAlign.center)),
                                    Expanded(child: Text('Total',
                                        style: TextStyle(color: AppColors.verdeSutil,
                                            fontSize: 11, fontWeight: FontWeight.w600),
                                        textAlign: TextAlign.center)),
                                  ],
                                ),
                              ),

                              // Filas
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _historial.length,
                                separatorBuilder: (_, __) =>
                                    const Divider(height: 0.5),
                                itemBuilder: (_, i) {
                                  final r    = _historial[i];
                                  final hora = DateFormat('HH:mm').format(
                                      DateTime.parse(r['created_at']).toLocal());
                                  final expo  = r['exportables'] as int;
                                  final desc  = r['descarte'] as int;
                                  final deshi = r['deshidratado'] as int;
                                  final total = expo + desc + deshi;
                                  final obs   = r['observacion'] as String?;

                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 10),
                                    color: i.isEven
                                        ? AppColors.blanco
                                        : AppColors.grisClaro,
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(flex: 2,
                                                child: Text(hora,
                                                    style: const TextStyle(
                                                        fontSize: 13,
                                                        fontWeight: FontWeight.w600,
                                                        color: AppColors.verdeOscuro))),
                                            Expanded(
                                                child: Text('$expo',
                                                    style: const TextStyle(
                                                        fontSize: 13,
                                                        fontWeight: FontWeight.w600,
                                                        color: AppColors.verdeOscuro),
                                                    textAlign: TextAlign.center)),
                                            Expanded(
                                                child: Text('$desc',
                                                    style: const TextStyle(
                                                        fontSize: 13,
                                                        fontWeight: FontWeight.w600,
                                                        color: Color(0xFFE65100)),
                                                    textAlign: TextAlign.center)),
                                            Expanded(
                                                child: Text('$deshi',
                                                    style: const TextStyle(
                                                        fontSize: 13,
                                                        fontWeight: FontWeight.w600,
                                                        color: AppColors.azul),
                                                    textAlign: TextAlign.center)),
                                            Expanded(
                                                child: Text('$total',
                                                    style: const TextStyle(
                                                        fontSize: 13,
                                                        fontWeight: FontWeight.w700,
                                                        color: AppColors.grisMedio),
                                                    textAlign: TextAlign.center)),
                                          ],
                                        ),
                                        if (obs != null && obs.isNotEmpty)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 4),
                                            child: Row(
                                              children: [
                                                const SizedBox(width: 2),
                                                const Icon(Icons.notes,
                                                    size: 11, color: AppColors.grisMedio),
                                                const SizedBox(width: 4),
                                                Expanded(
                                                  child: Text(obs,
                                                      style: const TextStyle(
                                                          fontSize: 10,
                                                          color: AppColors.grisMedio,
                                                          fontStyle: FontStyle.italic)),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                  );
                                },
                              ),

                              // Totales del día
                              if (_historial.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 10),
                                  decoration: const BoxDecoration(
                                    color: AppColors.verdeClaro,
                                    borderRadius: BorderRadius.only(
                                      bottomLeft: Radius.circular(14),
                                      bottomRight: Radius.circular(14),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Expanded(flex: 2,
                                          child: Text('TOTAL',
                                              style: TextStyle(fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.verdeOscuro))),
                                      Expanded(
                                          child: Text(
                                              '${_historial.fold<int>(0, (s, r) => s + (r['exportables'] as int))}',
                                              style: const TextStyle(fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.verdeOscuro),
                                              textAlign: TextAlign.center)),
                                      Expanded(
                                          child: Text(
                                              '${_historial.fold<int>(0, (s, r) => s + (r['descarte'] as int))}',
                                              style: const TextStyle(fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFFE65100)),
                                              textAlign: TextAlign.center)),
                                      Expanded(
                                          child: Text(
                                              '${_historial.fold<int>(0, (s, r) => s + (r['deshidratado'] as int))}',
                                              style: const TextStyle(fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.azul),
                                              textAlign: TextAlign.center)),
                                      Expanded(
                                          child: Text(
                                              '${_historial.fold<int>(0, (s, r) => s + (r['exportables'] as int) + (r['descarte'] as int) + (r['deshidratado'] as int))}',
                                              style: const TextStyle(fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.grisMedio),
                                              textAlign: TextAlign.center)),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }
}

// ── Mini stat ─────────────────────────────────────────────────────────────────
class _MiniStat extends StatelessWidget {
  final String label;
  final int valor;
  final Color color;
  final bool destacado;

  const _MiniStat({
    required this.label,
    required this.valor,
    required this.color,
    this.destacado = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: destacado ? AppColors.verdeClaro : AppColors.grisClaro,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text('$valor',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: color)),
            Text(label,
                style: const TextStyle(fontSize: 9, color: AppColors.grisMedio),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}