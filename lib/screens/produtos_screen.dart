import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

class ProdutosScreen extends StatelessWidget {
  const ProdutosScreen({super.key});

  /// Chamado pelo FAB do HomeScreen
  static void abrirFormGlobal(BuildContext context, {Produto? produto}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => _FormProduto(produto: produto, fs: FirestoreService()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fs = FirestoreService();
    final moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    return StreamBuilder<List<Produto>>(
      stream: fs.streamProdutos(),
      builder: (_, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final produtos = snap.data!;
        if (produtos.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.bakery_dining_outlined, size: 64, color: Colors.grey),
                SizedBox(height: 12),
                Text('Nenhum produto cadastrado.',
                    style: TextStyle(color: Colors.grey)),
                SizedBox(height: 6),
                Text('Toque em "Novo produto" para adicionar.',
                    style: TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          itemCount: produtos.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final p = produtos[i];
            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppTheme.corPrincipal.withOpacity(0.1),
                  child: const Icon(Icons.bakery_dining,
                      color: AppTheme.corPrincipal, size: 20),
                ),
                title: Text(p.nome,
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: p.ativo ? Colors.black87 : Colors.grey)),
                subtitle: Text(
                    '${moeda.format(p.precoUnitario)} / ${p.unidade}'
                    '${p.ativo ? '' : ' · inativo'}'),
                trailing: PopupMenuButton<String>(
                  onSelected: (v) {
                    if (v == 'editar') abrirFormGlobal(context, produto: p);
                    if (v == 'toggle') {
                      fs.salvarProduto(Produto(
                        id: p.id,
                        nome: p.nome,
                        precoUnitario: p.precoUnitario,
                        unidade: p.unidade,
                        ativo: !p.ativo,
                      ));
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'editar', child: Text('Editar')),
                    PopupMenuItem(
                        value: 'toggle',
                        child: Text(p.ativo ? 'Desativar' : 'Ativar')),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ─── Form Produto ─────────────────────────────────────────────────────────────

class _FormProduto extends StatefulWidget {
  final Produto? produto;
  final FirestoreService fs;
  const _FormProduto({this.produto, required this.fs});

  @override
  State<_FormProduto> createState() => _FormProdutoState();
}

class _FormProdutoState extends State<_FormProduto> {
  final _nome = TextEditingController();
  final _preco = TextEditingController();
  String _unidade = 'unidade';
  bool _salvando = false;

  // Unidades que permitem decimal (peso)
  static const _unidadesDecimais = {'kg', '100g'};

  bool get _permiteDecimal => _unidadesDecimais.contains(_unidade);

  @override
  void initState() {
    super.initState();
    if (widget.produto != null) {
      final p = widget.produto!;
      _nome.text = p.nome;
      _preco.text = p.precoUnitario.toStringAsFixed(2);
      _unidade = p.unidade;
    }
  }

  @override
  void dispose() {
    _nome.dispose();
    _preco.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_nome.text.trim().isEmpty) return;
    final preco = double.tryParse(_preco.text.replaceAll(',', '.')) ?? 0;
    setState(() => _salvando = true);
    final p = Produto(
      id: widget.produto?.id ?? '',
      nome: _nome.text.trim(),
      precoUnitario: preco,
      unidade: _unidade,
      ativo: widget.produto?.ativo ?? true,
    );
    await widget.fs.salvarProduto(p);
    if (mounted) Navigator.pop(context);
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
          Text(widget.produto == null ? 'Novo produto' : 'Editar produto',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const Gap(16),
          TextField(
              controller: _nome,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Nome do produto *')),
          const Gap(10),
          TextField(
              controller: _preco,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                  labelText: 'Preço unitário', prefixText: 'R\$ ')),
          const Gap(10),
          DropdownButtonFormField<String>(
            value: _unidade,
            decoration: const InputDecoration(labelText: 'Unidade de medida'),
            items: ['unidade', 'dúzia', 'kg', '100g', 'pacote']
                .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                .toList(),
            onChanged: (v) => setState(() => _unidade = v!),
          ),
          if (_permiteDecimal) ...[
            const Gap(8),
            Row(
              children: [
                const Icon(Icons.info_outline, size: 14, color: Colors.grey),
                const SizedBox(width: 4),
                Text('Quantidade em $_unidade permite decimais (ex: 1,5)',
                    style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ],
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
