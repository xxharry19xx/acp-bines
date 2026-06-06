// lib/screens/admin/reportes_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/theme.dart';
import '../../models/trabajador.dart';
import '../../services/reporte_service.dart';
import '../../main.dart';

class ReportesScreen extends StatefulWidget {
  final Trabajador trabajador;
  const ReportesScreen({super.key, required this.trabajador});

  @override
  State<ReportesScreen> createState() => _ReportesScreenState();
}

class _ReportesScreenState extends State<ReportesScreen> {
  final _reporteService = ReporteService();

  bool _generandoPDF   = false;
  bool _generandoExcel = false;
  Map<String, dynamic>? _resumen;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarResumen();
  }

  Future<void> _cargarResumen() async {
    setState(() => _cargando = true);
    try {
      final hoy    = DateTime.now();
      final inicio = DateTime(hoy.year, hoy.month, hoy.day).toIso8601String();

      final movs = await supabase
          .from('movimientos')
          .select()
          .gte('created_at', inicio);

      final prod = await supabase
          .from('registro_produccion')
          .select()
          .gte('created_at', inicio);

      final movsCP = (movs as List).where(
          (m) => m['tipo'] == 'envio_campo_packing').toList();
      final movsPC = (movs).where(
          (m) => m['tipo'] == 'envio_packing_campo').toList();

      if (mounted) {
        setState(() {
          _resumen = {
            'total_viajes':      movs.length,
            'viajes_cp':         movsCP.length,
            'viajes_pc':         movsPC.length,
            'bines_a_packing':   movsCP.fold(0, (s, m) => s + (m['cantidad'] as int)),
            'bines_a_campo':     movsPC.fold(0, (s, m) => s + (m['cantidad'] as int)),
            'registros_prod':    (prod as List).length,
            'total_exportables': prod.fold(0, (s, p) => s + (p['exportables'] as int)),
            'total_descarte':    prod.fold(0, (s, p) => s + (p['descarte'] as int)),
            'total_deshidratado':prod.fold(0, (s, p) => s + (p['deshidratado'] as int)),
          };
          _cargando = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _generarPDF() async {
    setState(() => _generandoPDF = true);
    try {
      final file = await _reporteService.generarPDF();
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Reporte diario ACP Bines · ${DateFormat('dd/MM/yyyy').format(DateTime.now())}',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error generando PDF: $e'),
              backgroundColor: AppColors.rojo),
        );
      }
    } finally {
      if (mounted) setState(() => _generandoPDF = false);
    }
  }

  Future<void> _generarExcel() async {
    setState(() => _generandoExcel = true);
    try {
      final file = await _reporteService.generarExcel();
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Reporte Excel ACP Bines · ${DateFormat('dd/MM/yyyy').format(DateTime.now())}',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error generando Excel: $e'),
              backgroundColor: AppColors.rojo),
        );
      }
    } finally {
      if (mounted) setState(() => _generandoExcel = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hoy = DateFormat('dd MMM yyyy', 'es').format(DateTime.now());
    final turno = DateTime.now().hour < 14 ? 'Mañana' : 'Tarde';

    return Scaffold(
      backgroundColor: AppColors.grisClaro,
      appBar: AppBar(
        backgroundColor: AppColors.verdeOscuro,
        title: const Text('Reportes'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _cargarResumen,
          ),
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator(color: AppColors.verdeMedio))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [

                // ── Header del día ──
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.verdeOscuro,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined,
                          color: AppColors.verdeSutil, size: 20),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(hoy,
                              style: const TextStyle(color: Colors.white,
                                  fontSize: 16, fontWeight: FontWeight.w700)),
                          Text('Turno $turno',
                              style: const TextStyle(
                                  color: AppColors.verdeSutil, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ── Resumen del día ──
                const Text('RESUMEN DEL DÍA',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                        color: AppColors.verdeOscuro, letterSpacing: 0.5)),
                const SizedBox(height: 8),

                if (_resumen != null) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          _FilaResumen(
                              label: 'Total viajes del día',
                              valor: '${_resumen!['total_viajes']}',
                              icono: Icons.local_shipping_outlined,
                              color: AppColors.verdeOscuro),
                          const Divider(height: 16),
                          _FilaResumen(
                              label: 'Viajes Campo → Packing',
                              valor: '${_resumen!['viajes_cp']} viajes · ${_resumen!['bines_a_packing']} bines',
                              icono: Icons.upload_rounded,
                              color: AppColors.verdeMedio),
                          const Divider(height: 16),
                          _FilaResumen(
                              label: 'Viajes Packing → Campo',
                              valor: '${_resumen!['viajes_pc']} viajes · ${_resumen!['bines_a_campo']} bines',
                              icono: Icons.download_rounded,
                              color: AppColors.azul),
                          const Divider(height: 16),
                          _FilaResumen(
                              label: 'Registros de producción',
                              valor: '${_resumen!['registros_prod']}',
                              icono: Icons.add_chart_outlined,
                              color: AppColors.verdeOscuro),
                          const Divider(height: 16),
                          _FilaResumen(
                              label: 'Exportables producidos',
                              valor: '${_resumen!['total_exportables']} bines',
                              icono: Icons.inventory_2_outlined,
                              color: AppColors.verdeAcento),
                          const Divider(height: 16),
                          _FilaResumen(
                              label: 'Descarte + Deshidratado',
                              valor: '${(_resumen!['total_descarte'] as int) + (_resumen!['total_deshidratado'] as int)} bines',
                              icono: Icons.delete_outline,
                              color: const Color(0xFFE65100)),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),

                // ── Botones de exportación ──
                const Text('EXPORTAR REPORTE',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                        color: AppColors.verdeOscuro, letterSpacing: 0.5)),
                const SizedBox(height: 8),

                // PDF
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 40, height: 40,
                              decoration: BoxDecoration(
                                color: AppColors.rojoClaro,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.picture_as_pdf_outlined,
                                  color: AppColors.rojo, size: 22),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Reporte PDF',
                                      style: TextStyle(fontSize: 14,
                                          fontWeight: FontWeight.w600)),
                                  Text('Resumen ejecutivo · inventario · movimientos',
                                      style: TextStyle(fontSize: 11,
                                          color: AppColors.grisMedio)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: ElevatedButton.icon(
                            onPressed: _generandoPDF ? null : _generarPDF,
                            icon: _generandoPDF
                                ? const SizedBox(width: 16, height: 16,
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2))
                                : const Icon(Icons.download_outlined),
                            label: Text(_generandoPDF
                                ? 'Generando...' : 'Generar y compartir PDF'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.rojo,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                              elevation: 0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Excel
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 40, height: 40,
                              decoration: BoxDecoration(
                                color: AppColors.verdeClaro,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.table_chart_outlined,
                                  color: AppColors.verdeMedio, size: 22),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Reporte Excel',
                                      style: TextStyle(fontSize: 14,
                                          fontWeight: FontWeight.w600)),
                                  Text('4 hojas · movimientos · producción · resumen · totales',
                                      style: TextStyle(fontSize: 11,
                                          color: AppColors.grisMedio)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: ElevatedButton.icon(
                            onPressed: _generandoExcel ? null : _generarExcel,
                            icon: _generandoExcel
                                ? const SizedBox(width: 16, height: 16,
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2))
                                : const Icon(Icons.download_outlined),
                            label: Text(_generandoExcel
                                ? 'Generando...' : 'Generar y compartir Excel'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.verdeMedio,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                              elevation: 0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
    );
  }
}

class _FilaResumen extends StatelessWidget {
  final String label;
  final String valor;
  final IconData icono;
  final Color color;

  const _FilaResumen({
    required this.label,
    required this.valor,
    required this.icono,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icono, size: 18, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Text(label,
              style: const TextStyle(fontSize: 13, color: Color(0xFF424242))),
        ),
        Text(valor,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                color: color)),
      ],
    );
  }
}