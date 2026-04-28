import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/firestore_service.dart';
import '../services/pdf_service.dart';
import '../theme/app_theme.dart';

class HistoricoScreen extends StatefulWidget {
  final List<Pedido> todosPedidos;

  const HistoricoScreen({super.key, required this.todosPedidos});

  @override
  State<HistoricoScreen> createState() => _HistoricoScreenState();
}

class _HistoricoScreenState extends State<HistoricoScreen> {
  final _buscaCtrl = TextEditingController();
  String _busca = '';

  // Mês selecionado — null = todos
  DateTime? _mesSelecionado;

  @override
  void initState() {
    super.initState();
    // Começa no mês atual por padrão
    final hoje = DateTime.now();
    _mesSelecionado = DateTime(hoje.year, hoje.month);
  }

  @override
  void dispose() {
    _buscaCtrl.dispose();
    super.dispose();
  }

  List<Pedido> get _passados {
    final hoje = _soData(DateTime.now());
    return widget.todosPedidos.where((p) {
      final d = _soData(p.dataEntrega);
      return d.isBefore(hoje); // apenas datas anteriores a hoje
    }).toList();
  }

  List<Pedido> get _filtrados {
    var lista = _passados;

    // Filtro por mês
    if (_mesSelecionado != null) {
      lista = lista
          .where((p) =>
              p.dataEntrega.year == _mesSelecionado!.year &&
              p.dataEntrega.month == _mesSelecionado!.month)
          .toList();
    }

    // Filtro por busca (nome do cliente)
    if (_busca.isNotEmpty) {
      final q = _busca.toLowerCase();
      lista = lista
          .where((p) => p.nomeCliente.toLowerCase().contains(q))
          .toList();
    }

    // Mais recente primeiro
    lista.sort((a, b) => b.dataEntrega.compareTo(a.dataEntrega));
    return lista;
  }

  /// Meses disponíveis nos pedidos passados (sem repetir)
  List<DateTime> get _mesesDisponiveis {
    final meses = <DateTime>{};
    for (final p in _passados) {
      meses.add(DateTime(p.dataEntrega.year, p.dataEntrega.month));
    }
    final lista = meses.toList()..sort((a, b) => b.compareTo(a));
    return lista;
  }

