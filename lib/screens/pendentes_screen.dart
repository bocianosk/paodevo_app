import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/firestore_service.dart';
import '../services/pdf_service.dart';
import '../theme/app_theme.dart';
import 'novo_pedido_screen.dart';

// Chave global para snackbar fora de contexto (mesma usada no main.dart)
import 'package:padaria_app/main.dart';

class PendentesScreen extends StatelessWidget {
  const PendentesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final fs = FirestoreService();

    return Scaffold(
      appBar: AppBar(title: const Text('Pendentes')),
      body: StreamBuilder<List<Pedido>>(
        stream: fs.streamPedidos(),
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final hoje = _soData(DateTime.now());

          // Pendente = não entregue OU não pago (ou ambos)
          final pendentes = snap.data!
              .where((p) => !p.entregue || !p.pago)
              .toList();

          // Ordena: mais antigo primeiro (quanto mais tempo pendente, mais urgente)
          pendentes.sort((a, b) => a.dataEntrega.compareTo(b.dataEntrega));

          if (pendentes.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline,
                      size: 72, color: Colors.green.shade300),
                  const SizedBox(height: 16),
                  const Text(
                    'Tudo em dia! 🎉',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.green),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Nenhum pedido pendente.',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          // Conta por categoria para o cabeçalho
          final naoEntregues = pendentes.where((p) => !p.entregue).length;
          final naoPagos = pendentes.where((p) => !p.pago).length;

          return Column(
            children: [
              // ── Resumo no topo ────────────────────────────────────────
              _ResumoTopo(
                total: pendentes.length,
                naoEntregues: naoEntregues,
                naoPagos: naoPagos,
              ),

              // ── Lista ─────────────────────────────────────────────────
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  itemCount: pendentes.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final p = pendentes[i];
                    final urgencia = _calcUrgencia(p.dataEntrega, hoje);
                    return _CardPendente(
                      pedido: p,
                      urgencia: urgencia,
                      diasAtraso: hoje.difference(_soData(p.dataEntrega)).inDays,
                      onTap: () => _mostrarDetalhes(context, p, fs),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _mostrarDetalhes(BuildContext ctx, Pedido p, FirestoreService fs) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _DetalhesPendente(pedido: p, fs: fs),
    );
  }
}

// ─── Urgência ─────────────────────────────────────────────────────────────────
enum _Urgencia { hoje, atrasado, futuro }

_Urgencia _calcUrgencia(DateTime dataEntrega, DateTime hoje) {
  final d = _soData(dataEntrega);
  if (d == hoje) return _Urgencia.hoje;
  if (d.isBefore(hoje)) return _Urgencia.atrasado;
  return _Urgencia.futuro;
}

// ═══════════════════════════════════════════════════════════════════════════════
// RESUMO DO TOPO
// ═══════════════════════════════════════════════════════════════════════════════
class _ResumoTopo extends StatelessWidget {
  final int total;
  final int naoEntregues;
  final int naoPagos;

  const _ResumoTopo({
    required this.total,
    required this.naoEntregues,
    required this.naoPagos,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          _MiniCard(
            label: 'Total pendentes',
            valor: total.toString(),
            cor: Colors.red,
            icone: Icons.pending_actions,
          ),
          const SizedBox(width: 10),
          _MiniCard(
            label: 'Não entregues',
            valor: naoEntregues.toString(),
            cor: Colors.orange,
            icone: Icons.local_shipping_outlined,
          ),
          const SizedBox(width: 10),
          _MiniCard(
            label: 'Não pagos',
            valor: naoPagos.toString(),
            cor: Colors.deepOrange,
            icone: Icons.payments_outlined,
          ),
        ],
      ),
    );
  }
}

class _MiniCard extends StatelessWidget {
  final String label;
  final String valor;
  final Color cor;
  final IconData icone;

