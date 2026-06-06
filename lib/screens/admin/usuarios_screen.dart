// lib/screens/admin/usuarios_screen.dart

import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../models/trabajador.dart';
import '../../models/sector.dart';
import '../../services/inventario_service.dart';
import '../../main.dart';

class UsuariosScreen extends StatefulWidget {
  final Trabajador trabajador;
  const UsuariosScreen({super.key, required this.trabajador});

  @override
  State<UsuariosScreen> createState() => _UsuariosScreenState();
}

class _UsuariosScreenState extends State<UsuariosScreen> {
  final _inventarioService = InventarioService();
  List<Trabajador> _trabajadores = [];
  List<Sector> _sectores         = [];
  bool _cargando                 = true;
  String _busqueda               = '';

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() => _cargando = true);
    try {
      final sectores = await _inventarioService.obtenerSectores();
      final response = await supabase
          .from('trabajadores')
          .select()
          .order('nombre');

      if (mounted) {
        setState(() {
          _sectores     = sectores;
          _trabajadores = (response as List).map((t) => Trabajador.fromMap(t)).toList();
          _cargando     = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _cargando = false);
    }
  }

  List<Trabajador> get _filtrados {
    if (_busqueda.isEmpty) return _trabajadores;
    final q = _busqueda.toLowerCase();
    return _trabajadores.where((t) =>
        t.nombre.toLowerCase().contains(q) || t.dni.contains(q)).toList();
  }

  void _abrirFormulario([Trabajador? editar]) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.blanco,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _FormularioTrabajador(
        sectores: _sectores,
        editar: editar,
        onGuardado: () {
          Navigator.pop(context);
          _cargarDatos();
        },
      ),
    );
  }

  String _labelRol(RolTrabajador rol) {
    switch (rol) {
      case RolTrabajador.admin:            return 'Admin';
      case RolTrabajador.auxiliarCampo:    return 'Aux. Campo';
      case RolTrabajador.auxiliarPacking:  return 'Aux. Packing';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.grisClaro,
      appBar: AppBar(
        backgroundColor: AppColors.verdeOscuro,
        title: const Text('Trabajadores'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_outlined, color: Colors.white),
            onPressed: () => _abrirFormulario(),
          ),
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator(color: AppColors.verdeMedio))
          : Column(
              children: [
                // Buscador
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    onChanged: (v) => setState(() => _busqueda = v),
                    decoration: InputDecoration(
                      hintText: 'Buscar por nombre o DNI...',
                      prefixIcon: const Icon(Icons.search, color: AppColors.grisMedio),
                      filled: true,
                      fillColor: AppColors.blanco,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.grisBorde),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppColors.grisBorde),
                      ),
                    ),
                  ),
                ),

                // Lista
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _cargarDatos,
                    color: AppColors.verdeMedio,
                    child: _filtrados.isEmpty
                        ? const Center(child: Text('Sin resultados'))
                        : Card(
                            margin: const EdgeInsets.symmetric(horizontal: 16),
                            child: ListView.separated(
                              itemCount: _filtrados.length,
                              separatorBuilder: (_, __) => const Divider(height: 0.5),
                              itemBuilder: (_, i) {
                                final t = _filtrados[i];
                                return ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                                  leading: CircleAvatar(
                                    backgroundColor: t.activo ? AppColors.verdeClaro : AppColors.rojoClaro,
                                    child: Text(
                                      t.nombre.substring(0, 1).toUpperCase(),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: t.activo ? AppColors.verdeMedio : AppColors.rojo,
                                      ),
                                    ),
                                  ),
                                  title: Text(t.nombre,
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                  subtitle: Text(
                                    '${_labelRol(t.rol)} · DNI: ${t.dni}',
                                    style: const TextStyle(fontSize: 11, color: AppColors.grisMedio),
                                  ),
                                  trailing: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: t.activo ? AppColors.verdeClaro : AppColors.rojoClaro,
                                      borderRadius: BorderRadius.circular(100),
                                    ),
                                    child: Text(
                                      t.activo ? 'Activo' : 'Inactivo',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w500,
                                        color: t.activo ? AppColors.verdeMedio : AppColors.rojo,
                                      ),
                                    ),
                                  ),
                                  onTap: () => _abrirFormulario(t),
                                );
                              },
                            ),
                          ),
                  ),
                ),
              ],
            ),
    );
  }
}

// ── Formulario crear / editar trabajador ──────────────────────────────────────
class _FormularioTrabajador extends StatefulWidget {
  final List<Sector> sectores;
  final Trabajador? editar;
  final VoidCallback onGuardado;

  const _FormularioTrabajador({
    required this.sectores,
    this.editar,
    required this.onGuardado,
  });

  @override
  State<_FormularioTrabajador> createState() => _FormularioTrabajadorState();
}

class _FormularioTrabajadorState extends State<_FormularioTrabajador> {
  final _nombreCtrl  = TextEditingController();
  final _dniCtrl     = TextEditingController();
  final _moduloCtrl  = TextEditingController();

  RolTrabajador _rol        = RolTrabajador.auxiliarCampo;
  Sector?       _sector;
  bool          _activo     = true;
  bool          _guardando  = false;

