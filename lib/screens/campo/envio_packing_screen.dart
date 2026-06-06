// lib/screens/campo/envio_packing_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme.dart';
import '../../models/trabajador.dart';
import '../../models/inventario.dart';
import '../../services/inventario_service.dart';
import '../../services/movimiento_service.dart';

class EnvioPackingScreen extends StatefulWidget {
  final Trabajador trabajador;
  const EnvioPackingScreen({super.key, required this.trabajador});

  @override
  State<EnvioPackingScreen> createState() => _EnvioPackingScreenState();
}

class _EnvioPackingScreenState extends State<EnvioPackingScreen> {
  final _movimientoService  = MovimientoService();
  final _inventarioService  = InventarioService();
  final _placaController    = TextEditingController();
  final _cantidadController = TextEditingController(text: '1');

  String _tipoBines = 'exportable';
  bool _enviando    = false;
  Inventario? _inventario;

  @override
  void initState() {
    super.initState();
    _cargarInventario();
  }

  @override
  void dispose() {
    _placaController.dispose();
    _cantidadController.dispose();
    super.dispose();
  }

  Future<void> _cargarInventario() async {
    if (widget.trabajador.sectorId == null) return;
    final inv = await _inventarioService.obtenerInventario(widget.trabajador.sectorId!);
    if (mounted) setState(() => _inventario = inv);
  }

  int get _cantidadActual => int.tryParse(_cantidadController.text) ?? 0;

  int get _stockDisponible {
    if (_inventario == null) return 0;
    switch (_tipoBines) {
      case 'exportable':   return _inventario!.exportables;
      case 'descarte':     return _inventario!.descarte;
      case 'deshidratado': return _inventario!.deshidratado;
      default: return 0;
    }
  }

  int get _maxPermitido {
    if (_tipoBines == 'exportable') return _stockDisponible.clamp(0, 60);
    return _stockDisponible;
  }

  bool get _cantidadValida =>
      _cantidadActual > 0 && _cantidadActual <= _maxPermitido;

  bool get _puedeEnviar =>
      _placaController.text.trim().isNotEmpty &&
      _cantidadValida &&
      !_enviando;

  String? get _errorCantidad {
    if (_cantidadController.text.isEmpty) return null;
    if (_cantidadActual <= 0) return 'La cantidad debe ser mayor a 0';
    if (_tipoBines == 'exportable' && _cantidadActual > 60)
      return 'Máximo 60 bines exportables por trailer';
    if (_cantidadActual > _stockDisponible)
      return 'Solo hay $_stockDisponible disponibles en el sector';
    return null;
  }

  Future<void> _confirmarEnvio() async {
    if (!_puedeEnviar) return;

    setState(() => _enviando = true);
    try {
      await _movimientoService.registrarEnvioCampoPacking(
        sectorId:     widget.trabajador.sectorId!,
        modulo:       widget.trabajador.modulo ?? '',
        placa:        _placaController.text.trim().toUpperCase(),
        tipoBines:    _tipoBines,
        cantidad:     _cantidadActual,
        trabajadorId: widget.trabajador.id,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Envío registrado correctamente'),
            backgroundColor: AppColors.verdeMedio,
          ),
        );
        Navigator.of(context).pop();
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
      if (mounted) setState(() => _enviando = false);
    }
  }

  Widget _buildTipoBinesSelector() {
    final tipos = [
      {'valor': 'exportable',   'label': 'Exportable'},
      {'valor': 'descarte',     'label': 'Descarte'},
      {'valor': 'deshidratado', 'label': 'Deshid.'},
    ];

    return Row(
      children: tipos.map((t) {
        final seleccionado = _tipoBines == t['valor'];
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() {
              _tipoBines = t['valor']!;
              _cantidadController.text = '1';
            }),
            child: Container(
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: seleccionado ? AppColors.verdeOscuro : AppColors.grisClaro,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Text(
                t['label']!,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: seleccionado ? Colors.white : AppColors.grisMedio,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.grisClaro,
      appBar: AppBar(
        backgroundColor: AppColors.verdeOscuro,
        title: const Text('Envío a Packing'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // Placa
                    const Text('PLACA DEL TRAILER',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500,
                            color: AppColors.grisMedio, letterSpacing: 0.5)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _placaController,
                      textCapitalization: TextCapitalization.characters,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700,
                          letterSpacing: 2, color: AppColors.verdeOscuro),
                      decoration: const InputDecoration(hintText: 'Ej: ABC-123'),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 16),

                    // Tipo de bines
                    const Text('TIPO DE BINES',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500,
                            color: AppColors.grisMedio, letterSpacing: 0.5)),
                    const SizedBox(height: 6),
                    _buildTipoBinesSelector(),
                    const SizedBox(height: 16),

                    // Cantidad — campo de texto directo
                    const Text('CANTIDAD DE BINES',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500,
                            color: AppColors.grisMedio, letterSpacing: 0.5)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _cantidadController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: const TextStyle(
                          fontSize: 28, fontWeight: FontWeight.w700,
                          color: AppColors.verdeOscuro),
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        hintText: '0',
                        hintStyle: const TextStyle(fontSize: 28, color: AppColors.grisBorde),
                        filled: true,
                        fillColor: AppColors.grisClaro,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: _errorCantidad != null
                                ? AppColors.rojo
                                : AppColors.grisBorde,
                            width: 1.5,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: _errorCantidad != null
                                ? AppColors.rojo
                                : AppColors.grisBorde,
                            width: 1.5,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: _errorCantidad != null
                                ? AppColors.rojo
                                : AppColors.verdeAcento,
                            width: 1.5,
                          ),
                        ),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 8),

                    // Info de stock y errores
                    if (_errorCantidad != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.rojoClaro,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline, size: 14, color: AppColors.rojo),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(_errorCantidad!,
                                  style: const TextStyle(fontSize: 11, color: AppColors.rojo)),
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.ambarClaro,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline, size: 14,
                                color: Color(0xFFE65100)),
                            const SizedBox(width: 6),
                            Text(
                              _tipoBines == 'exportable'
                                  ? 'Máx. 60 por trailer · Disponibles: ${_inventario?.exportables ?? "—"}'
                                  : 'Disponibles: $_stockDisponible',
                              style: const TextStyle(fontSize: 11, color: Color(0xFFE65100)),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 4),

            // Botón confirmar
            SizedBox(
              width: double.infinity,
              height: 52,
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
                    : const Text('Confirmar envío',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 10),

            // Botón cancelar
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.grisMedio,
                  side: const BorderSide(color: AppColors.grisBorde),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Cancelar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}