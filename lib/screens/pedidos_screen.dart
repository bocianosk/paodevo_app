import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:padaria_app/main.dart';
import 'package:padaria_app/screens/novo_pedido_screen.dart';
import 'package:padaria_app/screens/pendentes_screen.dart';
import '../models/models.dart';
import '../services/firestore_service.dart';
import '../services/pdf_service.dart';
import '../theme/app_theme.dart';
import 'gestao_screen.dart';
import 'mais_dias_screen.dart';
import 'historico_screen.dart';

class PedidosScreen extends StatefulWidget {
  const PedidosScreen({super.key});

  @override
  State<PedidosScreen> createState() => _PedidosScreenState();
}

class _PedidosScreenState extends State<PedidosScreen> {
  // 'hoje' | 'amanha'
  String _filtro = 'hoje';
  final _fs = FirestoreService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Pedido>>(
      stream: _fs.streamPedidos(),
      builder: (_, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final todos = snap.data!;
        final hoje = _soData(DateTime.now());
        final amanha = hoje.add(const Duration(days: 1));

        // Pedidos de hoje: próprio dia + atrasados não entregues
        final pedidosHoje = todos.where((p) {
          final d = _soData(p.dataEntrega);
          return d == hoje || (d.isBefore(hoje) && !p.entregue);
        }).toList();

        final pedidosAmanha =
            todos.where((p) => _soData(p.dataEntrega) == amanha).toList();

        // Lista exibida conforme filtro
        final exibidos = _filtro == 'hoje' ? pedidosHoje : pedidosAmanha;

    return Stack(
      children: [
        Column(

          children: [
            // ── Cards de resumo ──────────────────────────────
            _CardResumo(
              pedidosHoje: pedidosHoje,
              pedidosAmanha: pedidosAmanha,
              filtroAtual: _filtro,
              onHojeTap: () => setState(() => _filtro = 'hoje'),
              onAmannhaTap: () => setState(() => _filtro = 'amanha'),
              onGestaoTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const GestaoScreen())),
            ),

            // ── Botões de filtro ─────────────────────────────
            _Filtros(
              filtro: _filtro,
              onHoje: () => setState(() => _filtro = 'hoje'),
              onAmanha: () => setState(() => _filtro = 'amanha'),
              onMaisDias: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MaisDiasScreen(todosPedidos: todos),
                ),
              ),
              onHistorico: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => HistoricoScreen(todosPedidos: todos),
                ),
              ),
            ),

            // ── Lista de pedidos ─────────────────────────────
            Expanded(
              child: exibidos.isEmpty
                  ? _vazio(_filtro)
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                      itemCount: exibidos.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) => _CardPedido(
                        pedido: exibidos[i],
                        onTap: () =>
                            _mostrarDetalhes(context, exibidos[i]),
                      ),
                    ),
            ),
            ],
            
            ),
             Positioned(
            bottom: 20,
            left: 20,
            child: GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PendentesScreen(),
                  ),
                );
              },
              child: Container(
                width: 100,
                height: 55,
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 6,
                    )
                  ],
                ),
                child: const Center(
                  child: Text(
                    'Pendentes',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ),
          ],
        );
      },
    );
  }

  // ── Bottom sheet de detalhes ───────────────────────────────────────────────
  void _mostrarDetalhes(BuildContext ctx, Pedido p) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _DetalhesPedido(pedido: p, fs: _fs),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// CARD DE RESUMO DUPLO (Hoje / Amanhã)
// ═══════════════════════════════════════════════════════════════════════════════
class _CardResumo extends StatelessWidget {
  final List<Pedido> pedidosHoje;
  final List<Pedido> pedidosAmanha;
  final String filtroAtual;
  final VoidCallback onHojeTap;
  final VoidCallback onAmannhaTap;
  final VoidCallback onGestaoTap;

