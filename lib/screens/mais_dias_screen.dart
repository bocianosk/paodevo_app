import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import 'pedidos_dia_screen.dart';

class MaisDiasScreen extends StatelessWidget {
  final List<Pedido> todosPedidos;

  const MaisDiasScreen({super.key, required this.todosPedidos});

  @override
  Widget build(BuildContext context) {
    final hoje = _soData(DateTime.now());

    // Monta lista dos próximos 14 dias (a partir de depois de amanhã)
    final dias = List.generate(14, (i) => hoje.add(Duration(days: i + 2)));

    // Agrupa pedidos por dia de entrega
    Map<DateTime, List<Pedido>> porDia = {};
    for (final p in todosPedidos) {
      final d = _soData(p.dataEntrega);
      if (dias.contains(d)) {
        porDia.putIfAbsent(d, () => []).add(p);
      }
    }

    // Só mostra dias que têm pedido OU os próximos 14 de qualquer forma
    return Scaffold(
      appBar: AppBar(title: const Text('Próximos dias')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: dias.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final dia = dias[i];
          final pedidos = porDia[dia] ?? [];
          return _CardDia(
            dia: dia,
            pedidos: pedidos,
            onTap: pedidos.isNotEmpty
                ? () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PedidosDiaScreen(
                          dia: dia,
                          pedidos: pedidos,
                        ),
                      ),
                    )
                : null,
          );
        },
      ),
    );
  }
}

class _CardDia extends StatelessWidget {
  final DateTime dia;
  final List<Pedido> pedidos;
  final VoidCallback? onTap;

  const _CardDia({
    required this.dia,
    required this.pedidos,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final temPedidos = pedidos.isNotEmpty;
    final total = pedidos.fold(0.0, (s, p) => s + p.total);

    // Nomes dos dias em PT
    final nomeDia = _nomeDiaSemana(dia.weekday);
    final dataStr = DateFormat('dd/MM').format(dia);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: temPedidos ? Colors.white : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: temPedidos
                ? AppTheme.corPrincipal.withOpacity(0.25)
                : Colors.grey.shade200,
          ),
          boxShadow: temPedidos
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  )
                ]
              : null,
        ),
        child: Row(
          children: [
            // Data visual
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: temPedidos
                    ? AppTheme.corPrincipal
                    : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    dia.day.toString(),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color:
                          temPedidos ? Colors.white : Colors.grey.shade400,
                    ),
                  ),
                  Text(
                    dataStr.split('/')[1] == '01'
                        ? _nomeMes(dia.month)
                        : _nomeMes(dia.month),
                    style: TextStyle(
                      fontSize: 10,
                      color: temPedidos
                          ? Colors.white70
                          : Colors.grey.shade400,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 14),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nomeDia,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: temPedidos
                          ? Colors.black87
                          : Colors.grey.shade400,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    temPedidos
                        ? '${pedidos.length} pedido${pedidos.length > 1 ? 's' : ''}'
                        : 'Sem pedidos',
                    style: TextStyle(
                      color: temPedidos ? Colors.grey : Colors.grey.shade400,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            // Total + seta
            if (temPedidos) ...[
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    moeda.format(total),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.corPrincipal,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Icon(Icons.chevron_right,
                      color: AppTheme.corPrincipal, size: 18),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────
DateTime _soData(DateTime d) => DateTime(d.year, d.month, d.day);

String _nomeDiaSemana(int weekday) {
  const nomes = [
    'Segunda-feira',
    'Terça-feira',
    'Quarta-feira',
    'Quinta-feira',
    'Sexta-feira',
    'Sábado',
    'Domingo',
  ];
  return nomes[weekday - 1];
}

String _nomeMes(int mes) {
  const meses = [
    'jan','fev','mar','abr','mai','jun',
    'jul','ago','set','out','nov','dez'
  ];
  return meses[mes - 1];
}
