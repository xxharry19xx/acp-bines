// lib/screens/packing/packing_home_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../core/theme.dart';
import '../../models/trabajador.dart';
import '../../models/movimiento.dart';
import '../../models/sector.dart';
import '../../services/inventario_service.dart';
import '../../services/movimiento_service.dart';
import '../../services/auth_service.dart';
import '../login_screen.dart';

class PackingHomeScreen extends StatefulWidget {
  final Trabajador trabajador;
  const PackingHomeScreen({super.key, required this.trabajador});

  @override
  State<PackingHomeScreen> createState() => _PackingHomeScreenState();
}

class _PackingHomeScreenState extends State<PackingHomeScreen> {
  final _inventarioService  = InventarioService();
  final _movimientoService  = MovimientoService();
  final _authService        = AuthService();
  final _placaController    = TextEditingController();
  final _cantidadController = TextEditingController(text: '1');
  final _moduloController   = TextEditingController();

  List<Sector> _sectores              = [];
  List<Movimiento> _entrantesDeField  = [];  // campo → packing en tránsito
  List<Movimiento> _enviosACampo      = [];  // packing → campo
  List<Movimiento> _recibidosDeCampo  = [];  // campo → packing recibidos
  Map<String, int> _totalesPorSector  = {};  // total enviado por sector hoy
  Sector? _sectorSeleccionado;
  int _totalBinesPacking   = 0;
  int _despachadosHoy      = 0;
  int _recibidosHoy        = 0;
  bool _enviando           = false;
  bool _cargando           = true;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  @override
  void dispose() {
    _placaController.dispose();
    _cantidadController.dispose();
    _moduloController.dispose();
    super.dispose();
  }

