import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

class GestaoScreen extends StatefulWidget {
  const GestaoScreen({super.key});

  @override
  State<GestaoScreen> createState() => _GestaoScreenState();
}

class _GestaoScreenState extends State<GestaoScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestão'),
        bottom: TabBar(
          controller: _tabs,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Hoje'),
            Tab(text: 'Este mês'),
            Tab(text: 'Geral'),
          ],
        ),
      ),
      body: StreamBuilder<List<Pedido>>(
        stream: FirestoreService().streamPedidos(),
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final pedidos = snap.data!;
          if (pedidos.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.bar_chart, size: 64, color: Colors.grey),
                  SizedBox(height: 12),
                  Text('Nenhum pedido ainda.',
                      style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          final hoje = _soData(DateTime.now());
          final pedidosHoje = pedidos
              .where((p) => _soData(p.dataEntrega) == hoje)
              .toList();
          final pedidosMes = pedidos
              .where((p) =>
                  p.dataEntrega.month == hoje.month &&
                  p.dataEntrega.year == hoje.year)
              .toList();

          return TabBarView(
            controller: _tabs,
            children: [
              _AbaResumo(
                  titulo: 'Hoje',
                  pedidos: pedidosHoje,
                  mostrarPorCliente: true),
              _AbaResumo(
                  titulo: 'Este mês',
                  pedidos: pedidosMes,
                  mostrarPorDia: true),
              _AbaResumo(
                  titulo: 'Total geral',
                  pedidos: pedidos,
                  mostrarPorCliente: true),
            ],
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// ABA DE RESUMO
// ═══════════════════════════════════════════════════════════════════════════════
class _AbaResumo extends StatelessWidget {
  final String titulo;
  final List<Pedido> pedidos;
  final bool mostrarPorCliente;
  final bool mostrarPorDia;

  const _AbaResumo({
    required this.titulo,
    required this.pedidos,
    this.mostrarPorCliente = false,
    this.mostrarPorDia = false,
  });

  @override
  Widget build(BuildContext context) {
    final moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final totalGeral = pedidos.fold(0.0, (s, p) => s + p.total);
    final totalPago =
        pedidos.where((p) => p.pago).fold(0.0, (s, p) => s + p.total);
    final totalPendente = totalGeral - totalPago;
    final entregues = pedidos.where((p) => p.entregue).length;
    final totalItens = pedidos.fold(
        0,
        (s, p) => s +
            p.itens.fold(
                0,
                (si, it) =>
                    si + (it.quantidade % 1 == 0 ? it.quantidade.toInt() : 1)));

    if (pedidos.isEmpty) {
      return Center(
        child: Text('Nenhum pedido em $titulo.',
            style: const TextStyle(color: Colors.grey)),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ── Cards de KPI ─────────────────────────────────────────────────
        Row(
          children: [
            _KpiCard(
              label: 'Total faturado',
              valor: moeda.format(totalGeral),
              icone: Icons.attach_money,
              cor: AppTheme.corPrincipal,
            ),
            const SizedBox(width: 10),
            _KpiCard(
              label: 'Pedidos',
              valor: pedidos.length.toString(),
              icone: Icons.receipt_long,
              cor: Colors.blueGrey,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _KpiCard(
              label: 'Recebido',
              valor: moeda.format(totalPago),
              icone: Icons.check_circle_outline,
              cor: Colors.green,
            ),
            const SizedBox(width: 10),
            _KpiCard(
              label: 'Pendente',
              valor: moeda.format(totalPendente),
              icone: Icons.hourglass_bottom_outlined,
              cor: Colors.deepOrange,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _KpiCard(
              label: 'Entregues',
              valor:
                  '$entregues de ${pedidos.length}',
              icone: Icons.local_shipping_outlined,
              cor: Colors.blue,
            ),
            const SizedBox(width: 10),
            _KpiCard(
              label: 'Itens vendidos',
              valor: totalItens.toString(),
              icone: Icons.bakery_dining,
              cor: Colors.amber.shade700,
            ),
          ],
        ),

        const SizedBox(height: 20),

        // ── Por dia (aba do mês) ──────────────────────────────────────────
        if (mostrarPorDia) ...[
          _titulo('Por dia'),
          const SizedBox(height: 10),
          ..._buildPorDia(pedidos, moeda),
          const SizedBox(height: 20),
        ],

        // ── Por cliente ───────────────────────────────────────────────────
        if (mostrarPorCliente) ...[
          _titulo('Por cliente'),
          const SizedBox(height: 10),
          ..._buildPorCliente(pedidos, moeda),
        ],
      ],
    );
  }

  List<Widget> _buildPorDia(List<Pedido> pedidos, NumberFormat moeda) {
    // Agrupa por data de entrega
    final Map<DateTime, List<Pedido>> porDia = {};
    for (final p in pedidos) {
      final d = _soData(p.dataEntrega);
      porDia.putIfAbsent(d, () => []).add(p);
    }

    final dias = porDia.keys.toList()..sort((a, b) => b.compareTo(a));
    final dataFmt = DateFormat('dd/MM  EEE', 'pt_BR');

    return dias.map((d) {
      final ps = porDia[d]!;
      final total = ps.fold(0.0, (s, p) => s + p.total);
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            Text(dataFmt.format(d),
                style: const TextStyle(fontWeight: FontWeight.w500)),
            const Spacer(),
            Text('${ps.length} ped.',
                style: const TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(width: 12),
            Text(moeda.format(total),
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.corPrincipal)),
          ],
        ),
      );
    }).toList();
  }

  List<Widget> _buildPorCliente(List<Pedido> pedidos, NumberFormat moeda) {
    // Agrupa por cliente
    final Map<String, _ResumoCliente> porCliente = {};
    for (final p in pedidos) {
      porCliente.putIfAbsent(
          p.nomeCliente, () => _ResumoCliente(nome: p.nomeCliente));
      porCliente[p.nomeCliente]!.total += p.total;
      porCliente[p.nomeCliente]!.qtd += 1;
      porCliente[p.nomeCliente]!.pago += p.pago ? p.total : 0;
    }

    final lista = porCliente.values.toList()
      ..sort((a, b) => b.total.compareTo(a.total));

    return lista.map((c) {
      final pendente = c.total - c.pago;
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: AppTheme.corPrincipal.withOpacity(0.1),
              radius: 20,
              child: Text(
                c.nome.substring(0, 1).toUpperCase(),
                style: const TextStyle(
                    color: AppTheme.corPrincipal,
                    fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.nome,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text('${c.qtd} pedido${c.qtd > 1 ? 's' : ''}',
                      style: const TextStyle(
                          color: Colors.grey, fontSize: 12)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(moeda.format(c.total),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.corPrincipal,
                        fontSize: 14)),
                if (pendente > 0)
                  Text('${moeda.format(pendente)} pend.',
                      style: const TextStyle(
                          color: Colors.deepOrange, fontSize: 11)),
              ],
            ),
          ],
        ),
      );
    }).toList();
  }

  Widget _titulo(String t) => Text(t,
      style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 15,
          color: AppTheme.corPrincipal));
}

// ═══════════════════════════════════════════════════════════════════════════════
// KPI CARD
// ═══════════════════════════════════════════════════════════════════════════════
class _KpiCard extends StatelessWidget {
  final String label;
  final String valor;
  final IconData icone;
  final Color cor;

  const _KpiCard({
    required this.label,
    required this.valor,
    required this.icone,
    required this.cor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: cor.withOpacity(0.2)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 4,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icone, size: 16, color: cor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(label,
                      style: TextStyle(
                          color: cor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              valor,
              style: const TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// HELPERS
// ═══════════════════════════════════════════════════════════════════════════════
class _ResumoCliente {
  final String nome;
  double total = 0;
  int qtd = 0;
  double pago = 0;
  _ResumoCliente({required this.nome});
}

DateTime _soData(DateTime d) => DateTime(d.year, d.month, d.day);