  @override
  Widget build(BuildContext context) {
    final moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final filtrados = _filtrados;
    final totalFiltrado = filtrados.fold(0.0, (s, p) => s + p.total);

    return Scaffold(
      appBar: AppBar(title: const Text('Histórico')),
      body: Column(
        children: [
          // ── Barra de busca ─────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              controller: _buscaCtrl,
              onChanged: (v) => setState(() => _busca = v),
              decoration: InputDecoration(
                hintText: 'Buscar por cliente...',
                prefixIcon:
                    const Icon(Icons.search, color: AppTheme.corPrincipal),
                suffixIcon: _busca.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _buscaCtrl.clear();
                          setState(() => _busca = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                      color: AppTheme.corPrincipal, width: 2),
                ),
              ),
            ),
          ),

          // ── Seletor de mês ─────────────────────────────────────────────
          if (_mesesDisponiveis.isNotEmpty)
            _SeletorMes(
              meses: _mesesDisponiveis,
              selecionado: _mesSelecionado,
              onSelecionado: (m) => setState(() => _mesSelecionado = m),
            ),

          // ── Resumo do filtro ───────────────────────────────────────────
          if (filtrados.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.corPrincipal.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.receipt_long,
                        size: 16, color: AppTheme.corPrincipal),
                    const SizedBox(width: 8),
                    Text(
                      '${filtrados.length} pedido${filtrados.length > 1 ? 's' : ''}',
                      style: const TextStyle(
                          color: AppTheme.corPrincipal,
                          fontWeight: FontWeight.w600,
                          fontSize: 13),
                    ),
                    const Spacer(),
                    Text(
                      moeda.format(totalFiltrado),
                      style: const TextStyle(
                          color: AppTheme.corPrincipal,
                          fontWeight: FontWeight.bold,
                          fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),

          // ── Lista agrupada por dia ─────────────────────────────────────
          Expanded(
            child: filtrados.isEmpty
                ? _vazio(_busca, _mesSelecionado)
                : _ListaAgrupada(pedidos: filtrados),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// SELETOR DE MÊS — chips horizontais roláveis
// ═══════════════════════════════════════════════════════════════════════════════
class _SeletorMes extends StatelessWidget {
  final List<DateTime> meses;
  final DateTime? selecionado;
  final void Function(DateTime?) onSelecionado;

  const _SeletorMes({
    required this.meses,
    required this.selecionado,
    required this.onSelecionado,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        children: [
          // Chip "Todos"
          _Chip(
            label: 'Todos',
            ativo: selecionado == null,
            onTap: () => onSelecionado(null),
          ),
          const SizedBox(width: 8),
          ...meses.map((m) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _Chip(
                  label: _nomeMesAno(m),
                  ativo: selecionado == m,
                  onTap: () => onSelecionado(m),
                ),
              )),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool ativo;
  final VoidCallback onTap;

  const _Chip(
      {required this.label, required this.ativo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color:
              ativo ? AppTheme.corPrincipal : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: ativo ? Colors.white : Colors.black54,
            fontWeight:
                ativo ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// LISTA AGRUPADA POR DIA
// ═══════════════════════════════════════════════════════════════════════════════
class _ListaAgrupada extends StatelessWidget {
  final List<Pedido> pedidos;

  const _ListaAgrupada({required this.pedidos});

  @override
  Widget build(BuildContext context) {
    final fs = FirestoreService();
    final moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final dataFmt = DateFormat('dd/MM/yyyy');

    // Agrupa por dia de entrega
    final Map<DateTime, List<Pedido>> porDia = {};
    for (final p in pedidos) {
      final d = _soData(p.dataEntrega);
      porDia.putIfAbsent(d, () => []).add(p);
    }
    final dias = porDia.keys.toList()..sort((a, b) => b.compareTo(a));

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      itemCount: dias.length,
      itemBuilder: (_, i) {
        final dia = dias[i];
        final ps = porDia[dia]!;
        final totalDia = ps.fold(0.0, (s, p) => s + p.total);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cabeçalho do dia
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.corPrincipal.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${_nomeDia(dia.weekday)}, ${dataFmt.format(dia)}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: AppTheme.corPrincipal),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${ps.length} ped. · ${moeda.format(totalDia)}',
                    style: const TextStyle(
                        color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ),

            // Cards dos pedidos desse dia
            ...ps.map((p) => _CardHistorico(
                  pedido: p,
                  onTap: () => _mostrarDetalhes(context, p, fs),
                )),
          ],
        );
      },
    );
  }

  void _mostrarDetalhes(
      BuildContext ctx, Pedido p, FirestoreService fs) {
    final moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final dataFmt = DateFormat('dd/MM/yyyy');

    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        maxChildSize: 0.95,
        expand: false,
        builder: (__, ctrl) => ListView(
          controller: ctrl,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            // Alça
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),

            // Cabeçalho
            Row(
              children: [
                Expanded(
                  child: Text(p.nomeCliente,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 20)),
                ),
                Text('#${p.numeroPedido}',
                    style: const TextStyle(
                        color: Colors.grey, fontSize: 14)),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.local_shipping_outlined,
                    size: 14, color: Colors.grey),
                const SizedBox(width: 4),
                Text(
                  'Entrega: ${dataFmt.format(p.dataEntrega)}',
                  style: const TextStyle(
                      color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
            if (p.enderecoCliente.isNotEmpty) ...[
              const SizedBox(height: 2),
              Row(
                children: [
                  const Icon(Icons.place_outlined,
                      size: 14, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(p.enderecoCliente,
                      style: const TextStyle(
                          color: Colors.grey, fontSize: 13)),
                ],
              ),
            ],

            const Divider(height: 24),

            // Itens
            ...p.itens.map((it) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Expanded(
                          child: Text(
                              '${it.nomeProduto} (${it.unidade})',
                              style: const TextStyle(fontSize: 14))),
                      Text(
                        '${_qtdStr(it)} × ${moeda.format(it.precoAplicado)}',
                        style: const TextStyle(
                            color: Colors.grey, fontSize: 13),
                      ),
                      const SizedBox(width: 8),
                      Text(moeda.format(it.subtotal),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14)),
                    ],
                  ),
                )),

            const Divider(height: 24),

            // Total
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
                Text(moeda.format(p.total),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                        color: AppTheme.corPrincipal)),
              ],
            ),

            if (p.observacao.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.notes_outlined,
                        size: 16, color: Colors.amber),
                    const SizedBox(width: 6),
                    Expanded(
                        child: Text(p.observacao,
                            style: const TextStyle(fontSize: 13))),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 20),

            // Status chips
            Row(
              children: [
                _chipStatus(p.pago, 'Pago', Colors.green),
                const SizedBox(width: 8),
                _chipStatus(p.entregue, 'Entregue', Colors.blue),
              ],
            ),

            const SizedBox(height: 16),

            // Botão marcar pago
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  await fs.atualizarPago(p.id, !p.pago);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                icon: Icon(p.pago
                    ? Icons.check_circle
                    : Icons.payments_outlined),
                label: Text(
                    p.pago ? '✓ Pago' : 'Marcar como pago',
                    style: const TextStyle(fontSize: 15)),
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      p.pago ? Colors.green : AppTheme.corPrincipal,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),

