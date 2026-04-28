import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/models.dart';

class PdfService {
  static final _moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
  static final _data = DateFormat('dd/MM/yyyy');

  static Future<void> gerarECompartilhar(Pedido pedido) async {
    final pdf = await _buildPdf(pedido);
    final bytes = await pdf.save();

    await Printing.sharePdf(
      bytes: bytes,
      filename: 'nota_${pedido.numeroPedido}_${pedido.nomeCliente.replaceAll(' ', '_')}.pdf',
    );
  }

  static Future<pw.Document> _buildPdf(Pedido pedido) async {
    final pdf = pw.Document();

    // Tenta carregar logo; usa placeholder se não houver
    pw.ImageProvider? logo;
    try {
      final data = await rootBundle.load('assets/logo.png');
      logo = pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      logo = null;
    }

    final corPrincipal = PdfColor.fromHex('#8B4513'); // marrom padaria
    final corClara = PdfColor.fromHex('#FFF8F0');
    final cinza = PdfColor.fromHex('#666666');

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // ── Cabeçalho ──
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: corClara,
                border: pw.Border.all(color: corPrincipal, width: 1.5),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      if (logo != null)
                        pw.Image(logo, width: 80, height: 80)
                      else
                        pw.Text(
                          '🥖 Padaria',
                          style: pw.TextStyle(
                            fontSize: 22,
                            fontWeight: pw.FontWeight.bold,
                            color: corPrincipal,
                          ),
                        ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Padaria da Vovó',
                        style: pw.TextStyle(
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                          color: corPrincipal,
                        ),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      _labelValor('Nota nº', '#${pedido.numeroPedido.toString().padLeft(4, '0')}',
                          corPrincipal),
                      pw.SizedBox(height: 4),
                      _labelValor('Data', _data.format(pedido.data), cinza),
                    ],
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 16),

            // ── Dados do cliente ──
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: pw.BoxDecoration(
                border: pw.Border(
                  left: pw.BorderSide(color: corPrincipal, width: 3),
                ),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('Cliente',
                      style: pw.TextStyle(
                          fontSize: 10, color: cinza, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 2),
                  pw.Text(pedido.nomeCliente,
                      style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                  if (pedido.enderecoCliente.isNotEmpty)
                    pw.Text(pedido.enderecoCliente,
                        style: pw.TextStyle(fontSize: 11, color: cinza)),
                ],
              ),
            ),

            pw.SizedBox(height: 16),

            // ── Tabela de itens ──
            pw.Table(
              border: pw.TableBorder(
                bottom: pw.BorderSide(color: PdfColors.grey300),
                horizontalInside: pw.BorderSide(color: PdfColors.grey200, width: 0.5),
              ),
              columnWidths: {
                0: const pw.FlexColumnWidth(4),
                1: const pw.FlexColumnWidth(1.5),
                2: const pw.FlexColumnWidth(2),
                3: const pw.FlexColumnWidth(2),
              },
              children: [
                // Cabeçalho da tabela
                pw.TableRow(
                  decoration: pw.BoxDecoration(color: corPrincipal),
                  children: [
                    _celTitulo('Produto'),
                    _celTitulo('Qtd'),
                    _celTitulo('Preço unit.'),
                    _celTitulo('Subtotal'),
                  ],
                ),
                // Linhas dos itens
                ...pedido.itens.asMap().entries.map((entry) {
                  final i = entry.value;
                  final par = entry.key.isEven;
                  return pw.TableRow(
                    decoration: pw.BoxDecoration(
                      color: par ? PdfColors.white : corClara,
                    ),
                    children: [
                      _cel('${i.nomeProduto}\n(${i.unidade})'),
                      _cel(i.quantidade % 1 == 0
                          ? i.quantidade.toInt().toString()
                          : i.quantidade.toStringAsFixed(2)),
                      _cel(_moeda.format(i.precoAplicado)),
                      _cel(_moeda.format(i.subtotal), bold: true),
                    ],
                  );
                }),
              ],
            ),

            pw.SizedBox(height: 12),

            // ── Total ──
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: pw.BoxDecoration(
                  color: corPrincipal,
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                ),
                child: pw.Row(
                  mainAxisSize: pw.MainAxisSize.min,
                  children: [
                    pw.Text('TOTAL  ',
                        style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 13,
                            fontWeight: pw.FontWeight.bold)),
                    pw.Text(_moeda.format(pedido.total),
                        style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold)),
                  ],
                ),
              ),
            ),

            // ── Observação ──
            if (pedido.observacao.isNotEmpty) ...[
              pw.SizedBox(height: 16),
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#FFFDE7'),
                  border: pw.Border.all(color: PdfColor.fromHex('#F9A825'), width: 0.5),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Observação',
                        style: pw.TextStyle(
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColor.fromHex('#F57F17'))),
                    pw.SizedBox(height: 4),
                    pw.Text(pedido.observacao,
                        style: const pw.TextStyle(fontSize: 11)),
                  ],
                ),
              ),
            ],

            pw.Spacer(),

            // ── Rodapé ──
            pw.Divider(color: PdfColors.grey300),
            pw.Center(
              child: pw.Text(
                'Obrigada pela preferência! 🥖',
                style: pw.TextStyle(fontSize: 10, color: cinza),
              ),
            ),
          ],
        ),
      ),
    );

    return pdf;
  }

  static pw.Widget _labelValor(String label, String valor, PdfColor cor) =>
      pw.RichText(
        text: pw.TextSpan(children: [
          pw.TextSpan(
              text: '$label ',
              style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
          pw.TextSpan(
              text: valor,
              style: pw.TextStyle(
                  fontSize: 12, fontWeight: pw.FontWeight.bold, color: cor)),
        ]),
      );

  static pw.Widget _celTitulo(String text) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: pw.Text(text,
            style: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
                fontSize: 10)),
      );

  static pw.Widget _cel(String text, {bool bold = false}) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: pw.Text(text,
            style: pw.TextStyle(
                fontSize: 10,
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
      );
}
