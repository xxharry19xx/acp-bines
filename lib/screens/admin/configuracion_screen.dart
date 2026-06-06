// lib/screens/admin/configuracion_screen.dart

import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../models/trabajador.dart';
import '../../models/sector.dart';
import '../../services/inventario_service.dart';
import '../../main.dart';

class ConfiguracionScreen extends StatefulWidget {
  final Trabajador trabajador;
  const ConfiguracionScreen({super.key, required this.trabajador});

  @override
  State<ConfiguracionScreen> createState() => _ConfiguracionScreenState();
}

class _ConfiguracionScreenState extends State<ConfiguracionScreen> {
  final _inventarioService = InventarioService();
  List<Sector> _sectores   = [];
  bool _cargando           = true;

  @override
  void initState() {
    super.initState();
    _cargarSectores();
  }

  Future<void> _cargarSectores() async {
    setState(() => _cargando = true);
    final sectores = await _inventarioService.obtenerSectores();
    if (mounted) setState(() { _sectores = sectores; _cargando = false; });
  }

  void _editarUmbral(Sector sector, String campo) {
    final ctrl = TextEditingController(
      text: campo == 'vacios'
          ? sector.umbralMinimoVacios.toString()
          : sector.umbralExportables.toString(),
    );

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(
          campo == 'vacios' ? 'Mín. bines vacíos' : 'Exportables para alerta',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${sector.codigo} — ${sector.nombre}',
                style: const TextStyle(fontSize: 13, color: AppColors.grisMedio)),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              autofocus: true,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.verdeOscuro),
              decoration: const InputDecoration(hintText: '20'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar', style: TextStyle(color: AppColors.grisMedio)),
          ),
          ElevatedButton(
            onPressed: () async {
              final valor = int.tryParse(ctrl.text.trim());
              if (valor == null || valor < 1) return;

              final data = campo == 'vacios'
                  ? {'umbral_minimo_vacios': valor}
                  : {'umbral_exportables': valor};

              await supabase.from('sectores').update(data).eq('id', sector.id);
              if (mounted) {
                Navigator.pop(context);
                _cargarSectores();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('✅ Umbral actualizado'),
                      backgroundColor: AppColors.verdeMedio),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.verdeMedio),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.grisClaro,
      appBar: AppBar(
        backgroundColor: AppColors.verdeOscuro,
        title: const Text('Configuración'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator(color: AppColors.verdeMedio))
          : RefreshIndicator(
              onRefresh: _cargarSectores,
              color: AppColors.verdeMedio,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text('UMBRALES DE ALERTA POR SECTOR',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                          color: AppColors.verdeOscuro, letterSpacing: 0.5)),
                  const SizedBox(height: 4),
                  const Text(
                    'El sistema dispara notificaciones al admin cuando el inventario cruza estos umbrales.',
                    style: TextStyle(fontSize: 12, color: AppColors.grisMedio),
                  ),
                  const SizedBox(height: 12),

                  ..._sectores.map((sector) => Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${sector.codigo} — ${sector.nombre}',
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 12),

                              // Umbral vacíos
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text('Mín. bines vacíos',
                                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                                        const Text('Alerta si vacíos disponibles < N',
                                            style: TextStyle(fontSize: 10, color: AppColors.grisMedio)),
                                      ],
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () => _editarUmbral(sector, 'vacios'),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: AppColors.grisClaro,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: AppColors.grisBorde),
                                      ),
                                      child: Row(
                                        children: [
                                          Text('${sector.umbralMinimoVacios}',
                                              style: const TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.verdeOscuro)),
                                          const SizedBox(width: 6),
                                          const Icon(Icons.edit_outlined,
                                              size: 14, color: AppColors.verdeAcento),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const Divider(height: 20),

                              // Umbral exportables
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text('Exportables para alerta',
                                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                                        const Text('Alerta si exportables > N',
                                            style: TextStyle(fontSize: 10, color: AppColors.grisMedio)),
                                      ],
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () => _editarUmbral(sector, 'exportables'),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: AppColors.grisClaro,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: AppColors.grisBorde),
                                      ),
                                      child: Row(
                                        children: [
                                          Text('${sector.umbralExportables}',
                                              style: const TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.verdeOscuro)),
                                          const SizedBox(width: 6),
                                          const Icon(Icons.edit_outlined,
                                              size: 14, color: AppColors.verdeAcento),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      )),
                ],
              ),
            ),
    );
  }
}