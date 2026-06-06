// lib/screens/campo/campo_home_screen.dart

import 'package:acp_bines/screens/campo/registro_produccion_screen.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme.dart';
import '../../models/trabajador.dart';
import '../../models/inventario.dart';
import '../../models/movimiento.dart';
import '../../services/inventario_service.dart';
import '../../services/movimiento_service.dart';
import '../../services/auth_service.dart';
import '../login_screen.dart';
import 'envio_packing_screen.dart';

class CampoHomeScreen extends StatefulWidget {
  final Trabajador trabajador;
  const CampoHomeScreen({super.key, required this.trabajador});

  @override
  State<CampoHomeScreen> createState() => _CampoHomeScreenState();
}

class _CampoHomeScreenState extends State<CampoHomeScreen> {
  final _inventarioService = InventarioService();
  final _movimientoService  = MovimientoService();
  final _authService        = AuthService();

  List<Movimiento> _enviosAPacking    = [];
  List<Movimiento> _binesRecibidos    = [];
  bool _cargandoHistorial             = true;
  int _totalEnviadosHoy               = 0;
  int _totalRecibidosHoy              = 0;
  int _viajesAPacking                 = 0;
  int _viajesRecibidos                = 0;

  @override
  void initState() {
    super.initState();
    _cargarHistorial();
  }

  Future<void> _cargarHistorial() async {
    if (widget.trabajador.sectorId == null) return;
    setState(() => _cargandoHistorial = true);

    final todos = await _movimientoService.historialHoy(widget.trabajador.sectorId!);

    final envios   = todos.where((m) => m.tipo == TipoMovimiento.envioCampoPacking).toList();
    final recibidos = todos.where((m) => m.tipo == TipoMovimiento.envioPackingCampo).toList();

    int totalEnviados  = envios.fold(0, (s, m) => s + m.cantidad);
    int totalRecibidos = recibidos.fold(0, (s, m) => s + m.cantidad);

    if (mounted) {
      setState(() {
        _enviosAPacking   = envios;
        _binesRecibidos   = recibidos;
        _totalEnviadosHoy = totalEnviados;
        _totalRecibidosHoy = totalRecibidos;
        _viajesAPacking   = envios.length;
        _viajesRecibidos  = recibidos.length;
        _cargandoHistorial = false;
      });
    }
  }

  Future<void> _marcarRecibido(String movimientoId) async {
    try {
      await _movimientoService.marcarRecibido(movimientoId);
      await _cargarHistorial();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Marcado como recibido'),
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

  Future<void> _cerrarSesion() async {
    await _authService.cerrarSesion();
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  Future<void> _irAEnvio() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EnvioPackingScreen(trabajador: widget.trabajador),
      ),
    );
    _cargarHistorial();
  }

  @override
  Widget build(BuildContext context) {
    final sectorId = widget.trabajador.sectorId;

    return Scaffold(
      backgroundColor: AppColors.grisClaro,
      appBar: AppBar(
        backgroundColor: AppColors.verdeOscuro,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.trabajador.nombre,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)),
            Text('Sector · Módulo ${widget.trabajador.modulo ?? ''}',
                style: const TextStyle(fontSize: 11, color: AppColors.verdeSutil)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: _cerrarSesion,
          ),
        ],
      ),
      body: sectorId == null
          ? const Center(child: Text('Sin sector asignado. Contacta al administrador.'))
          : RefreshIndicator(
              onRefresh: _cargarHistorial,
              color: AppColors.verdeMedio,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [

                  // ── Inventario en tiempo real ──
                  _InventarioCard(sectorId: sectorId),
                  const SizedBox(height: 12),

                  // ── Resumen del día ──
                  _ResumenDiaCard(
                    totalEnviados:  _totalEnviadosHoy,
                    totalRecibidos: _totalRecibidosHoy,
                    viajesAPacking: _viajesAPacking,
                    viajesRecibidos: _viajesRecibidos,
                  ),
                  const SizedBox(height: 12),

                  // ── Banner bines en tránsito desde packing ──
                  _BannerTransito(
                    sectorId: sectorId,
                    onMarcarRecibido: _marcarRecibido,
                  ),
                  // Botón antes del de "Enviar carga a Packing"
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        await Navigator.push(context, MaterialPageRoute(
                          builder: (_) => RegistroProduccionScreen(trabajador: widget.trabajador),
                        ));
                        _cargarHistorial();
                      },
                      icon: const Icon(Icons.add_chart_outlined),
                      label: const Text('Registrar producción'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.verdeOscuro,
                        minimumSize: const Size(double.infinity, 52),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // ── Botón principal ──
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _irAEnvio,
                      icon: const Icon(Icons.upload_rounded),
                      label: const Text('Enviar carga a Packing'),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Historial envíos a packing ──
                  _SeccionHistorial(
                    titulo: 'ENVIADOS A PACKING HOY',
                    icono: Icons.upload_rounded,
                    color: AppColors.verdeMedio,
                    movimientos: _enviosAPacking,
                    cargando: _cargandoHistorial,
                    onActualizar: _cargarHistorial,
                    onMarcarRecibido: null,
                  ),
                  const SizedBox(height: 12),

                  // ── Historial bines vacíos recibidos ──
                  _SeccionHistorial(
                    titulo: 'BINES VACÍOS RECIBIDOS HOY',
                    icono: Icons.download_rounded,
                    color: AppColors.azul,
                    movimientos: _binesRecibidos,
                    cargando: _cargandoHistorial,
                    onActualizar: _cargarHistorial,
                    onMarcarRecibido: _marcarRecibido,
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
    );
  }
}

