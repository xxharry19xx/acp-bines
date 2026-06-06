// lib/screens/admin/admin_home_screen.dart

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme.dart';
import '../../models/trabajador.dart';
import '../../models/inventario.dart';
import '../../models/sector.dart';
import '../../models/alerta.dart';
import '../../services/inventario_service.dart';
import '../../services/alerta_service.dart';
import '../../services/auth_service.dart';
import '../login_screen.dart';
import '../campo/registro_produccion_screen.dart';
import 'usuarios_screen.dart';
import 'configuracion_screen.dart';
import 'ajuste_inventario_screen.dart';
import 'reportes_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  final Trabajador trabajador;
  const AdminHomeScreen({super.key, required this.trabajador});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  final _inventarioService = InventarioService();
  final _alertaService     = AlertaService();
  final _authService       = AuthService();

  List<Sector> _sectores              = [];
  Map<String, Inventario> _inventarios = {};
  List<Alerta> _alertas               = [];
  bool _cargando                      = true;
  int _alertasNoLeidas                = 0;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() => _cargando = true);
    try {
      final sectores = await _inventarioService.obtenerSectores();
      final alertas  = await _alertaService.obtenerAlertas();

      final Map<String, Inventario> inventarios = {};
      for (final s in sectores) {
        final inv = await _inventarioService.obtenerInventario(s.id);
        if (inv != null) inventarios[s.id] = inv;
      }

      if (mounted) {
        setState(() {
          _sectores        = sectores;
          _inventarios     = inventarios;
          _alertas         = alertas;
          _alertasNoLeidas = alertas.where((a) => !a.leida).length;
          _cargando        = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _cargando = false);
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

  Color _colorVacios(Inventario inv, Sector sector) {
    final disp = inv.binesVaciosDisponibles;
    if (disp >= sector.umbralMinimoVacios * 1.5) return AppColors.verdeAcento;
    if (disp >= sector.umbralMinimoVacios) return AppColors.ambar;
    return AppColors.rojo;
  }

  void _abrirRegistroProduccion(Sector sector) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RegistroProduccionScreen(
          trabajador: widget.trabajador,
          esAdmin: true,
          sectorIdAdmin: sector.id,
        ),
      ),
    );
    _cargarDatos();
  }

  void _abrirAjusteInventario(Sector sector, Inventario inv) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AjusteInventarioScreen(
          trabajador: widget.trabajador,
          sector: sector,
          inventario: inv,
        ),
      ),
    );
    _cargarDatos();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.grisClaro,
      appBar: AppBar(
        backgroundColor: AppColors.verdeOscuro,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.trabajador.nombre,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600,
                    color: Colors.white)),
            const Text('Panel Administrador',
                style: TextStyle(fontSize: 11, color: AppColors.verdeSutil)),
          ],
        ),
        actions: [
          // Badge alertas
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined, color: Colors.white),
                onPressed: () => _mostrarAlertas(context),
              ),
              if (_alertasNoLeidas > 0)
                Positioned(
                  right: 8, top: 8,
                  child: Container(
                    width: 16, height: 16,
                    decoration: const BoxDecoration(
                        color: AppColors.rojo, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: Text('$_alertasNoLeidas',
                        style: const TextStyle(color: Colors.white, fontSize: 9,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.people_outline, color: Colors.white),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) =>
                    UsuariosScreen(trabajador: widget.trabajador))),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: Colors.white),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) =>
                    ConfiguracionScreen(trabajador: widget.trabajador))),
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: _cerrarSesion,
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

                  // ── Resumen general ──
                  _ResumenGeneral(inventarios: _inventarios),
                  const SizedBox(height: 16),

                  // ── Tarjetas por sector ──
                  const Text('INVENTARIO POR SECTOR',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                          color: AppColors.verdeOscuro, letterSpacing: 0.5)),
                  const SizedBox(height: 8),

                  ..._sectores.map((sector) {
                    final inv = _inventarios[sector.id];
                    if (inv == null) return const SizedBox.shrink();
                    return _SectorCard(
                      sector: sector,
                      inventario: inv,
                      colorIndicador: _colorVacios(inv, sector),
                      onRegistrarProduccion: () => _abrirRegistroProduccion(sector),
                      onAjustarInventario: () => _abrirAjusteInventario(sector, inv),
                    );
                  }),

                  const SizedBox(height: 8),

                  // ── Alertas recientes ──
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('ALERTAS RECIENTES',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                              color: AppColors.verdeOscuro, letterSpacing: 0.5)),
                      if (_alertasNoLeidas > 0)
                        GestureDetector(
                          onTap: _marcarTodasLeidas,
                          child: const Text('Marcar todas como leídas',
                              style: TextStyle(fontSize: 11,
                                  color: AppColors.verdeMedio)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _alertas.isEmpty
                      ? Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Center(child: Text('Sin alertas recientes',
                                style: TextStyle(color: AppColors.grisMedio,
                                    fontSize: 13))),
                          ),
                        )
                      : Card(
                          child: ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _alertas.take(10).length,
                            separatorBuilder: (_, __) => const Divider(height: 0.5),
                            itemBuilder: (_, i) => _FilaAlerta(
                              alerta: _alertas[i],
                              sector: _sectores.firstWhere(
                                (s) => s.id == _alertas[i].sectorId,
                                orElse: () =>
                                    Sector(id: '', nombre: '?', codigo: '?'),
                              ),
                              onMarcarLeida: () async {
                                await _alertaService.marcarLeida(_alertas[i].id);
                                _cargarDatos();
                              },
                            ),
                          ),
                        ),
                  const SizedBox(height: 16),

                  // ── Reportes ──
                  const Text('REPORTES',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                          color: AppColors.verdeOscuro, letterSpacing: 0.5)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) =>
                                  ReportesScreen(trabajador: widget.trabajador))),
                          icon: const Icon(Icons.assessment_outlined),
                          label: const Text('Ver reportes'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.verdeOscuro,
                            minimumSize: const Size(0, 48),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  void _mostrarAlertas(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.blanco,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _AlertasBottomSheet(
        alertas: _alertas,
        sectores: _sectores,
        onMarcarLeida: (id) async {
          await _alertaService.marcarLeida(id);
          _cargarDatos();
          if (mounted) Navigator.pop(context);
        },
      ),
    );
  }

  Future<void> _marcarTodasLeidas() async {
    for (final a in _alertas.where((a) => !a.leida)) {
      await _alertaService.marcarLeida(a.id);
    }
    _cargarDatos();
  }
}

