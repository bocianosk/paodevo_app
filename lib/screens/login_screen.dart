import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _auth = AuthService();
  String _pin = '';
  bool _erro = false;
  bool _carregando = false;

  void _digitou(String d) {
    if (_pin.length >= 4) return;
    setState(() {
      _pin += d;
      _erro = false;
    });
    if (_pin.length == 4) _tentarEntrar();
  }

  void _apagar() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Future<void> _tentarEntrar() async {
    setState(() => _carregando = true);
    final ok = await _auth.entrarComPin(_pin);
    if (!ok) {
      setState(() {
        _erro = true;
        _pin = '';
        _carregando = false;
      });
    }
    // Se ok, o StreamBuilder no main.dart redireciona automaticamente
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.corFundo,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo / ícone
                Image.asset(
                  'assets/logo.png',
                  width: 180,
                ),
                const SizedBox(height: 20),
                Text(
                  'Pão de Vó',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.corPrincipal,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Digite seu PIN para entrar',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: Colors.grey),
                ),

                const SizedBox(height: 32),

                // Indicadores de PIN
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (i) {
                    final preenchido = i < _pin.length;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _erro
                            ? Colors.red
                            : preenchido
                                ? AppTheme.corPrincipal
                                : Colors.grey.shade300,
                        border: Border.all(
                          color: _erro
                              ? Colors.red
                              : preenchido
                                  ? AppTheme.corPrincipal
                                  : Colors.grey.shade400,
                        ),
                      ),
                    );
                  }),
                ),

                if (_erro) ...[
                  const SizedBox(height: 12),
                  Text(
                    'PIN incorreto. Tente novamente.',
                    style: TextStyle(color: Colors.red.shade700, fontSize: 13),
                  ),
                ],

                const SizedBox(height: 32),

                // Teclado numérico
                if (_carregando)
                  const CircularProgressIndicator()
                else
                  _Teclado(onDigit: _digitou, onApagar: _apagar),

                const SizedBox(height: 16),
                Text(
                  'PIN padrão: 1234',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Teclado extends StatelessWidget {
  final void Function(String) onDigit;
  final VoidCallback onApagar;

  const _Teclado({required this.onDigit, required this.onApagar});

  @override
  Widget build(BuildContext context) {
    final digits = ['1','2','3','4','5','6','7','8','9','','0','⌫'];
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.6,
      children: digits.map((d) {
        if (d.isEmpty) return const SizedBox.shrink();
        return InkWell(
          onTap: () => d == '⌫' ? onApagar() : onDigit(d),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Center(
              child: Text(
                d,
                style: TextStyle(
                  fontSize: d == '⌫' ? 20 : 22,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.corPrincipal,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