// ── Resumen del día ───────────────────────────────────────────────────────────
class _ResumenDiaCard extends StatelessWidget {
  final int totalEnviados;
  final int totalRecibidos;
  final int viajesAPacking;
  final int viajesRecibidos;

  const _ResumenDiaCard({
    required this.totalEnviados,
    required this.totalRecibidos,
    required this.viajesAPacking,
    required this.viajesRecibidos,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('RESUMEN DEL DÍA',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                    color: AppColors.verdeOscuro, letterSpacing: 0.5)),
            const SizedBox(height: 10),
            Row(
              children: [
                _ResumenItem(
                  label: 'Enviados\na Packing',
                  valor: '$totalEnviados',
                  subvalor: '$viajesAPacking viajes',
                  color: AppColors.verdeMedio,
                  icono: Icons.upload_rounded,
                ),
                const SizedBox(width: 10),
                _ResumenItem(
                  label: 'Vacíos\nRecibidos',
                  valor: '$totalRecibidos',
                  subvalor: '$viajesRecibidos viajes',
                  color: AppColors.azul,
                  icono: Icons.download_rounded,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ResumenItem extends StatelessWidget {
  final String label;
  final String valor;
  final String subvalor;
  final Color color;
  final IconData icono;

  const _ResumenItem({
    required this.label,
    required this.valor,
    required this.subvalor,
    required this.color,
    required this.icono,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.grisClaro,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icono, size: 18, color: color),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(valor,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: color)),
                Text(label,
                    style: const TextStyle(fontSize: 10, color: AppColors.grisMedio, height: 1.2)),
                Text(subvalor,
                    style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w500)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Sección de historial reutilizable ────────────────────────────────────────
class _SeccionHistorial extends StatelessWidget {
  final String titulo;
  final IconData icono;
  final Color color;
  final List<Movimiento> movimientos;
  final bool cargando;
  final VoidCallback onActualizar;
  final Function(String)? onMarcarRecibido;

  const _SeccionHistorial({
    required this.titulo,
    required this.icono,
    required this.color,
    required this.movimientos,
    required this.cargando,
    required this.onActualizar,
    this.onMarcarRecibido,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icono, size: 14, color: color),
                const SizedBox(width: 6),
                Text(titulo,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                        color: color, letterSpacing: 0.5)),
              ],
            ),
            TextButton(
              onPressed: onActualizar,
              child: const Text('Actualizar',
                  style: TextStyle(fontSize: 12, color: AppColors.verdeMedio)),
            ),
          ],
        ),
        cargando
            ? const Center(child: CircularProgressIndicator(color: AppColors.verdeMedio))
            : movimientos.isEmpty
                ? Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Center(
                        child: Text('Sin registros hoy',
                            style: TextStyle(color: AppColors.grisMedio, fontSize: 13)),
                      ),
                    ),
                  )
                : Card(
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: movimientos.length,
                      separatorBuilder: (_, __) => const Divider(height: 0.5),
                      itemBuilder: (_, i) => _FilaMovimiento(
                        movimiento: movimientos[i],
                        color: color,
                        onMarcarRecibido: onMarcarRecibido,
                      ),
                    ),
                  ),
      ],
    );
  }
}

// ── Fila de movimiento ────────────────────────────────────────────────────────
class _FilaMovimiento extends StatelessWidget {
  final Movimiento movimiento;
  final Color color;
  final Function(String)? onMarcarRecibido;

  const _FilaMovimiento({
    required this.movimiento,
    required this.color,
    this.onMarcarRecibido,
  });

