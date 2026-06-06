// lib/screens/campo/seleccion_sector_screen.dart

import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../models/trabajador.dart';
import '../../models/sector.dart';
import '../../services/inventario_service.dart';
import '../../main.dart';
import 'campo_home_screen.dart';

class SeleccionSectorScreen extends StatefulWidget {
  final Trabajador trabajador;
  const SeleccionSectorScreen({super.key, required this.trabajador});

  @override
  State<SeleccionSectorScreen> createState() => _SeleccionSectorScreenState();
}

class _SeleccionSectorScreenState extends State<SeleccionSectorScreen> {
  final _inventarioService = InventarioService();
  final _moduloController  = TextEditingController();

  List<Sector> _sectores      = [];
  Sector? _sectorSeleccionado;
  bool _cargando              = true;
  bool _guardando             = false;

  @override
  void initState() {
    super.initState();
    _cargarSectores();
  }

  @override
  void dispose() {
    _moduloController.dispose();
    super.dispose();
  }

  Future<void> _cargarSectores() async {
    setState(() => _cargando = true);
    final sectores = await _inventarioService.obtenerSectores();
    if (mounted) {
      setState(() {
        _sectores             = sectores;
        _sectorSeleccionado   = sectores.isNotEmpty ? sectores.first : null;
        _cargando             = false;
      });
    }
  }

  bool get _puedeIngresar =>
      _sectorSeleccionado != null &&
      _moduloController.text.trim().isNotEmpty &&
      !_guardando;

  Future<void> _ingresar() async {
    if (!_puedeIngresar) return;
    setState(() => _guardando = true);

    try {
      // Actualizar sector y módulo del trabajador en Supabase
      await supabase.from('trabajadores').update({
        'sector_id': _sectorSeleccionado!.id,
        'modulo':    _moduloController.text.trim().toUpperCase(),
      }).eq('id', widget.trabajador.id);

      // Crear trabajador actualizado con el nuevo sector y módulo
      final trabajadorActualizado = Trabajador(
        id:       widget.trabajador.id,
        nombre:   widget.trabajador.nombre,
        dni:      widget.trabajador.dni,
        rol:      widget.trabajador.rol,
        sectorId: _sectorSeleccionado!.id,
        modulo:   _moduloController.text.trim().toUpperCase(),
        activo:   widget.trabajador.activo,
      );

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => CampoHomeScreen(trabajador: trabajadorActualizado),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.rojo,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.grisClaro,
      body: SafeArea(
        child: Column(
          children: [

            // ── Header verde ──
            Container(
              width: double.infinity,
              color: AppColors.verdeOscuro,
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42, height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.verdeAcento,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.grid_view_rounded,
                            color: Colors.white, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.trabajador.nombre,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700)),
                          const Text('Auxiliar de Campo',
                              style: TextStyle(
                                  color: AppColors.verdeSutil, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text('¿En qué sector trabajas hoy?',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  const Text('Selecciona tu sector y módulo para este turno.',
                      style: TextStyle(
                          color: AppColors.verdeSutil, fontSize: 13)),
                ],
              ),
            ),

            // ── Formulario ──
            Expanded(
              child: _cargando
                  ? const Center(
                      child: CircularProgressIndicator(
                          color: AppColors.verdeMedio))
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [

                          // Selector de sector
                          const Text('SECTOR',
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.grisMedio,
                                  letterSpacing: 0.5)),
                          const SizedBox(height: 8),

                          // Tarjetas de sector
                          ...(_sectores.map((sector) {
                            final seleccionado =
                                _sectorSeleccionado?.id == sector.id;
                            return GestureDetector(
                              onTap: () => setState(
                                  () => _sectorSeleccionado = sector),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: seleccionado
                                      ? AppColors.verdeClaro
                                      : AppColors.blanco,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: seleccionado
                                        ? AppColors.verdeAcento
                                        : AppColors.grisBorde,
                                    width: seleccionado ? 2 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40, height: 40,
                                      decoration: BoxDecoration(
                                        color: seleccionado
                                            ? AppColors.verdeMedio
                                            : AppColors.grisClaro,
                                        borderRadius:
                                            BorderRadius.circular(10),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(sector.codigo,
                                          style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: seleccionado
                                                  ? Colors.white
                                                  : AppColors.grisMedio)),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(sector.nombre,
                                              style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                  color: seleccionado
                                                      ? AppColors.verdeOscuro
                                                      : const Color(
                                                          0xFF212121))),
                                          if (sector.ubicacion != null)
                                            Text(sector.ubicacion!,
                                                style: const TextStyle(
                                                    fontSize: 11,
                                                    color:
                                                        AppColors.grisMedio)),
                                        ],
                                      ),
                                    ),
                                    if (seleccionado)
                                      const Icon(Icons.check_circle,
                                          color: AppColors.verdeMedio,
                                          size: 22),
                                  ],
                                ),
                              ),
                            );
                          })),

                          const SizedBox(height: 16),

                          // Módulo
                          const Text('MÓDULO',
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.grisMedio,
                                  letterSpacing: 0.5)),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _moduloController,
                            textCapitalization: TextCapitalization.characters,
                            style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: AppColors.verdeOscuro,
                                letterSpacing: 4),
                            textAlign: TextAlign.center,
                            decoration: const InputDecoration(
                              hintText: 'Ej: A',
                              hintStyle: TextStyle(
                                  fontSize: 22,
                                  letterSpacing: 0,
                                  color: AppColors.grisBorde),
                              filled: true,
                              fillColor: AppColors.blanco,
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 24),

                          // Botón ingresar
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton(
                              onPressed: _puedeIngresar ? _ingresar : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _puedeIngresar
                                    ? AppColors.verdeMedio
                                    : AppColors.grisBorde,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                                elevation: 0,
                              ),
                              child: _guardando
                                  ? const SizedBox(
                                      width: 22, height: 22,
                                      child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2.5))
                                  : const Text('Ingresar al turno',
                                      style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600)),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}