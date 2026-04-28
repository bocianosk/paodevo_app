import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'pedidos_screen.dart';
import 'novo_pedido_screen.dart';
import 'clientes_screen.dart';
import 'produtos_screen.dart';
import 'gestao_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _aba = 0;
  final _auth = AuthService();

  final _telas = const [
    PedidosScreen(),
    ClientesScreen(),
    ProdutosScreen(),
  ];

  final _labels = ['Pedidos', 'Clientes', 'Produtos'];
  final _icons = [Icons.receipt_long, Icons.people, Icons.bakery_dining];

  void _fabAction() {
    switch (_aba) {
      case 0:
        Navigator.push(context,
            MaterialPageRoute(builder: (_) => const NovoPedidoScreen()));
        break;
      case 1:
        ClientesScreen.abrirFormGlobal(context);
        break;
      case 2:
        ProdutosScreen.abrirFormGlobal(context);
        break;
    }
  }

  String get _fabLabel {
    switch (_aba) {
      case 0:  return 'Novo pedido';
      case 1:  return 'Novo cliente';
      default: return 'Novo produto';
    }
  }

  IconData get _fabIcon {
    switch (_aba) {
      case 0:  return Icons.add_shopping_cart;
      case 1:  return Icons.person_add;
      default: return Icons.add;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_labels[_aba]),
        actions: [
          if (_aba == 0)
            IconButton(
              icon: const Icon(Icons.bar_chart_rounded),
              tooltip: 'Gestão',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const GestaoScreen()),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sair',
            onPressed: () async {
              final confirma = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Sair?'),
                  content: const Text('Deseja sair do aplicativo?'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancelar')),
                    TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Sair')),
                  ],
                ),
              );
              if (confirma == true) await _auth.sair();
            },
          ),
        ],
      ),
      body: _telas[_aba],
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _fabAction,
        icon: Icon(_fabIcon),
        label: Text(_fabLabel),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _aba,
        onDestinationSelected: (i) => setState(() => _aba = i),
        backgroundColor: Colors.white,
        indicatorColor: AppTheme.corPrincipal.withOpacity(0.15),
        destinations: List.generate(
          3,
          (i) => NavigationDestination(icon: Icon(_icons[i]), label: _labels[i]),
        ),
      ),
    );
  }
}
