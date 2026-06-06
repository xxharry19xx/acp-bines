// lib/services/reporte_service.dart

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../main.dart';

class ReporteService {

  // ── Obtener datos del día ──────────────────────────────────────────────────

  Future<Map<String, dynamic>> _obtenerDatosDelDia() async {
    final hoy    = DateTime.now();
    final inicio = DateTime(hoy.year, hoy.month, hoy.day).toIso8601String();

    // Movimientos del día
    final movimientos = await supabase
        .from('movimientos')
        .select('*, sectores(nombre, codigo), trabajadores(nombre)')
        .gte('created_at', inicio)
        .order('created_at', ascending: true);

    // Registro de producción del día
    final produccion = await supabase
        .from('registro_produccion')
        .select('*, sectores(nombre, codigo), trabajadores(nombre)')
        .gte('created_at', inicio)
        .order('created_at', ascending: true);

    // Inventario actual por sector
    final inventario = await supabase
        .from('inventario')
        .select('*, sectores(nombre, codigo)');

    // Sectores
    final sectores = await supabase
        .from('sectores')
        .select()
        .eq('activo', true)
        .order('codigo');

    return {
      'movimientos': movimientos as List,
      'produccion':  produccion  as List,
      'inventario':  inventario  as List,
      'sectores':    sectores    as List,
      'fecha':       hoy,
    };
  }

  // ── Generar PDF ───────────────────────────────────────────────────────────

