// lib/screens/login_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../models/trabajador.dart';
import '../services/auth_service.dart';
import 'campo/campo_home_screen.dart';
import 'packing/packing_home_screen.dart';
import 'admin/admin_home_screen.dart';
import 'campo/seleccion_sector_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _authService = AuthService();
  String _dni = '';
  bool _visible = false;      // toggle ojo
  bool _cargando = false;
  String? _error;

  // Verifica si hay sesión activa al iniciar
  @override
  void initState() {
    super.initState();
    _verificarSesion();
  }

  Future<void> _verificarSesion() async {
    final trabajador = await _authService.sesionActual();
    if (trabajador != null && mounted) {
      // Solo restaurar sesión para admin y packing
      // auxiliar_campo siempre debe pasar por selección de sector
      if (trabajador.rol != RolTrabajador.auxiliarCampo) {
        _navegar(trabajador);
      }
    }
  }

  void _presionarTecla(String digito) {
    if (_dni.length >= 8) return;
    setState(() {
      _dni += digito;
      _error = null;
    });
  }

  void _borrar() {
    if (_dni.isEmpty) return;
    setState(() => _dni = _dni.substring(0, _dni.length - 1));
  }

  Future<void> _ingresar() async {
    if (_dni.length != 8) return;

    setState(() { _cargando = true; _error = null; });

    try {
      final trabajador = await _authService.loginConDni(_dni);
      if (trabajador == null) {
        setState(() => _error = 'DNI no registrado. Contacta a tu administrador.');
      } else {
        _navegar(trabajador);
      }
    } catch (e) {
      setState(() => _error = 'Error de conexión. Verifica tu internet.');
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  void _navegar(Trabajador trabajador) {
    Widget destino;
    switch (trabajador.rol) {
      case RolTrabajador.admin:
        destino = AdminHomeScreen(trabajador: trabajador);
      case RolTrabajador.auxiliarCampo:
        destino = SeleccionSectorScreen(trabajador: trabajador);
      case RolTrabajador.auxiliarPacking:
        destino = PackingHomeScreen(trabajador: trabajador);
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => destino),
    );
  }

  // Construye el display del DNI
  Widget _buildDniDisplay() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: _error != null
              ? AppColors.rojo
              : _dni.isNotEmpty
                  ? AppColors.verdeAcento
                  : AppColors.grisBorde,
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(10),
        color: _visible && _dni.isNotEmpty ? AppColors.verdeClaro : AppColors.blanco,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Expanded(
            child: _visible
                ? Text(
                    _dni.isEmpty ? '' : _dni,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: AppColors.verdeOscuro,
                      letterSpacing: 4,
                    ),
                  )
                : Row(
                    children: List.generate(8, (i) {
                      final lleno = i < _dni.length;
                      return Container(
                        margin: const EdgeInsets.only(right: 6),
                        width: 26,
                        height: 34,
                        decoration: BoxDecoration(
                          color: lleno ? AppColors.verdeClaro : AppColors.grisClaro,
                          borderRadius: BorderRadius.circular(6),
                          border: i == _dni.length
                              ? Border.all(color: AppColors.verdeAcento, width: 2)
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: lleno
                            ? const Text('•',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.verdeOscuro,
                                ))
                            : null,
                      );
                    }),
                  ),
          ),
          GestureDetector(
            onTap: () => setState(() => _visible = !_visible),
            child: Icon(
              _visible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
              color: _dni.isNotEmpty ? AppColors.verdeAcento : AppColors.grisMedio,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTecla(String label, {bool esBorrar = false}) {
    return GestureDetector(
      onTap: esBorrar ? _borrar : () => _presionarTecla(label),
      child: Container(
        decoration: BoxDecoration(
          color: esBorrar ? AppColors.rojoClaro : AppColors.grisClaro,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: esBorrar
            ? const Icon(Icons.backspace_outlined, color: AppColors.rojo, size: 22)
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF212121),
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final puedeIngresar = _dni.length == 8 && !_cargando;

    return Scaffold(
      backgroundColor: AppColors.grisClaro,
      body: SafeArea(
        child: Column(
          children: [
            // Header verde
            Container(
              width: double.infinity,
              color: AppColors.verdeOscuro,
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 28),
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.verdeAcento,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.grid_view_rounded,
                        color: Colors.white, size: 30),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'ACP Bines',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Agrícola Cerro Prieto',
                    style: TextStyle(color: AppColors.verdeSutil, fontSize: 12),
                  ),
                ],
              ),
            ),

            // Cuerpo
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Campo DNI
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.blanco,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.grisBorde, width: 0.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'NÚMERO DE DNI',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: AppColors.grisMedio,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _buildDniDisplay(),
                          const SizedBox(height: 4),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              '${_dni.length} / 8 dígitos',
                              style: const TextStyle(
                                  fontSize: 11, color: AppColors.grisMedio),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Error
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.rojoClaro,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline,
                                  color: AppColors.rojo, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(_error!,
                                    style: const TextStyle(
                                        color: AppColors.rojo, fontSize: 13)),
                              ),
                            ],
                          ),
                        ),
                      ),

                    const SizedBox(height: 14),

                    // Teclado numérico
                    GridView.count(
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 1.8,
                      children: [
                        _buildTecla('1'),
                        _buildTecla('2'),
                        _buildTecla('3'),
                        _buildTecla('4'),
                        _buildTecla('5'),
                        _buildTecla('6'),
                        _buildTecla('7'),
                        _buildTecla('8'),
                        _buildTecla('9'),
                        const SizedBox(),
                        _buildTecla('0'),
                        _buildTecla('', esBorrar: true),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Botón ingresar
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: puedeIngresar ? _ingresar : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: puedeIngresar
                              ? AppColors.verdeMedio
                              : AppColors.grisBorde,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: _cargando
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2.5),
                              )
                            : const Text(
                                'Ingresar',
                                style: TextStyle(
                                    fontSize: 15, fontWeight: FontWeight.w600),
                              ),
                      ),
                    ),

                    const SizedBox(height: 12),
                    const Center(
                      child: Text(
                        '¿DNI no registrado? Contacta al administrador.',
                        style:
                            TextStyle(fontSize: 11, color: AppColors.grisMedio),
                        textAlign: TextAlign.center,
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