// ── Resumen general ───────────────────────────────────────────────────────────
class _ResumenGeneral extends StatelessWidget {
  final Map<String, Inventario> inventarios;
  const _ResumenGeneral({required this.inventarios});

  @override
  Widget build(BuildContext context) {
    int totalExportables = 0;
    int totalVacios      = 0;
    int totalDescarte    = 0;

    for (final inv in inventarios.values) {
      totalExportables += inv.exportables;
      totalVacios      += inv.binesVaciosDisponibles;
      totalDescarte    += inv.descarte;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: AppColors.verdeOscuro,
          borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Hoy · ${DateFormat('dd MMM yyyy', 'es').format(DateTime.now())}',
              style: const TextStyle(color: AppColors.verdeSutil, fontSize: 11)),
          const SizedBox(height: 10),
          Row(
            children: [
              _StatItem(label: 'Exportables\ntotales',
                  valor: totalExportables, color: AppColors.verdeAcento),
              const SizedBox(width: 16),
              _StatItem(label: 'Vacíos\ndisponibles',
                  valor: totalVacios, color: Colors.white),
              const SizedBox(width: 16),
              _StatItem(label: 'Descarte\ntotal',
                  valor: totalDescarte, color: AppColors.ambar),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final int valor;
  final Color color;
  const _StatItem({required this.label, required this.valor, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$valor',
              style: TextStyle(color: color, fontSize: 28,
                  fontWeight: FontWeight.w700)),
          Text(label,
              style: const TextStyle(color: AppColors.verdeSutil,
                  fontSize: 10, height: 1.3)),
        ],
      ),
    );
  }
}

// ── Tarjeta de sector ─────────────────────────────────────────────────────────
class _SectorCard extends StatelessWidget {
  final Sector sector;
  final Inventario inventario;
  final Color colorIndicador;
  final VoidCallback onRegistrarProduccion;
  final VoidCallback onAjustarInventario;

  const _SectorCard({
    required this.sector,
    required this.inventario,
    required this.colorIndicador,
    required this.onRegistrarProduccion,
    required this.onAjustarInventario,
  });

  @override
  Widget build(BuildContext context) {
    final inv = inventario;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            // Header sector
            Row(
              children: [
                Container(width: 10, height: 10,
                    decoration: BoxDecoration(
                        color: colorIndicador, shape: BoxShape.circle)),
                const SizedBox(width: 8),
                Text('${sector.codigo} — ${sector.nombre}',
                    style: const TextStyle(fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF212121))),
                const Spacer(),
                Text('Umbral: ${sector.umbralMinimoVacios}',
                    style: const TextStyle(fontSize: 10,
                        color: AppColors.grisMedio)),
              ],
            ),
            const SizedBox(height: 10),