  Future<File> generarPDF() async {
    final datos = await _obtenerDatosDelDia();
    final fecha  = datos['fecha'] as DateTime;
    final movs   = datos['movimientos'] as List;
    final invs   = datos['inventario']  as List;
    final fmt    = DateFormat('dd/MM/yyyy');
    final fmtH   = DateFormat('HH:mm');

    final pdf = pw.Document();

    // Calcular totales
    int totalViajes   = movs.length;
    int totalEnviados = movs
        .where((m) => m['tipo'] == 'envio_campo_packing')
        .fold(0, (s, m) => s + (m['cantidad'] as int));
    int totalRecibidos = movs
        .where((m) => m['tipo'] == 'envio_packing_campo')
        .fold(0, (s, m) => s + (m['cantidad'] as int));

    // Colores
    const verdeOscuro = PdfColor.fromInt(0xFF1B5E20);
    const verdeMedio  = PdfColor.fromInt(0xFF2E7D32);
    const verdeClaro  = PdfColor.fromInt(0xFFE8F5E9);
    const grisClaro   = PdfColor.fromInt(0xFFF5F5F5);
    const grisMedio   = PdfColor.fromInt(0xFF757575);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => pw.Column(
          children: [
            // Header con logo y título
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: verdeOscuro,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('ACP Bines',
                          style: pw.TextStyle(
                              color: PdfColors.white,
                              fontSize: 20,
                              fontWeight: pw.FontWeight.bold)),
                      pw.Text('Agrícola Cerro Prieto',
                          style: const pw.TextStyle(
                              color: PdfColors.white, fontSize: 11)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('Reporte Diario',
                          style: pw.TextStyle(
                              color: PdfColors.white,
                              fontSize: 14,
                              fontWeight: pw.FontWeight.bold)),
                      pw.Text(fmt.format(fecha),
                          style: const pw.TextStyle(
                              color: PdfColors.white, fontSize: 11)),
                      pw.Text('Turno: ${fecha.hour < 14 ? "Mañana" : "Tarde"}',
                          style: const pw.TextStyle(
                              color: PdfColors.white, fontSize: 11)),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),
          ],
        ),
        build: (context) => [

          // ── Resumen de totales ──
          pw.Text('TOTALES DEL DÍA',
              style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: verdeOscuro)),
          pw.SizedBox(height: 8),
          pw.Row(
            children: [
              _pdfStatBox('Total viajes', '$totalViajes',
                  verdeOscuro, verdeMedio),
              pw.SizedBox(width: 8),
              _pdfStatBox('Bines a Packing', '$totalEnviados',
                  verdeOscuro, verdeMedio),
              pw.SizedBox(width: 8),
              _pdfStatBox('Bines a Campo', '$totalRecibidos',
                  verdeOscuro, verdeMedio),
            ],
          ),
          pw.SizedBox(height: 20),

          // ── Inventario por sector al cierre ──
          pw.Text('INVENTARIO POR SECTOR AL CIERRE',
              style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: verdeOscuro)),
          pw.SizedBox(height: 8),
          pw.Table(
            border: pw.TableBorder.all(
                color: PdfColors.grey300, width: 0.5),
            children: [
              // Encabezado
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: verdeOscuro),
                children: [
                  'Sector', 'Exportables', 'Descarte',
                  'Deshidratado', 'Vacíos disp.', 'Total bines packing'
                ].map((h) => pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(
                      horizontal: 8, vertical: 6),
                  child: pw.Text(h,
                      style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold)),
                )).toList(),
              ),
              // Filas por sector
              ...invs.asMap().entries.map((entry) {
                final i   = entry.key;
                final inv = entry.value;
                final sec = inv['sectores'];
                final bg  = i.isEven ? grisClaro : PdfColors.white;
                return pw.TableRow(
                  decoration: pw.BoxDecoration(color: bg),
                  children: [
                    '${sec['codigo']} — ${sec['nombre']}',
                    '${inv['exportables']}',
                    '${inv['descarte']}',
                    '${inv['deshidratado']}',
                    '${inv['bines_vacios_disponibles']}',
                    '${inv['total_bines_packing']}',
                  ].map((v) => pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(
                        horizontal: 8, vertical: 5),
                    child: pw.Text(v,
                        style: const pw.TextStyle(fontSize: 9)),
                  )).toList(),
                );
              }),
            ],
          ),
          pw.SizedBox(height: 20),

          // ── Movimientos del día ──
          pw.Text('MOVIMIENTOS DEL DÍA',
              style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: verdeOscuro)),
          pw.SizedBox(height: 8),
          pw.Table(
            border: pw.TableBorder.all(
                color: PdfColors.grey300, width: 0.5),
            columnWidths: {
              0: const pw.FlexColumnWidth(1.2),
              1: const pw.FlexColumnWidth(2),
              2: const pw.FlexColumnWidth(1.5),
              3: const pw.FlexColumnWidth(1),
              4: const pw.FlexColumnWidth(1),
              5: const pw.FlexColumnWidth(1),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: verdeMedio),
                children: [
                  'Hora', 'Tipo', 'Sector', 'Placa',
                  'Cantidad', 'Estado'
                ].map((h) => pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(
                      horizontal: 6, vertical: 5),
                  child: pw.Text(h,
                      style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold)),
                )).toList(),
              ),
              ...movs.asMap().entries.map((entry) {
                final i   = entry.key;
                final m   = entry.value;
                final sec = m['sectores'];
                final hora = fmtH.format(
                    DateTime.parse(m['created_at']).toLocal());
                final tipo = m['tipo'] == 'envio_campo_packing'
                    ? 'Campo → Packing'
                    : 'Packing → Campo';
                final bg = i.isEven ? grisClaro : PdfColors.white;
                return pw.TableRow(
                  decoration: pw.BoxDecoration(color: bg),
                  children: [
                    hora,
                    tipo,
                    '${sec['codigo']}',
                    '${m['placa_trailer']}',
                    '${m['cantidad']}',
                    m['estado'] == 'recibido' ? 'Recibido' : 'En tránsito',
                  ].map((v) => pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(
                        horizontal: 6, vertical: 4),
                    child: pw.Text(v,
                        style: const pw.TextStyle(fontSize: 8)),
                  )).toList(),
                );
              }),
            ],
          ),

          // Footer
          pw.SizedBox(height: 20),
          pw.Divider(color: PdfColors.grey300),
          pw.Text(
            'Generado el ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())} · ACP Bines · Agrícola Cerro Prieto',
            style: const pw.TextStyle(fontSize: 8, color: grisMedio),
            textAlign: pw.TextAlign.center,
          ),
        ],
      ),
    );

    // Guardar archivo
    final dir  = await getTemporaryDirectory();
    final file = File(
        '${dir.path}/reporte_${DateFormat('yyyyMMdd').format(fecha)}.pdf');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  pw.Widget _pdfStatBox(String label, String valor,
      PdfColor bg, PdfColor accent) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          color: bg,
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(valor,
                style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 22,
                    fontWeight: pw.FontWeight.bold)),
            pw.Text(label,
                style: const pw.TextStyle(
                    color: PdfColors.white, fontSize: 9)),
          ],
        ),
      ),
    );
  }

  // ── Generar Excel ─────────────────────────────────────────────────────────

  Future<File> generarExcel() async {
    final datos  = await _obtenerDatosDelDia();
    final fecha  = datos['fecha'] as DateTime;
    final movs   = datos['movimientos'] as List;
    final prod   = datos['produccion']  as List;
    final invs   = datos['inventario']  as List;
    final fmtH   = DateFormat('HH:mm');
    final fmtF   = DateFormat('dd/MM/yyyy');

    final excel  = Excel.createExcel();

    // Estilos
    final headerStyle = CellStyle(
      backgroundColorHex: ExcelColor.fromHexString('#1B5E20'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      bold: true,
      horizontalAlign: HorizontalAlign.Center,
    );
    final subHeaderStyle = CellStyle(
      backgroundColorHex: ExcelColor.fromHexString('#2E7D32'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      bold: true,
    );
    final altStyle = CellStyle(
      backgroundColorHex: ExcelColor.fromHexString('#F5F5F5'),
    );

    void setHeader(Sheet sheet, int row, List<String> cols) {
      for (int c = 0; c < cols.length; c++) {
        final cell = sheet.cell(
            CellIndex.indexByColumnRow(columnIndex: c, rowIndex: row));
        cell.value = TextCellValue(cols[c]);
        cell.cellStyle = headerStyle;
      }
    }

    void setRow(Sheet sheet, int row, List<dynamic> vals,
        {bool alt = false}) {
      for (int c = 0; c < vals.length; c++) {
        final cell = sheet.cell(
            CellIndex.indexByColumnRow(columnIndex: c, rowIndex: row));
        final v = vals[c];
        cell.value = v is int
            ? IntCellValue(v)
            : TextCellValue('$v');
        if (alt) cell.cellStyle = altStyle;
      }
    }

    // ── Hoja 1: Movimientos del día ──
    final hoja1 = excel['Movimientos'];
    excel.setDefaultSheet('Movimientos');

    // Título
    hoja1.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0))
      ..value = TextCellValue(
          'MOVIMIENTOS DEL DÍA · ${fmtF.format(fecha)}')
      ..cellStyle = subHeaderStyle;

    setHeader(hoja1, 2, [
      'Hora', 'Tipo', 'Sector', 'Módulo',
      'Placa', 'Tipo Bines', 'Cantidad', 'Estado', 'Trabajador'
    ]);

    for (int i = 0; i < movs.length; i++) {
      final m   = movs[i];
      final sec = m['sectores'];
      final tr  = m['trabajadores'];
      setRow(hoja1, i + 3, [
        fmtH.format(DateTime.parse(m['created_at']).toLocal()),
        m['tipo'] == 'envio_campo_packing'
            ? 'Campo → Packing' : 'Packing → Campo',
        '${sec['codigo']} — ${sec['nombre']}',
        m['modulo'] ?? '',
        m['placa_trailer'],
        m['tipo_bines'] ?? 'vacio',
        m['cantidad'] as int,
        m['estado'] == 'recibido' ? 'Recibido' : 'En tránsito',
        tr['nombre'],
      ], alt: i.isEven);
    }

    // ── Hoja 2: Registro de producción ──
    final hoja2 = excel['Producción'];
    hoja2.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0))
      ..value = TextCellValue('REGISTRO DE PRODUCCIÓN · ${fmtF.format(fecha)}')
      ..cellStyle = subHeaderStyle;

    setHeader(hoja2, 2, [
      'Hora', 'Sector', 'Exportables',
      'Descarte', 'Deshidratado', 'Total', 'Trabajador', 'Observación'
    ]);

    for (int i = 0; i < prod.length; i++) {
      final p   = prod[i];
      final sec = p['sectores'];
      final tr  = p['trabajadores'];
      final exp = p['exportables'] as int;
      final des = p['descarte']    as int;
      final dsh = p['deshidratado'] as int;
      setRow(hoja2, i + 3, [
        fmtH.format(DateTime.parse(p['created_at']).toLocal()),
        '${sec['codigo']} — ${sec['nombre']}',
        exp, des, dsh,
        exp + des + dsh,
        tr['nombre'],
        p['observacion'] ?? '',
      ], alt: i.isEven);
    }

    // ── Hoja 3: Resumen por sector al cierre ──
    final hoja3 = excel['Resumen Sectores'];
    hoja3.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0))
      ..value = TextCellValue('RESUMEN POR SECTOR AL CIERRE · ${fmtF.format(fecha)}')
      ..cellStyle = subHeaderStyle;

    setHeader(hoja3, 2, [
      'Sector', 'Exportables', 'Descarte',
      'Deshidratado', 'Bines Vacíos', 'Vacíos Disponibles',
      'Total en Packing'
    ]);

    for (int i = 0; i < invs.length; i++) {
      final inv = invs[i];
      final sec = inv['sectores'];
      setRow(hoja3, i + 3, [
        '${sec['codigo']} — ${sec['nombre']}',
        inv['exportables']             as int,
        inv['descarte']                as int,
        inv['deshidratado']            as int,
        inv['bines_vacios']            as int,
        inv['bines_vacios_disponibles'] as int,
        inv['total_bines_packing']     as int,
      ], alt: i.isEven);
    }

    // ── Hoja 4: Totales generales ──
    final hoja4 = excel['Totales'];
    hoja4.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0))
      ..value = TextCellValue('TOTALES GENERALES · ${fmtF.format(fecha)}')
      ..cellStyle = subHeaderStyle;

    final movsCP = movs.where(
        (m) => m['tipo'] == 'envio_campo_packing').toList();
    final movsPC = movs.where(
        (m) => m['tipo'] == 'envio_packing_campo').toList();

    final totalesData = [
      ['Total viajes del día', movs.length],
      ['Viajes Campo → Packing', movsCP.length],
      ['Viajes Packing → Campo', movsPC.length],
      ['Bines enviados a Packing',
        movsCP.fold(0, (s, m) => s + (m['cantidad'] as int))],
      ['Bines enviados a Campo',
        movsPC.fold(0, (s, m) => s + (m['cantidad'] as int))],
      ['Total registros de producción', prod.length],
      ['Total exportables producidos',
        prod.fold(0, (s, p) => s + (p['exportables'] as int))],
      ['Total descarte producido',
        prod.fold(0, (s, p) => s + (p['descarte'] as int))],
      ['Total deshidratado producido',
        prod.fold(0, (s, p) => s + (p['deshidratado'] as int))],
    ];

    setHeader(hoja4, 2, ['Concepto', 'Valor']);
    for (int i = 0; i < totalesData.length; i++) {
      final row = totalesData[i];
      setRow(hoja4, i + 3, row, alt: i.isEven);
    }

    // Guardar
    final dir   = await getTemporaryDirectory();
    final file  = File(
        '${dir.path}/reporte_${DateFormat('yyyyMMdd').format(fecha)}.xlsx');
    final bytes = excel.save();
    if (bytes != null) await file.writeAsBytes(bytes);
    return file;
  }
}