  const _MiniCard({
    required this.label,
    required this.valor,
    required this.cor,
    required this.icone,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: cor.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: cor.withOpacity(0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icone, size: 16, color: cor),
            const SizedBox(height: 6),
            Text(
              valor,
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 20, color: cor),
            ),
            Text(
              label,
              style: TextStyle(color: cor.withOpacity(0.7), fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// CARD DO PENDENTE — cor muda conforme urgência
// ═══════════════════════════════════════════════════════════════════════════════
class _CardPendente extends StatelessWidget {
  final Pedido pedido;
  final _Urgencia urgencia;
  final int diasAtraso;
  final VoidCallback onTap;

  const _CardPendente({
    required this.pedido,
    required this.urgencia,
    required this.diasAtraso,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final dataFmt = DateFormat('dd/MM');

    // Cores e textos por urgência
    final Color corBorda;
    final Color corFundo;
    final Color corIcone;
    final String labelUrgencia;
    final IconData iconeUrgencia;

    switch (urgencia) {
      case _Urgencia.atrasado:
        corBorda = Colors.red.shade400;
        corFundo = Colors.red.shade50;
        corIcone = Colors.red.shade400;
        labelUrgencia = diasAtraso == 1
            ? '1 dia atrasado'
            : '$diasAtraso dias atrasado';
        iconeUrgencia = Icons.warning_rounded;
        break;
      case _Urgencia.hoje:
        corBorda = Colors.amber.shade400;
        corFundo = Colors.amber.shade50;
        corIcone = Colors.amber.shade700;
        labelUrgencia = 'Para hoje';
        iconeUrgencia = Icons.schedule;
        break;
      case _Urgencia.futuro:
        corBorda = Colors.grey.shade300;
        corFundo = Colors.white;
        corIcone = Colors.grey;
        labelUrgencia = 'Entrega ${dataFmt.format(pedido.dataEntrega)}';
        iconeUrgencia = Icons.calendar_today_outlined;
        break;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: corFundo,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: corBorda, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Ícone de urgência
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: corIcone.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Icon(iconeUrgencia, color: corIcone, size: 22),
                ),
              ),
              const SizedBox(width: 12),

              // Conteúdo
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pedido.nomeCliente,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      labelUrgencia,
                      style: TextStyle(
                          color: corIcone,
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (!pedido.entregue) ...[
                          _Chip(
                            label: 'Não entregue',
                            cor: Colors.orange,
                          ),
                          const SizedBox(width: 6),
                        ],
                        if (!pedido.pago)
                          _Chip(
                            label: 'Não pago',
                            cor: Colors.deepOrange,
                          ),
                        if (pedido.entregue && !pedido.pago)
                          const SizedBox.shrink(),
                      ],
                    ),
                  ],
                ),
              ),

              // Valor + nº
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    moeda.format(pedido.total),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: AppTheme.corPrincipal),
                  ),
                  Text(
                    '#${pedido.numeroPedido}',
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
}

// ═══════════════════════════════════════════════════════════════════════════════
// DETALHES — igual ao padrão do pedidos_screen com copyWith + feedback
// ═══════════════════════════════════════════════════════════════════════════════
class _DetalhesPendente extends StatefulWidget {
  final Pedido pedido;
  final FirestoreService fs;

  const _DetalhesPendente({required this.pedido, required this.fs});

  @override
  State<_DetalhesPendente> createState() => _DetalhesPendenteState();
}

class _DetalhesPendenteState extends State<_DetalhesPendente> {
  late Pedido pedido;

  @override
  void initState() {
    super.initState();
    pedido = widget.pedido;
  }