            // Métricas
            Row(
              children: [
                _MiniMetrica(label: 'Exportables',
                    valor: inv.exportables, color: AppColors.verdeOscuro),
                _MiniMetrica(label: 'Descarte',
                    valor: inv.descarte, color: const Color(0xFFE65100)),
                _MiniMetrica(label: 'Deshidratado',
                    valor: inv.deshidratado, color: AppColors.azul),
                _MiniMetrica(label: 'Vacíos disp.',
                    valor: inv.binesVaciosDisponibles,
                    color: colorIndicador, destacado: true),
              ],
            ),
            const SizedBox(height: 10),

            // Botones de acción
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: onRegistrarProduccion,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.verdeOscuro,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_chart_outlined,
                              size: 16, color: Colors.white),
                          SizedBox(width: 6),
                          Text('Registrar producción',
                              style: TextStyle(fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    onTap: onAjustarInventario,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.grisClaro,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.grisBorde),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.tune_outlined,
                              size: 16, color: AppColors.grisMedio),
                          SizedBox(width: 6),
                          Text('Ajustar inventario',
                              style: TextStyle(fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.grisMedio)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniMetrica extends StatelessWidget {
  final String label;
  final int valor;
  final Color color;
  final bool destacado;
  const _MiniMetrica({required this.label, required this.valor,
      required this.color, this.destacado = false});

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
            Text('$valor', style: TextStyle(fontSize: 18,
                fontWeight: FontWeight.w700, color: color)),
            Text(label, style: const TextStyle(fontSize: 9,
                color: AppColors.grisMedio), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

// ── Fila de alerta ────────────────────────────────────────────────────────────
class _FilaAlerta extends StatelessWidget {
  final Alerta alerta;
  final Sector sector;
  final VoidCallback onMarcarLeida;
  const _FilaAlerta({required this.alerta, required this.sector,
      required this.onMarcarLeida});

  @override
  Widget build(BuildContext context) {
    final esVacios  = alerta.tipo == TipoAlerta.vaciosEscasos;
    final hora      = DateFormat('HH:mm').format(alerta.createdAt.toLocal());
    final bgColor   = alerta.leida
        ? AppColors.blanco
        : (esVacios ? AppColors.rojoClaro : AppColors.ambarClaro);
    final iconColor = esVacios ? AppColors.rojo : const Color(0xFFE65100);

    return Container(
      color: bgColor,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(esVacios
              ? Icons.warning_amber_rounded
              : Icons.inventory_2_outlined,
              color: iconColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(alerta.mensaje,
                    style: TextStyle(fontSize: 12,
                        fontWeight: alerta.leida
                            ? FontWeight.w400 : FontWeight.w600,
                        color: const Color(0xFF212121))),
                const SizedBox(height: 2),
                Text('${sector.codigo} · $hora',
                    style: const TextStyle(fontSize: 10,
                        color: AppColors.grisMedio)),
              ],
            ),
          ),
          if (!alerta.leida)
            GestureDetector(
              onTap: onMarcarLeida,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: AppColors.verdeClaro,
                    borderRadius: BorderRadius.circular(6)),
                child: const Text('Leída',
                    style: TextStyle(fontSize: 10, color: AppColors.verdeMedio,
                        fontWeight: FontWeight.w600)),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Bottom sheet alertas ──────────────────────────────────────────────────────
class _AlertasBottomSheet extends StatelessWidget {
  final List<Alerta> alertas;
  final List<Sector> sectores;
  final Function(String) onMarcarLeida;
  const _AlertasBottomSheet({required this.alertas, required this.sectores,
      required this.onMarcarLeida});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 12),
        Container(width: 40, height: 4,
            decoration: BoxDecoration(color: AppColors.grisBorde,
                borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 12),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            Text('Centro de alertas',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          ]),
        ),
        const Divider(),
        Expanded(
          child: alertas.isEmpty
              ? const Center(child: Text('Sin alertas',
                  style: TextStyle(color: AppColors.grisMedio)))
              : ListView.separated(
                  itemCount: alertas.length,
                  separatorBuilder: (_,_) => const Divider(height: 0.5),
                  itemBuilder: (_, i) => _FilaAlerta(
                    alerta: alertas[i],
                    sector: sectores.firstWhere(
                      (s) => s.id == alertas[i].sectorId,
                      orElse: () => Sector(id: '', nombre: '?', codigo: '?'),
                    ),
                    onMarcarLeida: () => onMarcarLeida(alertas[i].id),
                  ),
                ),
        ),
      ],
    );
  }
}