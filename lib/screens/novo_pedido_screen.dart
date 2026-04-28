  import 'package:flutter/material.dart';
  import 'package:flutter/services.dart';
  import 'package:gap/gap.dart';
  import 'package:intl/intl.dart';
  import '../models/models.dart';
  import '../services/firestore_service.dart';
  import '../services/pdf_service.dart';
  import '../theme/app_theme.dart';
  import 'clientes_screen.dart';

  class NovoPedidoScreen extends StatefulWidget {
    final Pedido? pedidoEditar;

    const NovoPedidoScreen({super.key, this.pedidoEditar});

    @override
    State<NovoPedidoScreen> createState() => _NovoPedidoScreenState();
  }

  class _NovoPedidoScreenState extends State<NovoPedidoScreen> {
    final _fs = FirestoreService();
    final _moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    Cliente? _clienteSelecionado;
    DateTime _dataEntrega = DateTime.now();
    final Map<String, _ItemTemp> _itens = {};
    final _obsController = TextEditingController();
    bool _salvando = false;

    double get _total => _itens.values.fold(0, (s, i) => s + i.subtotal);

    @override
    void dispose() {
      _obsController.dispose();
      super.dispose();
    }

    // ── Selecionar data de entrega ─────────────────────────────────────────────
    Future<void> _selecionarData() async {
      final picked = await showDatePicker(
        context: context,
        initialDate: _dataEntrega,
        firstDate: DateTime.now().subtract(const Duration(days: 1)),
        lastDate: DateTime.now().add(const Duration(days: 60)),
        locale: const Locale('pt', 'BR'),

        builder: (ctx, child) {
          return Localizations.override(
            context: ctx,
            locale: const Locale('pt', 'BR'),
            child: Theme(
              data: Theme.of(ctx).copyWith(
                colorScheme: ColorScheme.light(
                  primary: AppTheme.corPrincipal,
                ),
              ),
              child: child!,
            ),
          );
        },
      );

      if (picked != null) {
        setState(() => _dataEntrega = picked);
      }
    }

    // ── Toggle produto ─────────────────────────────────────────────────────────
    void _toggleItem(Produto p) {
      setState(() {
        if (_itens.containsKey(p.id)) {
          _itens.remove(p.id);
        } else {
          _itens[p.id] = _ItemTemp(produto: p);
        }
      });
    }

    // ── Salvar e gerar PDF ─────────────────────────────────────────────────────
    Future<void> _salvarEGerar() async {
      if (_clienteSelecionado == null) {
        _snack('Selecione um cliente antes de continuar.');
        return;
      }
      if (_itens.isEmpty) {
        _snack('Adicione pelo menos um produto.');
        return;
      }

      setState(() => _salvando = true);

      final pedido = Pedido(
        id: '',
        clienteId: _clienteSelecionado!.id,
        nomeCliente: _clienteSelecionado!.nome,
        enderecoCliente: _clienteSelecionado!.endereco,
        data: DateTime.now(),
        dataEntrega: _dataEntrega,
        total: _total,
        observacao: _obsController.text.trim(),
        itens: _itens.values
            .map((i) => ItemPedido(
                  produtoId: i.produto.id,
                  nomeProduto: i.produto.nome,
                  quantidade: i.quantidade,
                  precoAplicado: i.precoAplicado,
                  unidade: i.produto.unidade,
                ))
            .toList(),
        numeroPedido: 0,
      );

      try {
        await _fs.salvarPedido(pedido);
        await PdfService.gerarECompartilhar(pedido);
        if (mounted) Navigator.pop(context);
      } catch (e) {
        _snack('Erro ao salvar: $e');
      } finally {
        if (mounted) setState(() => _salvando = false);
      }
    }

    void _snack(String msg) =>
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

    @override
    Widget build(BuildContext context) {
      final dataFmt = DateFormat('dd/MM/yyyy');
      final hoje = _soData(DateTime.now());
      final entregaHoje = _soData(_dataEntrega) == hoje;
      final entregaAmanha =
          _soData(_dataEntrega) == hoje.add(const Duration(days: 1));

      String labelData = dataFmt.format(_dataEntrega);
      if (entregaHoje) labelData = 'Hoje  ($labelData)';
      if (entregaAmanha) labelData = 'Amanhã  ($labelData)';

      return Scaffold(
        appBar: AppBar(title: const Text('Novo Pedido')),
        body: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [

                  // ── Cliente ────────────────────────────────────────────────
                  _Secao(
                    titulo: 'Cliente',
                    child: _SeletorCliente(
                      selecionado: _clienteSelecionado,
                      onSelecionado: (c) =>
                          setState(() => _clienteSelecionado = c),
                    ),
                  ),

                  const Gap(16),

                  // ── Data de entrega ────────────────────────────────────────
                  _Secao(
                    titulo: 'Data de entrega',
                    child: GestureDetector(
                      onTap: _selecionarData,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFDDD0C8)),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              color: entregaHoje
                                  ? Colors.green
                                  : entregaAmanha
                                      ? Colors.orange
                                      : AppTheme.corPrincipal,
                              size: 20,
                            ),
                            const Gap(10),
                            Text(
                              labelData,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: entregaHoje
                                    ? Colors.green
                                    : entregaAmanha
                                        ? Colors.orange
                                        : Colors.black87,
                              ),
                            ),
                            const Spacer(),
                            const Icon(Icons.chevron_right,
                                color: Colors.grey),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const Gap(16),

                  // ── Produtos ───────────────────────────────────────────────
                  _Secao(
                    titulo: 'Produtos',
                    child: StreamBuilder<List<Produto>>(
                      stream: _fs.streamProdutos(apenasAtivos: true),
                      builder: (_, snap) {
                        if (!snap.hasData) return const LinearProgressIndicator();
                        final produtos = snap.data!;
                        if (produtos.isEmpty) {
                          return const Text('Nenhum produto cadastrado.',
                              style: TextStyle(color: Colors.grey));
                        }
                        return Column(
                          children: produtos.map((p) {
                            final selecionado = _itens.containsKey(p.id);
                            return _ProdutoItem(
                              produto: p,
                              selecionado: selecionado,
                              item: _itens[p.id],
                              onToggle: () => _toggleItem(p),
                              onQtdChange: (v) => setState(
                                  () => _itens[p.id]?.quantidade = v),
                              onPrecoChange: (v) => setState(
                                  () => _itens[p.id]?.precoAplicado = v),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ),

                  const Gap(16),

                  // ── Observação ─────────────────────────────────────────────
                  _Secao(
                    titulo: 'Observação (opcional)',
                    child: TextField(
                      controller: _obsController,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText:
                            'Ex: entregar pela manhã, pagar na semana...',
                      ),
                    ),
                  ),

                  const Gap(80),
                ],
              ),
            ),

            // ── Rodapé ────────────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 8,
                    offset: const Offset(0, -2),
                  )
                ],
              ),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Total',
                          style: TextStyle(color: Colors.grey, fontSize: 12)),
                      Text(
                        _moeda.format(_total),
                        style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.corPrincipal),
                      ),
                    ],
                  ),
                  const Spacer(),
                  _salvando
                      ? const CircularProgressIndicator()
                      : ElevatedButton.icon(
                          onPressed: _salvarEGerar,
                          icon: const Icon(Icons.picture_as_pdf),
                          label: const Text('Salvar e gerar nota'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 14),
                          ),
                        ),
                ],
              ),
            ),
          ],
        ),
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════════
  // SEÇÃO COM TÍTULO
  // ═══════════════════════════════════════════════════════════════════════════════
  class _Secao extends StatelessWidget {
    final String titulo;
    final Widget child;
    const _Secao({required this.titulo, required this.child});

    @override
    Widget build(BuildContext context) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo,
              style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: AppTheme.corPrincipal)),
          const Gap(8),
          child,
        ],
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════════
  // SELETOR DE CLIENTE (com opção de criar novo na hora)
  // ═══════════════════════════════════════════════════════════════════════════════
  class _SeletorCliente extends StatelessWidget {
    final Cliente? selecionado;
    final void Function(Cliente) onSelecionado;

    const _SeletorCliente(
        {required this.selecionado, required this.onSelecionado});

    @override
    Widget build(BuildContext context) {
      return InkWell(
        onTap: () => _abrirSeletor(context),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFDDD0C8)),
          ),
          child: Row(
            children: [
              const Icon(Icons.person_outline, color: AppTheme.corPrincipal),
              const Gap(10),
              Expanded(
                child: Text(
                  selecionado?.nome ?? 'Toque para selecionar cliente',
                  style: TextStyle(
                    color: selecionado != null ? Colors.black87 : Colors.grey,
                    fontSize: 15,
                  ),
                ),
              ),
              if (selecionado != null)
                Text(selecionado!.tipo,
                    style: const TextStyle(color: Colors.grey, fontSize: 12)),
              const Gap(4),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      );
    }

    void _abrirSeletor(BuildContext ctx) {
      showModalBottomSheet(
        context: ctx,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
        builder: (_) => _ModalClientes(onSelecionado: (c) {
          onSelecionado(c);
          Navigator.pop(_);
        }),
      );
    }
  }

  class _ModalClientes extends StatelessWidget {
    final void Function(Cliente) onSelecionado;
    final _fs = FirestoreService();

    _ModalClientes({required this.onSelecionado});

    @override
    Widget build(BuildContext context) {
      return DraggableScrollableSheet(
        initialChildSize: 0.65,
        expand: false,
        builder: (_, ctrl) => Column(
          children: [
            const Gap(8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2)),
            ),
            const Gap(12),

            // Título + botão novo cliente
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Text('Selecionar cliente',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () async {
                      // Fecha este modal
                      Navigator.pop(context);
                      // Abre form de novo cliente e aguarda resultado
                      final novo = await ClientesScreen.abrirFormGlobal(context);
                        if (novo != null) onSelecionado(novo);
                    },
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Novo'),
                    style: TextButton.styleFrom(
                        foregroundColor: AppTheme.corPrincipal),
                  ),
                ],
              ),
            ),

            const Gap(4),
            Expanded(
              child: StreamBuilder<List<Cliente>>(
                stream: _fs.streamClientes(),
                builder: (_, snap) {
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.data!.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('Nenhum cliente ainda.',
                              style: TextStyle(color: Colors.grey)),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: () async {
                              Navigator.pop(context);

                              final novo = await ClientesScreen.abrirFormGlobal(context);

                              if (novo != null) {
                                onSelecionado(novo);
                              }
                            },
                            icon: const Icon(Icons.person_add),
                            label: const Text('Criar cliente agora'),
                          ),
                        ],
                      ),
                    );
                  }
                  return ListView(
                    controller: ctrl,
                    children: snap.data!
                        .map((c) => ListTile(
                              leading: CircleAvatar(
                                backgroundColor: AppTheme.corFundo,
                                child: Text(
                                  c.nome.substring(0, 1).toUpperCase(),
                                  style: const TextStyle(
                                      color: AppTheme.corPrincipal,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              title: Text(c.nome),
                              subtitle: Text(c.tipo),
                              onTap: () => onSelecionado(c),
                            ))
                        .toList(),
                  );
                },
              ),
            ),
          ],
        ),
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════════
  // ITEM DE PRODUTO COM QUANTIDADE INTELIGENTE
  // ═══════════════════════════════════════════════════════════════════════════════

  // Unidades que permitem decimal
  const _unidadesDecimais = {'kg', '100g'};

  class _ItemTemp {
    final Produto produto;
    double quantidade;
    double precoAplicado;

    _ItemTemp({required this.produto})
        : quantidade = 1,
          precoAplicado = produto.precoUnitario;

    double get subtotal => quantidade * precoAplicado;

    bool get permiteDecimal => _unidadesDecimais.contains(produto.unidade);
  }

  class _ProdutoItem extends StatelessWidget {
    final Produto produto;
    final bool selecionado;
    final _ItemTemp? item;
    final VoidCallback onToggle;
    final void Function(double) onQtdChange;
    final void Function(double) onPrecoChange;

    const _ProdutoItem({
      required this.produto,
      required this.selecionado,
      required this.item,
      required this.onToggle,
      required this.onQtdChange,
      required this.onPrecoChange,
    });

    @override
    Widget build(BuildContext context) {
      final moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

      return Card(
        margin: const EdgeInsets.only(bottom: 8),
        color: selecionado
            ? AppTheme.corPrincipal.withOpacity(0.05)
            : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: selecionado ? AppTheme.corPrincipal : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              // Linha principal: checkbox + nome + subtotal
              Row(
                children: [
                  Checkbox(
                    value: selecionado,
                    onChanged: (_) => onToggle(),
                    activeColor: AppTheme.corPrincipal,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4)),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(produto.nome,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600)),
                        Text(
                          '${moeda.format(produto.precoUnitario)} / ${produto.unidade}',
                          style: const TextStyle(
                              color: Colors.grey, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  if (selecionado && item != null)
                    Text(
                      moeda.format(item!.subtotal),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.corPrincipal),
                    ),
                ],
              ),

              // Campos de qtd e preço — só aparece quando selecionado
              if (selecionado && item != null) ...[
                const Divider(height: 12),
                Row(
                  children: [
                    // Campo quantidade — inteiro ou decimal conforme unidade
                    Expanded(
                      child: item!.permiteDecimal
                          ? _CampoDecimal(
                              label: 'Qtd (${produto.unidade})',
                              valor: item!.quantidade,
                              onChange: onQtdChange,
                            )
                          : _CampoInteiro(
                              label: 'Quantidade',
                              valor: item!.quantidade.toInt(),
                              onChange: (v) => onQtdChange(v.toDouble()),
                            ),
                    ),
                    const Gap(12),
                    // Campo preço — sempre decimal
                    Expanded(
                      child: _CampoDecimal(
                        label: 'Preço (R\$)',
                        valor: item!.precoAplicado,
                        onChange: onPrecoChange,
                        prefixo: 'R\$ ',
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      );
    }
  }

  // ── Campo inteiro com +/- ────────────────────────────────────────────────────
  class _CampoInteiro extends StatefulWidget {
    final String label;
    final int valor;
    final void Function(int) onChange;

    const _CampoInteiro({
      required this.label,
      required this.valor,
      required this.onChange,
    });

    @override
    State<_CampoInteiro> createState() => _CampoInteiroState();
  }

  class _CampoInteiroState extends State<_CampoInteiro> {
    late final TextEditingController _ctrl;

    @override
    void initState() {
      super.initState();
      _ctrl = TextEditingController(text: widget.valor.toString());
    }

    @override
    void dispose() {
      _ctrl.dispose();
      super.dispose();
    }

    void _set(int v) {
      if (v < 1) return;
      _ctrl.text = v.toString();
      widget.onChange(v);
    }

    @override
    Widget build(BuildContext context) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.label,
              style: const TextStyle(fontSize: 11, color: Colors.grey)),
          const SizedBox(height: 4),
          Row(
            children: [
              // Botão −
              _BtnQtd(
                icon: Icons.remove,
                onTap: () => _set((int.tryParse(_ctrl.text) ?? 1) - 1),
              ),
              // Campo
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                  ),
                  onChanged: (v) {
                    final parsed = int.tryParse(v);
                    if (parsed != null && parsed > 0) {
                      widget.onChange(parsed);
                    }
                  },
                ),
              ),
              // Botão +
              _BtnQtd(
                icon: Icons.add,
                onTap: () => _set((int.tryParse(_ctrl.text) ?? 0) + 1),
              ),
            ],
          ),
        ],
      );
    }
  }

  class _BtnQtd extends StatelessWidget {
    final IconData icon;
    final VoidCallback onTap;

    const _BtnQtd({required this.icon, required this.onTap});

    @override
    Widget build(BuildContext context) {
      return GestureDetector(
        onTap: onTap,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppTheme.corPrincipal.withOpacity(0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: AppTheme.corPrincipal),
        ),
      );
    }
  }

  // ── Campo decimal ─────────────────────────────────────────────────────────────
  class _CampoDecimal extends StatefulWidget {
    final String label;
    final double valor;
    final void Function(double) onChange;
    final String prefixo;

    const _CampoDecimal({
      required this.label,
      required this.valor,
      required this.onChange,
      this.prefixo = '',
    });

    @override
    State<_CampoDecimal> createState() => _CampoDecimalState();
  }

  class _CampoDecimalState extends State<_CampoDecimal> {
    late final TextEditingController _ctrl;

    @override
    void initState() {
      super.initState();
      _ctrl = TextEditingController(text: widget.valor.toStringAsFixed(2));
    }

    @override
    void dispose() {
      _ctrl.dispose();
      super.dispose();
    }

    @override
    Widget build(BuildContext context) {
      return TextField(
        controller: _ctrl,
        keyboardType:
            const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: widget.label,
          prefixText: widget.prefixo,
          isDense: true,
        ),
        onChanged: (v) {
          final parsed = double.tryParse(v.replaceAll(',', '.'));
          if (parsed != null) widget.onChange(parsed);
        },
      );
    }
  }

  // ── helper ────────────────────────────────────────────────────────────────────
  DateTime _soData(DateTime d) => DateTime(d.year, d.month, d.day);