  @override
  void initState() {
    super.initState();
    if (widget.editar != null) {
      final t = widget.editar!;
      _nombreCtrl.text = t.nombre;
      _dniCtrl.text    = t.dni;
      _moduloCtrl.text = t.modulo ?? '';
      _rol             = t.rol;
      _activo          = t.activo;
      _sector = widget.sectores.firstWhere(
        (s) => s.id == t.sectorId,
        orElse: () => widget.sectores.isNotEmpty ? widget.sectores.first : Sector(id: '', nombre: '', codigo: ''),
      );
    } else {
      _sector = widget.sectores.isNotEmpty ? widget.sectores.first : null;
    }
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _dniCtrl.dispose();
    _moduloCtrl.dispose();
    super.dispose();
  }

  String _rolLabel(RolTrabajador r) {
    switch (r) {
      case RolTrabajador.admin:           return 'Administrador';
      case RolTrabajador.auxiliarCampo:   return 'Auxiliar de Campo';
      case RolTrabajador.auxiliarPacking: return 'Auxiliar de Packing';
    }
  }

  String _rolDb(RolTrabajador r) {
    switch (r) {
      case RolTrabajador.admin:           return 'admin';
      case RolTrabajador.auxiliarCampo:   return 'auxiliar_campo';
      case RolTrabajador.auxiliarPacking: return 'auxiliar_packing';
    }
  }

  Future<void> _guardar() async {
    final nombre = _nombreCtrl.text.trim();
    final dni    = _dniCtrl.text.trim();

    if (nombre.isEmpty || dni.length != 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nombre y DNI (8 dígitos) son obligatorios.'),
            backgroundColor: AppColors.rojo),
      );
      return;
    }

    setState(() => _guardando = true);
    try {
      final data = {
        'nombre':    nombre,
        'dni':       dni,
        'rol':       _rolDb(_rol),
        'sector_id': _rol == RolTrabajador.auxiliarCampo ? _sector?.id : null,
        'modulo':    _moduloCtrl.text.trim().isEmpty ? null : _moduloCtrl.text.trim(),
        'activo':    _activo,
      };

      if (widget.editar != null) {
        await supabase.from('trabajadores').update(data).eq('id', widget.editar!.id);
      } else {
        await supabase.from('trabajadores').insert(data);
      }

      widget.onGuardado();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString().replaceAll('Exception: ', '')}'),
              backgroundColor: AppColors.rojo),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final esEdicion = widget.editar != null;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(child: Container(width: 40, height: 4,
                decoration: BoxDecoration(color: AppColors.grisBorde, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 14),
            Text(esEdicion ? 'Editar trabajador' : 'Nuevo trabajador',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),

            // Nombre
            const Text('NOMBRE COMPLETO', style: TextStyle(fontSize: 11, color: AppColors.grisMedio, letterSpacing: 0.5)),
            const SizedBox(height: 6),
            TextField(controller: _nombreCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(hintText: 'Pedro Ramírez Torres')),
            const SizedBox(height: 12),

            // DNI
            const Text('DNI', style: TextStyle(fontSize: 11, color: AppColors.grisMedio, letterSpacing: 0.5)),
            const SizedBox(height: 6),
            TextField(
              controller: _dniCtrl,
              keyboardType: TextInputType.number,
              maxLength: 8,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: 3),
              decoration: const InputDecoration(hintText: '12345678', counterText: ''),
            ),
            const SizedBox(height: 12),

            // Rol
            const Text('ROL', style: TextStyle(fontSize: 11, color: AppColors.grisMedio, letterSpacing: 0.5)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.grisBorde, width: 1.5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<RolTrabajador>(
                  value: _rol,
                  isExpanded: true,
                  items: RolTrabajador.values.map((r) =>
                      DropdownMenuItem(value: r, child: Text(_rolLabel(r)))).toList(),
                  onChanged: (r) => setState(() => _rol = r!),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Sector (solo campo)
            if (_rol == RolTrabajador.auxiliarCampo) ...[
              const Text('SECTOR', style: TextStyle(fontSize: 11, color: AppColors.grisMedio, letterSpacing: 0.5)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.grisBorde, width: 1.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<Sector>(
                    value: _sector,
                    isExpanded: true,
                    items: widget.sectores.map((s) =>
                        DropdownMenuItem(value: s, child: Text('${s.codigo} — ${s.nombre}'))).toList(),
                    onChanged: (s) => setState(() => _sector = s),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Módulo
              const Text('MÓDULO', style: TextStyle(fontSize: 11, color: AppColors.grisMedio, letterSpacing: 0.5)),
              const SizedBox(height: 6),
              TextField(
                controller: _moduloCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(hintText: 'A'),
              ),
              const SizedBox(height: 12),
            ],

            // Activo/Inactivo (solo edición)
            if (esEdicion) ...[
              Row(
                children: [
                  const Text('Estado:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                  const Spacer(),
                  Switch(
                    value: _activo,
                    activeColor: AppColors.verdeMedio,
                    onChanged: (v) => setState(() => _activo = v),
                  ),
                  Text(_activo ? 'Activo' : 'Inactivo',
                      style: TextStyle(
                          fontSize: 13,
                          color: _activo ? AppColors.verdeMedio : AppColors.rojo,
                          fontWeight: FontWeight.w500)),
                ],
              ),
              const SizedBox(height: 12),
            ],

            // Botón guardar
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _guardando ? null : _guardar,
                child: _guardando
                    ? const SizedBox(width: 22, height: 22,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                    : Text(esEdicion ? 'Guardar cambios' : 'Registrar trabajador',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}