// lib/screens/admin/ajuste_inventario_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme.dart';
import '../../models/trabajador.dart';
import '../../models/sector.dart';
import '../../models/inventario.dart';
import '../../main.dart';

class AjusteInventarioScreen extends StatefulWidget {
  final Trabajador trabajador;
  final Sector sector;
  final Inventario inventario;

  const AjusteInventarioScreen({
    super.key,
    required this.trabajador,
    required this.sector,
    required this.inventario,
  });

  @override
  State<AjusteInventarioScreen> createState() => _AjusteInventarioScreenState();
}

class _AjusteInventarioScreenState extends State<AjusteInventarioScreen> {
  late TextEditingController _expoCtrl;
  late TextEditingController _descCtrl;
  late TextEditingController _deshiCtrl;
  late TextEditingController _vaciosCtrl;

  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final inv    = widget.inventario;
    _expoCtrl    = TextEditingController(text: '${inv.exportables}');
    _descCtrl    = TextEditingController(text: '${inv.descarte}');
    _deshiCtrl   = TextEditingController(text: '${inv.deshidratado}');
    _vaciosCtrl  = TextEditingController(text: '${inv.binesVacios}');
  }

  @override
  void dispose() {
    _expoCtrl.dispose();
    _descCtrl.dispose();
    _deshiCtrl.dispose();
    _vaciosCtrl.dispose();
    super.dispose();
  }

  int get _expoVal  => int.tryParse(_expoCtrl.text)  ?? 0;
  int get _descVal  => int.tryParse(_descCtrl.text)  ?? 0;
  int get _deshiVal => int.tryParse(_deshiCtrl.text) ?? 0;
  int get _vaciosVal => int.tryParse(_vaciosCtrl.text) ?? 0;
  int get _vaciosDisp => _vaciosVal - (_expoVal + _descVal + _deshiVal);

  Future<void> _guardar() async {
    if (_vaciosDisp < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Los bines vacíos no pueden ser menores al total de bines llenos.'),
          backgroundColor: AppColors.rojo,
        ),
      );
      return;
    }

    setState(() => _guardando = true);
    try {
      await supabase.rpc('ajustar_inventario', params: {
        'p_sector_id':     widget.sector.id,
        'p_exportables':   _expoVal,
        'p_descarte':      _descVal,
        'p_deshidratado':  _deshiVal,
        'p_bines_vacios':  _vaciosVal,
        'p_trabajador_id': widget.trabajador.id,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Inventario ajustado correctamente'),
            backgroundColor: AppColors.verdeMedio,
          ),
        );
        Navigator.pop(context);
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

  Widget _buildCampo({
    required String label,
    required TextEditingController ctrl,
    required Color color,
    String? descripcion,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500,
                color: AppColors.grisMedio, letterSpacing: 0.5)),
        if (descripcion != null)
          Text(descripcion,
              style: const TextStyle(fontSize: 10, color: AppColors.grisMedio)),
        const SizedBox(height: 6),
        TextFormField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: color),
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
        title: Text('Ajustar · ${widget.sector.codigo}'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // Aviso
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.ambarClaro,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.ambar.withOpacity(0.5)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: Color(0xFFE65100), size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Este ajuste sobreescribe los valores actuales del inventario. Úsalo solo para correcciones.',
                      style: TextStyle(fontSize: 12, color: Color(0xFFE65100)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${widget.sector.codigo} — ${widget.sector.nombre}',
                        style: const TextStyle(fontSize: 14,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 16),

                    // Bines vacíos (total)
                    _buildCampo(
                      label: 'BINES VACÍOS (TOTAL)',
                      descripcion: 'Total físico en el sector',
                      ctrl: _vaciosCtrl,
                      color: AppColors.verdeMedio,
                    ),
                    const SizedBox(height: 14),

                    const Divider(),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text('BINES LLENOS',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                              color: AppColors.verdeOscuro, letterSpacing: 0.5)),
                    ),

                    // Los tres tipos en fila
                    Row(
                      children: [
                        Expanded(child: _buildCampo(
                            label: 'EXPORTABLE',
                            ctrl: _expoCtrl,
                            color: AppColors.verdeOscuro)),
                        const SizedBox(width: 10),
                        Expanded(child: _buildCampo(
                            label: 'DESCARTE',
                            ctrl: _descCtrl,
                            color: const Color(0xFFE65100))),
                        const SizedBox(width: 10),
                        Expanded(child: _buildCampo(
                            label: 'DESHID.',
                            ctrl: _deshiCtrl,
                            color: AppColors.azul)),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Preview vacíos disponibles
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _vaciosDisp < 0
                            ? AppColors.rojoClaro
                            : AppColors.verdeClaro,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Vacíos disponibles resultantes:',
                              style: TextStyle(fontSize: 12,
                                  color: _vaciosDisp < 0
                                      ? AppColors.rojo
                                      : AppColors.verdeOscuro)),
                          Text('$_vaciosDisp',
                              style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: _vaciosDisp < 0
                                      ? AppColors.rojo
                                      : AppColors.verdeMedio)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _guardando || _vaciosDisp < 0 ? null : _guardar,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Guardar ajuste',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _vaciosDisp < 0
                      ? AppColors.grisBorde
                      : AppColors.verdeMedio,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}