import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Estratégia simples: Firebase Anonymous Auth para ter sessão,
/// e um PIN salvo localmente (pode migrar para Firestore depois).
/// PIN padrão inicial: 1234  (ela troca nas configurações)
class AuthService {
  static const _pinKey = 'padaria_pin';
  static const _pinPadrao = '1234';

  final _auth = FirebaseAuth.instance;

  User? get usuario => _auth.currentUser;
  bool get logado => usuario != null;

  Stream<User?> get authStream => _auth.authStateChanges();

  Future<bool> entrarComPin(String pin) async {
    final pinSalvo = await _getPinSalvo();
    if (pin != pinSalvo) return false;

    if (!logado) {
      await _auth.signInAnonymously();
    }
    return true;
  }

  Future<void> sair() => _auth.signOut();

  Future<String> _getPinSalvo() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_pinKey) ?? _pinPadrao;
  }

  Future<void> alterarPin(String pinAtual, String pinNovo) async {
    final pinSalvo = await _getPinSalvo();
    if (pinAtual != pinSalvo) throw Exception('PIN atual incorreto');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pinKey, pinNovo);
  }
}
