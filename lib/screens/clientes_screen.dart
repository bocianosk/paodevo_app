import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import '../models/models.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

class ClientesScreen extends StatelessWidget {
  const ClientesScreen({super.key});

  /// Chamado pelo FAB do HomeScreen
  static Future<Cliente?> abrirFormGlobal(BuildContext context, {Cliente? cliente}) {
    return showModalBottomSheet<Cliente>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => _FormCliente(cliente: cliente, fs: FirestoreService()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fs = FirestoreService();
    return StreamBuilder<List<Cliente>>(
      stream: fs.streamClientes(),
      builder: (_, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final clientes = snap.data!;
        if (clientes.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.people_outline, size: 64, color: Colors.grey),
                SizedBox(height: 12),
                Text('Nenhum cliente cadastrado.',
                    style: TextStyle(color: Colors.grey)),
                SizedBox(height: 6),
                Text('Toque em "Novo cliente" para adicionar.',
                    style: TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          itemCount: clientes.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final c = clientes[i];
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppTheme.corPrincipal.withOpacity(0.1),
                  child: Text(
                    c.nome.substring(0, 1).toUpperCase(),
                    style: const TextStyle(
                        color: AppTheme.corPrincipal, fontWeight: FontWeight.bold),
                  ),
                ),
                title: Text(c.nome,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${c.tipo}${c.telefone.isNotEmpty ? ' · ${c.telefone}' : ''}'),
                trailing: PopupMenuButton<String>(
                  onSelected: (v) {
                    if (v == 'editar') abrirFormGlobal(context, cliente: c);
                    if (v == 'deletar') _confirmarDelete(context, fs, c);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'editar', child: Text('Editar')),
                    PopupMenuItem(value: 'deletar', child: Text('Deletar')),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _confirmarDelete(BuildContext ctx, FirestoreService fs, Cliente c) {
    showDialog(
      context: ctx,
      builder: (_) => AlertDialog(
        title: const Text('Deletar cliente?'),
        content: Text('Deseja remover "${c.nome}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar')),
          TextButton(
            onPressed: () {
              fs.deletarCliente(c.id);
              Navigator.pop(ctx);
            },
            child: const Text('Deletar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

// ─── Form Cliente ─────────────────────────────────────────────────────────────

class _FormCliente extends StatefulWidget {
  final Cliente? cliente;
  final FirestoreService fs;
  const _FormCliente({this.cliente, required this.fs});

  @override
  State<_FormCliente> createState() => _FormClienteState();
}

class _FormClienteState extends State<_FormCliente> {
  final _nome = TextEditingController();
  final _telefone = TextEditingController();
  final _endereco = TextEditingController();
  String _tipo = 'particular';
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    if (widget.cliente != null) {
      final c = widget.cliente!;
      _nome.text = c.nome;
      _telefone.text = c.telefone;
      _endereco.text = c.endereco;
      _tipo = c.tipo;
    }
  }

  @override
  void dispose() {
    _nome.dispose();
    _telefone.dispose();
    _endereco.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_nome.text.trim().isEmpty) return;
    setState(() => _salvando = true);
    final c = Cliente(
      id: widget.cliente?.id ?? '',
      nome: _nome.text.trim(),
      telefone: _telefone.text.trim(),
      endereco: _endereco.text.trim(),
      tipo: _tipo,
    );
    await widget.fs.salvarCliente(c);
    if (mounted) Navigator.pop(context, c);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.cliente == null ? 'Novo cliente' : 'Editar cliente',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const Gap(16),
          TextField(
              controller: _nome,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nome *')),
          const Gap(10),
          TextField(
              controller: _telefone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Telefone')),
          const Gap(10),
          TextField(
              controller: _endereco,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Endereço')),
          const Gap(10),
          DropdownButtonFormField<String>(
            value: _tipo,
            decoration: const InputDecoration(labelText: 'Tipo'),
            items: ['particular', 'mercado', 'loja', 'restaurante']
                .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                .toList(),
            onChanged: (v) => setState(() => _tipo = v!),
          ),
          const Gap(20),
          SizedBox(
            width: double.infinity,
            child: _salvando
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton(onPressed: _salvar, child: const Text('Salvar')),
          ),
        ],
      ),
    );
  }
}