  @override
  Widget build(BuildContext context) {
    final m        = movimiento;
    final hora     = DateFormat('HH:mm').format(m.createdAt.toLocal());
    final recibido = m.estado == EstadoMovimiento.recibido;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              m.tipo == TipoMovimiento.envioCampoPacking
                  ? Icons.upload_rounded
                  : Icons.download_rounded,
              size: 18, color: color,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${m.tipoBines?.toUpperCase() ?? 'VACÍO'} · ${m.placaTrailer}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                      color: Color(0xFF212121)),
                ),
                Text('$hora · ${m.cantidad} bines',
                    style: const TextStyle(fontSize: 10, color: AppColors.grisMedio)),
              ],
            ),
          ),
          // Badge o botón según estado
          if (recibido)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.verdeClaro,
                borderRadius: BorderRadius.circular(100),
              ),
              child: const Text('Recibido',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500,
                      color: AppColors.verdeMedio)),
            )
          else if (onMarcarRecibido != null)
            GestureDetector(
              onTap: () => onMarcarRecibido!(m.id),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.verdeMedio,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text('Confirmar',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600,
                        color: Colors.white)),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.azulClaro,
                borderRadius: BorderRadius.circular(100),
              ),
              child: const Text('En tránsito',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500,
                      color: AppColors.azul)),
            ),
        ],
      ),
    );
  }
}

// ── Inventario en tiempo real ────────────────────────────────────────────────
class _InventarioCard extends StatelessWidget {
  final String sectorId;
  const _InventarioCard({required this.sectorId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Inventario>(
      stream: InventarioService().streamInventario(sectorId),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Card(
            child: Padding(padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator(color: AppColors.verdeMedio))),
          );
        }
        if (snap.hasError) {
          return Card(
            child: Padding(padding: const EdgeInsets.all(16),
                child: Text('Error: ${snap.error}',
                    style: const TextStyle(color: AppColors.rojo))),
          );
        }

        final inv = snap.data!;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('INVENTARIO EN TIEMPO REAL',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                            color: AppColors.verdeOscuro, letterSpacing: 0.5)),
                    const Spacer(),
                    Container(width: 8, height: 8,
                        decoration: const BoxDecoration(
                            color: AppColors.verdeAcento, shape: BoxShape.circle)),
                    const SizedBox(width: 4),
                    const Text('En vivo',
                        style: TextStyle(fontSize: 10, color: AppColors.verdeAcento)),
                  ],
                ),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 2.2,
                  children: [
                    _MetricaTile(label: 'Exportables', valor: inv.exportables,
                        color: AppColors.verdeOscuro),
                    _MetricaTile(label: 'Descarte', valor: inv.descarte,
                        color: const Color(0xFFE65100)),
                    _MetricaTile(label: 'Deshidratado', valor: inv.deshidratado,
                        color: AppColors.azul),
                    _MetricaTile(label: 'Vacíos disp.', valor: inv.binesVaciosDisponibles,
                        color: AppColors.verdeMedio, destacado: true),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MetricaTile extends StatelessWidget {
  final String label;
  final int valor;
  final Color color;
  final bool destacado;

  const _MetricaTile({
    required this.label, required this.valor,
    required this.color, this.destacado = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: destacado ? AppColors.verdeClaro : AppColors.grisClaro,
        borderRadius: BorderRadius.circular(10),
        border: destacado ? Border.all(color: AppColors.verdeAcento.withOpacity(0.4)) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500,
              color: AppColors.grisMedio, letterSpacing: 0.3)),
          const SizedBox(height: 2),
          Text('$valor', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}

// ── Banner bines en tránsito desde packing ───────────────────────────────────
class _BannerTransito extends StatelessWidget {
  final String sectorId;
  final Function(String) onMarcarRecibido;

  const _BannerTransito({required this.sectorId, required this.onMarcarRecibido});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Movimiento>>(
      stream: MovimientoService().streamMovimientosEnTransito(sectorId),
      builder: (context, snap) {
        final pendientes = snap.data ?? [];
        if (pendientes.isEmpty) return const SizedBox.shrink();

        return Column(
          children: [
            ...pendientes.map((m) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.verdeClaro,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.verdeAcento.withOpacity(0.5)),
              ),
              child: Row(
                children: [
                  const Text('📦', style: TextStyle(fontSize: 22)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Packing envió ${m.cantidad} bines — ${m.placaTrailer}',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                                color: AppColors.verdeOscuro)),
                        const Text('Confirma cuando llegue físicamente.',
                            style: TextStyle(fontSize: 11, color: AppColors.grisMedio)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => onMarcarRecibido(m.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.verdeMedio,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text('Recibido',
                          style: TextStyle(color: Colors.white, fontSize: 12,
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
            )),
            const SizedBox(height: 4),
          ],
        );
      },
    );
  }
}