  const _CardResumo({
    required this.pedidosHoje,
    required this.pedidosAmanha,
    required this.filtroAtual,
    required this.onHojeTap,
    required this.onAmannhaTap,
    required this.onGestaoTap,
  });

  @override
  Widget build(BuildContext context) {
    final moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final totalHoje = pedidosHoje.fold(0.0, (s, p) => s + p.total);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          // Card Hoje
          Expanded(
            flex: 3,
            child: GestureDetector(
              onTap: onGestaoTap,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.corPrincipal,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.analytics_outlined,
                        color: Colors.white70, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hoje: ${pedidosHoje.length} pedidos',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13),
                          ),
                          Text(
                            moeda.format(totalHoje),
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios,
                        color: Colors.white54, size: 12),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Card Amanhã
          Expanded(
            flex: 2,
            child: GestureDetector(
              onTap: onAmannhaTap,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.corPrincipal.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: AppTheme.corPrincipal.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Amanhã',
                        style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.corPrincipal,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(
                      '${pedidosAmanha.length} pedidos',
                      style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.corPrincipal,
                          fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// BOTÕES DE FILTRO
// ═══════════════════════════════════════════════════════════════════════════════
class _Filtros extends StatelessWidget {
  final String filtro;
  final VoidCallback onHoje;
  final VoidCallback onAmanha;
  final VoidCallback onMaisDias;
  final VoidCallback onHistorico;

  const _Filtros({
    required this.filtro,
    required this.onHoje,
    required this.onAmanha,
    required this.onMaisDias,
    required this.onHistorico,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Row(
        children: [
          _btn('Hoje', filtro == 'hoje', onHoje),
          const SizedBox(width: 10),
          _btn('Amanhã', filtro == 'amanha', onAmanha),
          const SizedBox(width: 10),
          _btnMais(context),
          const SizedBox(width: 8),
          _btnHistorico(context),
        ],
      ),
    );
  }

  Widget _btn(String label, bool ativo, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: ativo ? AppTheme.corPrincipal : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: ativo ? Colors.white : Colors.black54,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _btnMais(BuildContext context) {
    return GestureDetector(
      onTap: onMaisDias,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: const [
            Text('+ Dias',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Colors.black54)),
            SizedBox(width: 4),
            Icon(Icons.calendar_month_outlined,
                size: 16, color: Colors.black38),
          ],
        ),
      ),
    );
  }

  Widget _btnHistorico(BuildContext context) {
    return GestureDetector(
      onTap: onHistorico,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.history, size: 20, color: Colors.black54),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// CARD DE PEDIDO
// ═══════════════════════════════════════════════════════════════════════════════
class _CardPedido extends StatelessWidget {
  final Pedido pedido;
  final VoidCallback onTap;

  const _CardPedido({required this.pedido, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final hoje = _soData(DateTime.now());
    final dEnt = _soData(pedido.dataEntrega);
    final atrasado = dEnt.isBefore(hoje) && !pedido.entregue;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: atrasado
              ? Border.all(color: Colors.orange.shade300, width: 1.5)
              : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 6,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Número do pedido
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppTheme.corPrincipal.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    '#${pedido.numeroPedido}',
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.corPrincipal),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Nome + info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pedido.nomeCliente,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (atrasado) ...[
                          const Icon(Icons.warning_amber_rounded,
                              size: 13, color: Colors.orange),
                          const SizedBox(width: 3),
                          const Text('Atrasado  ',
                              style: TextStyle(
                                  color: Colors.orange,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600)),
                        ],
                        _chipStatus(pedido.status),
                        const SizedBox(width: 6),
                        _chipPago(pedido.pago),
                      ],
                    ),
                  ],
                ),
              ),
              // Total
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    moeda.format(pedido.total),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.corPrincipal,
                        fontSize: 15),
                  ),
                  Text(
                    '${pedido.itens.length} item(ns)',
                    style:
                        const TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chipStatus(String status) {
    final entregue = status == 'entregue';
    return _Chip(
      label: entregue ? 'Entregue' : 'Aberto',
      cor: entregue ? Colors.green : Colors.orange,
    );
  }

  Widget _chipPago(bool pago) => _Chip(
        label: pago ? 'Pago' : 'Pendente',
        cor: pago ? Colors.green : Colors.deepOrange,
      );
}

// ═══════════════════════════════════════════════════════════════════════════════
// BOTTOM SHEET DE DETALHES
// ═══════════════════════════════════════════════════════════════════════════════
class _DetalhesPedido extends StatefulWidget {
  final Pedido pedido;
  final FirestoreService fs;

