import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/firestore_service.dart';
import '../services/pdf_service.dart';
import '../theme/app_theme.dart';

class PedidosDiaScreen extends StatelessWidget {
  final DateTime dia;
  final List<Pedido> pedidos;

  const PedidosDiaScreen(
      {super.key, required this.dia, required this.pedidos});

  @override
  Widget build(BuildContext context) {
    final moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final total = pedidos.fold(0.0, (s, p) => s + p.total);
    final dataStr = DateFormat('EEEE, dd/MM/yyyy', 'pt_BR').format(dia);
    final fs = FirestoreService();

    return Scaffold(
      appBar: AppBar(
        title: Text(DateFormat('dd/MM').format(dia)),
      ),
      body: Column(
        children: [
          // Resumo do dia
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.corPrincipal,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dataStr,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${pedidos.length} pedido${pedidos.length > 1 ? 's' : ''}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18),
                      ),
                    ],
                  ),
                ),
                Text(
                  moeda.format(total),
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 20),
                ),
              ],
            ),
          ),

          // Lista
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              itemCount: pedidos.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final p = pedidos[i];
                return _CardPedidoDia(
                  pedido: p,
                  onTap: () => _mostrarDetalhes(context, p, fs),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _mostrarDetalhes(
      BuildContext ctx, Pedido p, FirestoreService fs) {
    final moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        expand: false,
        builder: (__, ctrl) => ListView(
          controller: ctrl,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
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
            Text(p.nomeCliente,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 20)),
            if (p.enderecoCliente.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(p.enderecoCliente,
                  style: const TextStyle(color: Colors.grey)),
            ],
            const Divider(height: 24),
            ...p.itens.map((it) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Expanded(
                          child: Text(
                              '${it.nomeProduto} (${it.unidade})')),
                      Text(
                          '${it.quantidade % 1 == 0 ? it.quantidade.toInt() : it.quantidade.toStringAsFixed(2)} × ${moeda.format(it.precoAplicado)}',
                          style: const TextStyle(color: Colors.grey)),
                      const SizedBox(width: 8),
                      Text(moeda.format(it.subtotal),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                )),
            const Divider(height: 24),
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
            const SizedBox(height: 24),
            // Botão pago
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  await fs.atualizarPago(p.id, !p.pago);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                icon: Icon(
                    p.pago ? Icons.check_circle : Icons.payments_outlined),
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
            // Botão entregue
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  await fs.atualizarStatusPedido(
                      p.id, p.entregue ? 'aberto' : 'entregue');
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                icon: Icon(p.entregue ? Icons.undo : Icons.local_shipping_outlined),
                label: Text(
                    p.entregue ? 'Reabrir' : 'Marcar entregue',
                    style: const TextStyle(fontSize: 15)),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 10),
            // Compartilhar PDF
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
}

class _CardPedidoDia extends StatelessWidget {
  final Pedido pedido;
  final VoidCallback onTap;

  const _CardPedidoDia({required this.pedido, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 6,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppTheme.corPrincipal.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text('#${pedido.numeroPedido}',
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.corPrincipal)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(pedido.nomeCliente,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      _chip(
                          pedido.entregue ? 'Entregue' : 'Aberto',
                          pedido.entregue ? Colors.green : Colors.orange),
                      const SizedBox(width: 6),
                      _chip(
                          pedido.pago ? 'Pago' : 'Pendente',
                          pedido.pago
                              ? Colors.green
                              : Colors.deepOrange),
                    ],
                  ),
                ],
              ),
            ),
            Text(moeda.format(pedido.total),
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.corPrincipal,
                    fontSize: 15)),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, Color cor) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: cor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(5),
        ),
        child: Text(label,
            style: TextStyle(
                color: cor,
                fontSize: 11,
                fontWeight: FontWeight.w600)),
      );
}