            const SizedBox(height: 10),

            // Compartilhar nota
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => PdfService.gerarECompartilhar(p),
                icon: const Icon(Icons.share_outlined),
                label: const Text('Compartilhar nota',
                    style: TextStyle(fontSize: 15)),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chipStatus(bool ativo, String label, Color cor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color:
              ativo ? cor.withOpacity(0.12) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: ativo
                  ? cor.withOpacity(0.4)
                  : Colors.grey.shade300),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
                fontWeight: FontWeight.bold,
                color: ativo ? cor : Colors.grey,
                fontSize: 14),
          ),
        ),
      ),
    );
  }

  String _qtdStr(ItemPedido it) => it.quantidade % 1 == 0
      ? it.quantidade.toInt().toString()
      : it.quantidade.toStringAsFixed(2);
}

// ═══════════════════════════════════════════════════════════════════════════════
// CARD DO HISTÓRICO
// ═══════════════════════════════════════════════════════════════════════════════
class _CardHistorico extends StatelessWidget {
  final Pedido pedido;
  final VoidCallback onTap;

  const _CardHistorico({required this.pedido, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 4,
              offset: const Offset(0, 1),
            )
          ],
        ),
        child: Row(
          children: [
            // Número
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  '#${pedido.numeroPedido}',
                  style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Nome + chips
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(pedido.nomeCliente,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 14)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      _chip(
                        pedido.entregue ? 'Entregue' : 'Aberto',
                        pedido.entregue ? Colors.green : Colors.orange,
                      ),
                      const SizedBox(width: 6),
                      _chip(
                        pedido.pago ? 'Pago' : 'Pendente',
                        pedido.pago ? Colors.green : Colors.deepOrange,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Total + itens
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(moeda.format(pedido.total),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.corPrincipal,
                        fontSize: 14)),
                Text('${pedido.itens.length} item(ns)',
                    style: const TextStyle(
                        color: Colors.grey, fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, Color cor) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: cor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(label,
            style: TextStyle(
                color: cor,
                fontSize: 10,
                fontWeight: FontWeight.w600)),
      );
}

// ═══════════════════════════════════════════════════════════════════════════════
// HELPERS
// ═══════════════════════════════════════════════════════════════════════════════
DateTime _soData(DateTime d) => DateTime(d.year, d.month, d.day);

String _nomeMesAno(DateTime d) {
  const meses = [
    'Jan','Fev','Mar','Abr','Mai','Jun',
    'Jul','Ago','Set','Out','Nov','Dez'
  ];
  return '${meses[d.month - 1]} ${d.year}';
}

String _nomeDia(int weekday) {
  const nomes = ['Seg','Ter','Qua','Qui','Sex','Sáb','Dom'];
  return nomes[weekday - 1];
}

Widget _vazio(String busca, DateTime? mes) {
  final msg = busca.isNotEmpty
      ? 'Nenhum pedido para "$busca"'
      : mes != null
          ? 'Nenhum pedido em ${_nomeMesAno(mes)}'
          : 'Nenhum pedido no histórico';
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.history, size: 64, color: Colors.grey.shade300),
        const SizedBox(height: 12),
        Text(msg,
            style: const TextStyle(color: Colors.grey, fontSize: 15)),
      ],
    ),
  );
}