  void _feedback(String texto, Color cor) {
    messengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(texto),
        backgroundColor: cor,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final dataFmt = DateFormat('dd/MM/yyyy');
    final hoje = _soData(DateTime.now());
    final urgencia = _calcUrgencia(pedido.dataEntrega, hoje);
    final diasAtraso =
        hoje.difference(_soData(pedido.dataEntrega)).inDays;

    // Cor de destaque conforme urgência
    final Color corDestaque = urgencia == _Urgencia.atrasado
        ? Colors.red.shade400
        : urgencia == _Urgencia.hoje
            ? Colors.amber.shade700
            : Colors.grey;

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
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

          // Badge de urgência
          if (urgencia != _Urgencia.futuro)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: corDestaque.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border:
                    Border.all(color: corDestaque.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    urgencia == _Urgencia.atrasado
                        ? Icons.warning_rounded
                        : Icons.schedule,
                    size: 15,
                    color: corDestaque,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    urgencia == _Urgencia.atrasado
                        ? (diasAtraso == 1
                            ? '1 dia atrasado!'
                            : '$diasAtraso dias atrasado!')
                        : 'Entrega hoje!',
                    style: TextStyle(
                        color: corDestaque,
                        fontWeight: FontWeight.bold,
                        fontSize: 13),
                  ),
                ],
              ),
            ),

          // Cabeçalho
          Row(
            children: [
              Expanded(
                child: Text(pedido.nomeCliente,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 20)),
              ),
              Text('#${pedido.numeroPedido}',
                  style: const TextStyle(color: Colors.grey, fontSize: 14)),
            ],
          ),
          if (pedido.enderecoCliente.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.place_outlined, size: 14, color: Colors.grey),
              const SizedBox(width: 4),
              Text(pedido.enderecoCliente,
                  style:
                      const TextStyle(color: Colors.grey, fontSize: 13)),
            ]),
          ],
          const SizedBox(height: 4),
          Row(children: [
            const Icon(Icons.local_shipping_outlined,
                size: 14, color: Colors.grey),
            const SizedBox(width: 4),
            Text('Entrega: ${dataFmt.format(pedido.dataEntrega)}',
                style: const TextStyle(color: Colors.grey, fontSize: 13)),
          ]),

          const Divider(height: 24),

          // Itens
          ...pedido.itens.map((it) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Expanded(
                        child: Text('${it.nomeProduto}  (${it.unidade})',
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

          const SizedBox(height: 20),

          // Chips de status
          Row(
            children: [
              _chipGrande(pedido.pago, 'Pago', Colors.green),
              const SizedBox(width: 8),
              _chipGrande(pedido.entregue, 'Entregue', Colors.blue),
            ],
          ),

          const SizedBox(height: 16),

          // ── BOTÃO PAGO ──────────────────────────────────────────────
          _BotaoAcao(
            label: pedido.pago ? '✓ Pago' : 'Marcar como pago',
            icone:
                pedido.pago ? Icons.check_circle : Icons.payments_outlined,
            cor: pedido.pago ? Colors.green : AppTheme.corPrincipal,
            outline: pedido.pago,
            onTap: () async {
              final novo = !pedido.pago;
              await widget.fs.atualizarPago(pedido.id, novo);
              setState(() => pedido = pedido.copyWith(pago: novo));
              _feedback(
                novo ? 'Marcado como pago ✓' : 'Pagamento desfeito',
                novo ? Colors.green : Colors.grey,
              );
            },
          ),

          const SizedBox(height: 10),

          // ── BOTÃO ENTREGUE ───────────────────────────────────────────
          _BotaoAcao(
            label: pedido.entregue ? 'Reabrir pedido' : 'Marcar como entregue',
            icone: pedido.entregue
                ? Icons.undo
                : Icons.local_shipping_outlined,
            cor: pedido.entregue ? Colors.grey : Colors.green,
            outline: pedido.entregue,
            onTap: () async {
              final novoStatus = pedido.entregue ? 'aberto' : 'entregue';
              await widget.fs
                  .atualizarStatusPedido(pedido.id, novoStatus);
              setState(() =>
                  pedido = pedido.copyWith(status: novoStatus));
              _feedback(
                novoStatus == 'entregue'
                    ? 'Marcado como entregue ✓'
                    : 'Pedido reaberto',
                novoStatus == 'entregue' ? Colors.blue : Colors.grey,
              );
            },
          ),

          const SizedBox(height: 10),

          // ── COMPARTILHAR PDF ─────────────────────────────────────────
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
              // ── EDITAR ───────────────────────────────────────────────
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
                        builder: (_) =>
                            NovoPedidoScreen(pedidoEditar: pedido),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              // ── EXCLUIR ──────────────────────────────────────────────
              Expanded(
                child: _BotaoAcao(
                  label: 'Excluir',
                  icone: Icons.delete_outline,
                  cor: Colors.red,
                  outline: true,
                  onTap: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('Excluir pedido?'),
                        content:
                            const Text('Essa ação não pode ser desfeita.'),
                        actions: [
                          TextButton(
                              onPressed: () =>
                                  Navigator.pop(context, false),
                              child: const Text('Cancelar')),
                          TextButton(
                              onPressed: () =>
                                  Navigator.pop(context, true),
                              child: const Text('Excluir',
                                  style:
                                      TextStyle(color: Colors.red))),
                        ],
                      ),
                    );
                    if (ok == true) {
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

  Widget _chipGrande(bool ativo, String label, Color cor) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: ativo ? cor.withOpacity(0.12) : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color:
                    ativo ? cor.withOpacity(0.4) : Colors.grey.shade300),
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

  String _qtdStr(ItemPedido it) => it.quantidade % 1 == 0
      ? it.quantidade.toInt().toString()
      : it.quantidade.toStringAsFixed(2);
}

// ═══════════════════════════════════════════════════════════════════════════════
// WIDGETS INTERNOS REUTILIZÁVEIS
// ═══════════════════════════════════════════════════════════════════════════════
class _Chip extends StatelessWidget {
  final String label;
  final Color cor;
  const _Chip({required this.label, required this.cor});

  @override
  Widget build(BuildContext context) => Container(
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

// ── helpers ───────────────────────────────────────────────────────────────────
DateTime _soData(DateTime d) => DateTime(d.year, d.month, d.day);
