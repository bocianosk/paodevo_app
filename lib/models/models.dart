import 'package:cloud_firestore/cloud_firestore.dart';

// ─────────────────────────────────────────
// CLIENTE
// ─────────────────────────────────────────
class Cliente {
  final String id;
  final String nome;
  final String telefone;
  final String endereco;
  final String tipo; // 'mercado' | 'loja' | 'particular'

  Cliente({
    required this.id,
    required this.nome,
    this.telefone = '',
    this.endereco = '',
    this.tipo = 'particular',
  });

  factory Cliente.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return Cliente(
      id: doc.id,
      nome: d['nome'] ?? '',
      telefone: d['telefone'] ?? '',
      endereco: d['endereco'] ?? '',
      tipo: d['tipo'] ?? 'particular',
    );
  }

  Map<String, dynamic> toMap() => {
        'nome': nome,
        'telefone': telefone,
        'endereco': endereco,
        'tipo': tipo,
      };
}

// ─────────────────────────────────────────
// PRODUTO
// ─────────────────────────────────────────
class Produto {
  final String id;
  final String nome;
  final double precoUnitario;
  final String unidade; // 'unidade' | 'dúzia' | 'kg'
  final bool ativo;

  Produto({
    required this.id,
    required this.nome,
    required this.precoUnitario,
    this.unidade = 'unidade',
    this.ativo = true,
  });

  factory Produto.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return Produto(
      id: doc.id,
      nome: d['nome'] ?? '',
      precoUnitario: (d['precoUnitario'] ?? 0).toDouble(),
      unidade: d['unidade'] ?? 'unidade',
      ativo: d['ativo'] ?? true,
    );
  }

  Map<String, dynamic> toMap() => {
        'nome': nome,
        'precoUnitario': precoUnitario,
        'unidade': unidade,
        'ativo': ativo,
      };
}

// ─────────────────────────────────────────
// ITEM DO PEDIDO
// ─────────────────────────────────────────
class ItemPedido {
  final String produtoId;
  final String nomeProduto;
  final double quantidade;
  final double precoAplicado;
  final String unidade;

  ItemPedido({
    required this.produtoId,
    required this.nomeProduto,
    required this.quantidade,
    required this.precoAplicado,
    required this.unidade,
  });

  double get subtotal => quantidade * precoAplicado;

  Map<String, dynamic> toMap() => {
        'produtoId': produtoId,
        'nomeProduto': nomeProduto,
        'quantidade': quantidade,
        'precoAplicado': precoAplicado,
        'unidade': unidade,
      };

  factory ItemPedido.fromMap(Map<String, dynamic> d) => ItemPedido(
        produtoId: d['produtoId'] ?? '',
        nomeProduto: d['nomeProduto'] ?? '',
        quantidade: (d['quantidade'] ?? 0).toDouble(),
        precoAplicado: (d['precoAplicado'] ?? 0).toDouble(),
        unidade: d['unidade'] ?? 'unidade',
      );
}

// ─────────────────────────────────────────
// PEDIDO
// ─────────────────────────────────────────
class Pedido {
  final String id;
  final String clienteId;
  final String nomeCliente;
  final String enderecoCliente;
  final DateTime data;           // data de criação
  final DateTime dataEntrega;    // data de entrega (agenda)
  final String status;           // 'aberto' | 'entregue'
  final bool pago;
  final double total;
  final String observacao;
  final List<ItemPedido> itens;
  final int numeroPedido;

  Pedido({
    required this.id,
    required this.clienteId,
    required this.nomeCliente,
    this.enderecoCliente = '',
    required this.data,
    DateTime? dataEntrega,
    this.status = 'aberto',
    this.pago = false,
    required this.total,
    this.observacao = '',
    required this.itens,
    required this.numeroPedido,
  }) : dataEntrega = dataEntrega ?? data;

  // Helpers de comparação de dia (ignora horário)
  bool get entregueHoje => _mesmoDia(dataEntrega, DateTime.now());
  bool get atrasado =>
      !entregue && dataEntrega.isBefore(_inicioHoje());

  bool get entregue => status == 'entregue';

  static DateTime _inicioHoje() {
    final h = DateTime.now();
    return DateTime(h.year, h.month, h.day);
  }

  static bool _mesmoDia(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  factory Pedido.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    final itensRaw = (d['itens'] as List<dynamic>? ?? []);
    final dataCriacao = (d['data'] as Timestamp).toDate();
    // retrocompatível: se não tiver dataEntrega, usa data de criação
    final dataEnt = d['dataEntrega'] != null
        ? (d['dataEntrega'] as Timestamp).toDate()
        : dataCriacao;
    return Pedido(
      id: doc.id,
      clienteId: d['clienteId'] ?? '',
      nomeCliente: d['nomeCliente'] ?? '',
      enderecoCliente: d['enderecoCliente'] ?? '',
      data: dataCriacao,
      dataEntrega: dataEnt,
      status: d['status'] ?? 'aberto',
      pago: d['pago'] ?? false,
      total: (d['total'] ?? 0).toDouble(),
      observacao: d['observacao'] ?? '',
      itens: itensRaw
          .map((i) => ItemPedido.fromMap(i as Map<String, dynamic>))
          .toList(),
      numeroPedido: d['numeroPedido'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'clienteId': clienteId,
        'nomeCliente': nomeCliente,
        'enderecoCliente': enderecoCliente,
        'data': Timestamp.fromDate(data),
        'dataEntrega': Timestamp.fromDate(dataEntrega),
        'status': status,
        'pago': pago,
        'total': total,
        'observacao': observacao,
        'itens': itens.map((i) => i.toMap()).toList(),
        'numeroPedido': numeroPedido,
      };
  
  Pedido copyWith({
    String? id,
    String? clienteId,
    String? nomeCliente,
    String? enderecoCliente,
    DateTime? data,
    DateTime? dataEntrega,
    String? status,
    bool? pago,
    double? total,
    String? observacao,
    List<ItemPedido>? itens,
    int? numeroPedido,
  }) {
    return Pedido(
      id: id ?? this.id,
      clienteId: clienteId ?? this.clienteId,
      nomeCliente: nomeCliente ?? this.nomeCliente,
      enderecoCliente: enderecoCliente ?? this.enderecoCliente,
      data: data ?? this.data,
      dataEntrega: dataEntrega ?? this.dataEntrega,
      status: status ?? this.status,
      pago: pago ?? this.pago,
      total: total ?? this.total,
      observacao: observacao ?? this.observacao,
      itens: itens ?? this.itens,
      numeroPedido: numeroPedido ?? this.numeroPedido,
    );
  }
}