  const _DetalhesPedido({required this.pedido, required this.fs});

  @override
  State<_DetalhesPedido> createState() => _DetalhesPedidoState();
}

class _DetalhesPedidoState extends State<_DetalhesPedido> {
  late Pedido pedido;

  @override
  void initState() {
    super.initState();
    pedido = widget.pedido;
  }

  @override
  Widget build(BuildContext context) {
    final moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final dataFmt = DateFormat('dd/MM/yyyy');

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, ctrl) => ListView(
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
                child: Text(this.pedido.nomeCliente,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 20)),
              ),
              Text('#${this.pedido.numeroPedido}',
                  style:
                      const TextStyle(color: Colors.grey, fontSize: 14)),
            ],
          ),
          if (pedido.enderecoCliente.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.place_outlined,
                    size: 14, color: Colors.grey),
                const SizedBox(width: 4),
                Text(pedido.enderecoCliente,
                    style: const TextStyle(
                        color: Colors.grey, fontSize: 13)),
              ],
            ),
          ],

          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.local_shipping_outlined,
                  size: 14, color: Colors.grey),
              const SizedBox(width: 4),
              Text(
                'Entrega: ${dataFmt.format(pedido.dataEntrega)}',
                style: const TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ],
          ),

          const Divider(height: 24),

          // Itens
          ...pedido.itens.map((it) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Expanded(
                        child: Text(
                            '${it.nomeProduto}  (${it.unidade})',
                            style: const TextStyle(fontSize: 14))),
                    Text(
                      '${_qtdStr(it)} × ${moeda.format(it.precoAplicado)}',
                      style: const TextStyle(
                          color: Colors.grey, fontSize: 13),
                    ),
                    const SizedBox(width: 8),
                    Text(moeda.format(it.subtotal),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14)),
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
              Text(moeda.format(pedido.total),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                      color: AppTheme.corPrincipal)),
            ],
          ),

          if (pedido.observacao.isNotEmpty) ...[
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
                      child: Text(pedido.observacao,
                          style: const TextStyle(fontSize: 13))),
                ],
              ),
            ),
          ],

          const SizedBox(height: 24),

          // Status chips grandes
          Row(
            children: [
              _chipGrande(pedido.pago, 'Pago', Colors.green),
              const SizedBox(width: 8),
              _chipGrande(
                  pedido.entregue, 'Entregue', Colors.blue),
            ],
          ),

          const SizedBox(height: 16),

          // BOTÕES DE AÇÃO — grandes, claros
          _BotaoAcao(
            label: pedido.pago ? '✓ Pago' : 'Marcar como pago',
            icone: pedido.pago
                ? Icons.check_circle
                : Icons.payments_outlined,
            cor: pedido.pago ? Colors.green : AppTheme.corPrincipal,
            outline: pedido.pago,
            onTap: () async {
              final novo = !pedido.pago;

              await widget.fs.atualizarPago(pedido.id, novo);

              setState(() {
                pedido = pedido.copyWith(pago: novo);
              });

              _mostrarFeedback(
                'Pedido marcado como pago',
                Colors.green,
              );
            },
          ),

          const SizedBox(height: 10),

          _BotaoAcao(
            label: pedido.entregue ? 'Reabrir pedido' : 'Marcar como entregue',
            icone: pedido.entregue
                ? Icons.undo
                : Icons.local_shipping_outlined,
            cor: pedido.entregue ? Colors.grey : Colors.green,
            outline: pedido.entregue,
            onTap: () async {
              final novo = !pedido.entregue;

              await widget.fs.atualizarStatusPedido(
                pedido.id,
                novo ? 'entregue' : 'aberto',
              );

              setState(() {
                pedido = pedido.copyWith(
                  status: novo ? 'entregue' : 'aberto',
                );
              });

              _mostrarFeedback(
                'Pedido marcado como entregue',
                Colors.blue,
              );
            },
          ),

          const SizedBox(height: 10),

          _BotaoAcao(
            label: 'Compartilhar nota (PDF)',
            icone: Icons.share_outlined,
            cor: Colors.blueGrey,
            outline: true,
            onTap: () => PdfService.gerarECompartilhar(pedido),
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _BotaoAcao(
                  label: 'Editar',
                  icone: Icons.edit_outlined,
                  cor: Colors.orange,
                  outline: true,
                  onTap: () async {
                    Navigator.pop(context);

                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => NovoPedidoScreen(pedidoEditar: pedido),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: _BotaoAcao(
                  label: 'Excluir',
                  icone: Icons.delete_outline,
                  cor: Colors.red,
                  outline: true,
                  onTap: () async {
                    final confirmar = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('Excluir pedido'),
                        content: const Text('Tem certeza que deseja excluir?'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancelar'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('Excluir'),
                          ),
                        ],
                      ),
                    );

                    if (confirmar == true) {
                      await widget.fs.deletarPedido(pedido.id);
                      if (context.mounted) Navigator.pop(context);
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _mostrarFeedback(String texto, Color cor) {
    messengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(texto),
        backgroundColor: cor,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  String _qtdStr(ItemPedido it) => it.quantidade % 1 == 0
      ? it.quantidade.toInt().toString()
      : it.quantidade.toStringAsFixed(2);

  Widget _chipGrande(bool ativo, String label, Color cor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: ativo ? cor.withOpacity(0.12) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: ativo ? cor.withOpacity(0.4) : Colors.grey.shade300),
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
}

// ═══════════════════════════════════════════════════════════════════════════════
// WIDGETS COMPARTILHADOS
// ═══════════════════════════════════════════════════════════════════════════════

class _Chip extends StatelessWidget {
  final String label;
  final Color cor;
  const _Chip({required this.label, required this.cor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: cor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(label,
          style: TextStyle(
              color: cor, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}

class _BotaoAcao extends StatelessWidget {
  final String label;
  final IconData icone;
  final Color cor;
  final bool outline;
  final VoidCallback onTap;

  const _BotaoAcao({
    required this.label,
    required this.icone,
    required this.cor,
    required this.onTap,
    this.outline = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: outline
          ? OutlinedButton.icon(
              onPressed: onTap,
              icon: Icon(icone, color: cor),
              label: Text(label, style: TextStyle(color: cor, fontSize: 15)),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: BorderSide(color: cor),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            )
          : ElevatedButton.icon(
              onPressed: onTap,
              icon: Icon(icone),
              label: Text(label, style: const TextStyle(fontSize: 15)),
              style: ElevatedButton.styleFrom(
                backgroundColor: cor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
    );
  }
}

// ── helpers de data ───────────────────────────────────────────────────────────
DateTime _soData(DateTime d) => DateTime(d.year, d.month, d.day);

Widget _vazio(String filtro) => Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_outlined,
              size: 64,
              color: Colors.grey.shade300),
          const SizedBox(height: 12),
          Text(
            filtro == 'hoje'
                ? 'Nenhum pedido para hoje!'
                : 'Nenhum pedido para amanhã.',
            style: const TextStyle(color: Colors.grey, fontSize: 15),
          ),
        ],
      ),
    );