  Future<void> _cargarDatos() async {
    setState(() => _cargando = true);
    try {
      final sectores  = await _inventarioService.obtenerSectores();
      final todos     = await _movimientoService.historialPackingHoy();

      // Separar movimientos
      final entrantes = todos.where((m) =>
          m.tipo == TipoMovimiento.envioCampoPacking &&
          m.estado == EstadoMovimiento.enTransito).toList();

      final recibidos = todos.where((m) =>
          m.tipo == TipoMovimiento.envioCampoPacking &&
          m.estado == EstadoMovimiento.recibido).toList();

      final envios = todos.where((m) =>
          m.tipo == TipoMovimiento.envioPackingCampo).toList();

      // Total despachados hoy (packing → campo)
      int despachados = envios.fold(0, (s, m) => s + m.cantidad);

      // Total recibidos hoy (campo → packing confirmados)
      int recibidoTotal = recibidos.fold(0, (s, m) => s + m.cantidad);

      // Total por sector (packing → campo)
      Map<String, int> porSector = {};
      for (final m in envios) {
        final sector = sectores.firstWhere(
          (s) => s.id == m.sectorId,
          orElse: () => Sector(id: m.sectorId, nombre: '?', codigo: '?'),
        );
        porSector[sector.codigo] = (porSector[sector.codigo] ?? 0) + m.cantidad;
      }

      // Total bines en packing
      int totalPacking = 0;
      for (final s in sectores) {
        final inv = await _inventarioService.obtenerInventario(s.id);
        if (inv != null) totalPacking += inv.totalBinesPacking;
      }

      if (mounted) {
        setState(() {
          _sectores             = sectores;
          _entrantesDeField     = entrantes;
          _recibidosDeCampo     = recibidos;
          _enviosACampo         = envios;
          _totalesPorSector     = porSector;
          _totalBinesPacking    = totalPacking;
          _despachadosHoy       = despachados;
          _recibidosHoy         = recibidoTotal;
          _sectorSeleccionado   = sectores.isNotEmpty ? sectores.first : null;
          _cargando             = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _marcarRecibidoDeCampo(String movimientoId) async {
    try {
      await _movimientoService.marcarRecibido(movimientoId);
      await _cargarDatos();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Recibido — el total de packing se actualizó'),
              backgroundColor: AppColors.verdeMedio),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.rojo),
        );
      }
    }
  }

  int get _cantidadActual => int.tryParse(_cantidadController.text) ?? 0;

  String? get _errorCantidad {
    if (_cantidadController.text.isEmpty) return null;
    if (_cantidadActual <= 0) return 'La cantidad debe ser mayor a 0';
    if (_cantidadActual > _totalBinesPacking)
      return 'Solo hay $_totalBinesPacking bines disponibles en packing';
    return null;
  }

  bool get _puedeEnviar =>
      _placaController.text.trim().isNotEmpty &&
      _sectorSeleccionado != null &&
      _cantidadActual > 0 &&
      _cantidadActual <= _totalBinesPacking &&
      !_enviando;

  Future<void> _confirmarEnvio() async {
    if (!_puedeEnviar) return;
    setState(() => _enviando = true);
    try {
      await _movimientoService.registrarEnvioPackingCampo(
        sectorId:     _sectorSeleccionado!.id,
        modulo:       _moduloController.text.trim(),
        placa:        _placaController.text.trim().toUpperCase(),
        cantidad:     _cantidadActual,
        trabajadorId: widget.trabajador.id,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Bines enviados a campo'),
              backgroundColor: AppColors.verdeMedio),
        );
        _placaController.clear();
        _cantidadController.text = '1';
        _moduloController.clear();
        await _cargarDatos();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString().replaceAll('Exception: ', '')}'),
              backgroundColor: AppColors.rojo),
        );
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _cerrarSesion() async {
    await _authService.cerrarSesion();
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final quedaranTras = _totalBinesPacking - _cantidadActual;

    return Scaffold(
      backgroundColor: AppColors.grisClaro,
      appBar: AppBar(
        backgroundColor: AppColors.verdeOscuro,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.trabajador.nombre,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)),
            const Text('Auxiliar de Packing',
                style: TextStyle(fontSize: 11, color: AppColors.verdeSutil)),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.logout, color: Colors.white), onPressed: _cerrarSesion),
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

                  // ── Banner total bines ──
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        color: AppColors.verdeOscuro, borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('TOTAL DE BINES EN PACKING',
                                  style: TextStyle(color: AppColors.verdeSutil, fontSize: 11,
                                      fontWeight: FontWeight.w500, letterSpacing: 0.4)),
                              const SizedBox(height: 4),
                              Text('$_totalBinesPacking',
                                  style: const TextStyle(color: Colors.white, fontSize: 36,
                                      fontWeight: FontWeight.w700, height: 1.1)),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text('Recibidos de campo',
                                style: TextStyle(color: AppColors.verdeSutil, fontSize: 10)),
                            Text('$_recibidosHoy',
                                style: const TextStyle(color: Colors.white, fontSize: 18,
                                    fontWeight: FontWeight.w600)),
                            const SizedBox(height: 4),
                            const Text('Despachados a campo',
                                style: TextStyle(color: AppColors.verdeSutil, fontSize: 10)),
                            Text('$_despachadosHoy',
                                style: const TextStyle(color: Colors.white, fontSize: 18,
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ── Trailers entrantes de campo (en tránsito) ──
                  if (_entrantesDeField.isNotEmpty) ...[
                    Row(
                      children: [
                        const Icon(Icons.local_shipping_outlined,
                            size: 14, color: AppColors.ambar),
                        const SizedBox(width: 6),
                        Text('EN CAMINO DESDE CAMPO (${_entrantesDeField.length})',
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                                color: AppColors.ambar, letterSpacing: 0.5)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Card(
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _entrantesDeField.length,
                        separatorBuilder: (_, __) => const Divider(height: 0.5),
                        itemBuilder: (_, i) {
                          final m    = _entrantesDeField[i];
                          final hora = DateFormat('HH:mm').format(m.createdAt.toLocal());
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            child: Row(
                              children: [
                                Container(
                                  width: 36, height: 36,
                                  decoration: BoxDecoration(
                                      color: AppColors.ambarClaro,
                                      borderRadius: BorderRadius.circular(8)),
                                  child: const Icon(Icons.local_shipping_outlined,
                                      size: 18, color: Color(0xFFE65100)),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${m.tipoBines?.toUpperCase() ?? ''} · ${m.placaTrailer}',
                                        style: const TextStyle(fontSize: 12,
                                            fontWeight: FontWeight.w600, color: Color(0xFF212121)),
                                      ),
                                      Text('$hora · ${m.cantidad} bines',
                                          style: const TextStyle(fontSize: 10,
                                              color: AppColors.grisMedio)),
                                    ],
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => _marcarRecibidoDeCampo(m.id),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                        color: AppColors.verdeMedio,
                                        borderRadius: BorderRadius.circular(8)),
                                    child: const Text('Recibir',
                                        style: TextStyle(color: Colors.white, fontSize: 11,
                                            fontWeight: FontWeight.w600)),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // ── Total enviado por sector hoy ──
                  if (_totalesPorSector.isNotEmpty) ...[
                    const Text('TOTAL ENVIADO POR SECTOR HOY',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                            color: AppColors.verdeOscuro, letterSpacing: 0.5)),
                    const SizedBox(height: 6),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: _totalesPorSector.entries.map((e) => Expanded(
                            child: Column(
                              children: [
                                Text(e.value.toString(),
                                    style: const TextStyle(fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.verdeOscuro)),
                                Text(e.key,
                                    style: const TextStyle(fontSize: 11,
                                        color: AppColors.grisMedio)),
                              ],
                            ),
                          )).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // ── Formulario envío ──
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('ENVIAR BINES A CAMPO',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                                  color: AppColors.verdeOscuro, letterSpacing: 0.5)),
                          const SizedBox(height: 14),

                          const Text('PLACA DEL TRAILER',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500,
                                  color: AppColors.grisMedio, letterSpacing: 0.5)),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _placaController,
                            textCapitalization: TextCapitalization.characters,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700,
                                letterSpacing: 2, color: AppColors.verdeOscuro),
                            decoration: const InputDecoration(hintText: 'Ej: ABC-123'),
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 14),

                          const Text('SECTOR DESTINO',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500,
                                  color: AppColors.grisMedio, letterSpacing: 0.5)),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                            decoration: BoxDecoration(
                              border: Border.all(color: AppColors.grisBorde, width: 1.5),
                              borderRadius: BorderRadius.circular(10),
                              color: AppColors.blanco,
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<Sector>(
                                value: _sectorSeleccionado,
                                isExpanded: true,
                                style: const TextStyle(fontSize: 14,
                                    color: Color(0xFF212121), fontWeight: FontWeight.w500),
                                items: _sectores.map((s) => DropdownMenuItem(
                                    value: s,
                                    child: Text('${s.codigo} — ${s.nombre}'))).toList(),
                                onChanged: (s) => setState(() => _sectorSeleccionado = s),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          const Text('MÓDULO',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500,
                                  color: AppColors.grisMedio, letterSpacing: 0.5)),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _moduloController,
                            textCapitalization: TextCapitalization.characters,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600,
                                color: AppColors.verdeOscuro),
                            decoration: const InputDecoration(hintText: 'Ej: A'),
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 14),

                          const Text('CANTIDAD DE BINES',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500,
                                  color: AppColors.grisMedio, letterSpacing: 0.5)),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _cantidadController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700,
                                color: AppColors.verdeOscuro),
                            textAlign: TextAlign.center,
                            decoration: InputDecoration(
                              hintText: '0',
                              filled: true,
                              fillColor: AppColors.grisClaro,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                    color: _errorCantidad != null
                                        ? AppColors.rojo : AppColors.grisBorde,
                                    width: 1.5),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                    color: _errorCantidad != null
                                        ? AppColors.rojo : AppColors.grisBorde,
                                    width: 1.5),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                    color: _errorCantidad != null
                                        ? AppColors.rojo : AppColors.verdeAcento,
                                    width: 1.5),
                              ),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 8),

                          if (_errorCantidad != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(color: AppColors.rojoClaro,
                                  borderRadius: BorderRadius.circular(8)),
                              child: Row(children: [
                                const Icon(Icons.error_outline, size: 14, color: AppColors.rojo),
                                const SizedBox(width: 6),
                                Expanded(child: Text(_errorCantidad!,
                                    style: const TextStyle(fontSize: 11, color: AppColors.rojo))),
                              ]),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(color: AppColors.verdeClaro,
                                  borderRadius: BorderRadius.circular(8)),
                              child: Row(children: [
                                const Icon(Icons.info_outline, size: 14,
                                    color: AppColors.verdeMedio),
                                const SizedBox(width: 6),
                                Text(
                                  'Quedarán ${quedaranTras >= 0 ? quedaranTras : 0} bines en packing.',
                                  style: const TextStyle(fontSize: 11, color: AppColors.verdeMedio),
                                ),
                              ]),
                            ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(
                    width: double.infinity, height: 52,
                    child: ElevatedButton(
                      onPressed: _puedeEnviar ? _confirmarEnvio : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _puedeEnviar ? AppColors.verdeMedio : AppColors.grisBorde,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: _enviando
                          ? const SizedBox(width: 22, height: 22,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                          : Text(
                              _sectorSeleccionado != null
                                  ? 'Enviar a ${_sectorSeleccionado!.codigo}'
                                  : 'Enviar a campo',
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Historial enviados a campo ──
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('ENVIADOS A CAMPO HOY',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                              color: AppColors.verdeOscuro, letterSpacing: 0.5)),
                      TextButton(onPressed: _cargarDatos,
                          child: const Text('Actualizar',
                              style: TextStyle(fontSize: 12, color: AppColors.verdeMedio))),
                    ],
                  ),
                  _enviosACampo.isEmpty
                      ? Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Center(child: Text('Sin envíos a campo hoy',
                                style: TextStyle(color: AppColors.grisMedio, fontSize: 13))),
                          ))
                      : Card(
                          child: ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _enviosACampo.length,
                            separatorBuilder: (_, __) => const Divider(height: 0.5),
                            itemBuilder: (_, i) =>
                                _FilaHistorialPacking(movimiento: _enviosACampo[i]),
                          )),
                  const SizedBox(height: 12),

                  // ── Historial recibidos de campo ──
                  const Text('RECIBIDOS DE CAMPO HOY',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                          color: AppColors.verdeOscuro, letterSpacing: 0.5)),
                  const SizedBox(height: 6),
                  _recibidosDeCampo.isEmpty
                      ? Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Center(child: Text('Sin recepciones de campo hoy',
                                style: TextStyle(color: AppColors.grisMedio, fontSize: 13))),
                          ))
                      : Card(
                          child: ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _recibidosDeCampo.length,
                            separatorBuilder: (_, __) => const Divider(height: 0.5),
                            itemBuilder: (_, i) =>
                                _FilaHistorialPacking(movimiento: _recibidosDeCampo[i],
                                    colorOverride: AppColors.verdeMedio),
                          )),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }
}

