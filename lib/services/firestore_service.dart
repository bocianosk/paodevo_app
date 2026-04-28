import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';

class FirestoreService {
  final _db = FirebaseFirestore.instance;

  // ── Clientes ──────────────────────────────────────
  Stream<List<Cliente>> streamClientes() {
    return _db
        .collection('clientes')
        .orderBy('nome')
        .snapshots()
        .map((s) => s.docs.map(Cliente.fromDoc).toList());
  }

  Future<void> salvarCliente(Cliente c) async {
    if (c.id.isEmpty) {
      await _db.collection('clientes').add(c.toMap());
    } else {
      await _db.collection('clientes').doc(c.id).update(c.toMap());
    }
  }

  Future<void> deletarCliente(String id) =>
      _db.collection('clientes').doc(id).delete();

  // ── Produtos ──────────────────────────────────────
  Stream<List<Produto>> streamProdutos({bool apenasAtivos = false}) {
    Query q = _db.collection('produtos').orderBy('nome');
    if (apenasAtivos) q = q.where('ativo', isEqualTo: true);
    return q.snapshots().map((s) => s.docs.map(Produto.fromDoc).toList());
  }

  Future<void> salvarProduto(Produto p) async {
    if (p.id.isEmpty) {
      await _db.collection('produtos').add(p.toMap());
    } else {
      await _db.collection('produtos').doc(p.id).update(p.toMap());
    }
  }

  Future<void> deletarProduto(String id) =>
      _db.collection('produtos').doc(id).delete();

  // ── Pedidos ───────────────────────────────────────
  Stream<List<Pedido>> streamPedidos() {
    return _db
        .collection('pedidos')
        .orderBy('data', descending: true)
        .snapshots()
        .map((s) => s.docs.map(Pedido.fromDoc).toList());
  }

  Stream<List<Pedido>> streamPedidosPorCliente(String clienteId) {
    return _db
        .collection('pedidos')
        .where('clienteId', isEqualTo: clienteId)
        .orderBy('data', descending: true)
        .snapshots()
        .map((s) => s.docs.map(Pedido.fromDoc).toList());
  }

  Future<int> _proximoNumeroPedido() async {
    final snap = await _db
        .collection('pedidos')
        .orderBy('numeroPedido', descending: true)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return 1;
    final ultimo = snap.docs.first.data()['numeroPedido'] as int? ?? 0;
    return ultimo + 1;
  }

  Future<String> salvarPedido(Pedido p) async {
    if (p.id.isEmpty) {
      final numero = await _proximoNumeroPedido();
      final map = p.toMap()..['numeroPedido'] = numero;
      final ref = await _db.collection('pedidos').add(map);
      return ref.id;
    } else {
      await _db.collection('pedidos').doc(p.id).update(p.toMap());
      return p.id;
    }
  }

  Future<void> atualizarStatusPedido(String id, String status) =>
      _db.collection('pedidos').doc(id).update({'status': status});

  /// Atualiza se o pedido foi pago ou não
  Future<void> atualizarPago(String id, bool pago) =>
      _db.collection('pedidos').doc(id).update({'pago': pago});

  Future<void> deletarPedido(String id) =>
      _db.collection('pedidos').doc(id).delete();
}