class _FilaHistorialPacking extends StatelessWidget {
  final Movimiento movimiento;
  final Color? colorOverride;
  const _FilaHistorialPacking({required this.movimiento, this.colorOverride});

  @override
  Widget build(BuildContext context) {
    final m        = movimiento;
    final hora     = DateFormat('HH:mm').format(m.createdAt.toLocal());
    final recibido = m.estado == EstadoMovimiento.recibido;
    final color    = colorOverride ??
        (m.tipo == TipoMovimiento.envioPackingCampo ? AppColors.azul : AppColors.verdeMedio);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
                color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
            child: Icon(
              m.tipo == TipoMovimiento.envioPackingCampo
                  ? Icons.download_rounded : Icons.upload_rounded,
              size: 18, color: color,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${m.tipoBines?.toUpperCase() ?? 'VACÍO'} · ${m.placaTrailer}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                        color: Color(0xFF212121))),
                Text('$hora · ${m.cantidad} bines',
                    style: const TextStyle(fontSize: 10, color: AppColors.grisMedio)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: recibido ? AppColors.verdeClaro : AppColors.azulClaro,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Text(recibido ? 'Recibido' : 'En tránsito',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500,
                    color: recibido ? AppColors.verdeMedio : AppColors.azul)),
          ),
        ],
      ),
    );
  }
}