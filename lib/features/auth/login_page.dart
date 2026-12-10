import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api.dart';
import '../../core/inputs.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  late final _server = TextEditingController(text: ref.read(sessionProvider).baseUrl);
  bool _server2 = false, _loading = false, _lihat = false;
  Map<String, String> _err = {};
  String? _pesan;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _server.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    final err = {
      if (_email.text.trim().isEmpty) 'email': 'Email belum diisi.',
      if (_password.text.isEmpty) 'password': 'Password belum diisi.',
      if (_server.text.trim().isEmpty) 'server': 'Alamat server belum diisi.',
    };
    setState(() {
      _err = err;
      _pesan = null;
    });
    if (err.isNotEmpty) return;
    setState(() => _loading = true);
    try {
      await ref.read(sessionProvider.notifier).login(_server.text.trim(), _email.text.trim(), _password.text);
    } catch (e) {
      final ex = ApiException.from(e);
      if (mounted) {
        setState(() {
          _err = ex.fields;
          _pesan = ex.fields.isEmpty ? ex.message : null;
          if (ex.status == null) _server2 = true;
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: JkCard(
                  padding: const EdgeInsets.all(28),
                  child: AutofillGroup(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Row(children: [
                        Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: JK.blue, borderRadius: BorderRadius.circular(12)),
                          child: const Text('JK', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                        ),
                        const SizedBox(width: 12),
                        const Text('JasKita', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                      ]),
                      const SizedBox(height: 24),
                      const Text('Masuk ke kasir', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      const Muted('Pakai email dan password yang sama dengan web JasKita.', size: 14),
                      const SizedBox(height: 24),
                      if (_pesan != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: JK.redSoft, borderRadius: BorderRadius.circular(JK.radiusControl)),
                          child: Text(_pesan!, style: const TextStyle(color: JK.red, fontWeight: FontWeight.w600, height: 1.4)),
                        ),
                        const SizedBox(height: 16),
                      ],
                      const FieldLabel('Email', wajib: true),
                      TextField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(hintText: 'nama@jaskita.id', errorText: _err['email']),
                      ),
                      const SizedBox(height: 14),
                      const FieldLabel('Password', wajib: true),
                      TextField(
                        controller: _password,
                        obscureText: !_lihat,
                        autofillHints: const [AutofillHints.password],
                        onSubmitted: (_) => _masuk(),
                        decoration: InputDecoration(
                          errorText: _err['password'],
                          suffixIcon: IconButton(
                            tooltip: _lihat ? 'Sembunyikan password' : 'Lihat password',
                            onPressed: () => setState(() => _lihat = !_lihat),
                            icon: Icon(_lihat ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 20),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: () => setState(() => _server2 = !_server2),
                          child: Text(_server2 ? 'Sembunyikan alamat server' : 'Atur alamat server'),
                        ),
                      ),
                      if (_server2) ...[
                        JkField(
                          label: 'Alamat server',
                          controller: _server,
                          hint: 'https://jaskita.id',
                          keyboard: TextInputType.url,
                          error: _err['server'],
                        ),
                        const SizedBox(height: 6),
                        const Muted('Emulator Android: http://10.0.2.2:8000. Simulator iPad: http://localhost:8000.', size: 12),
                      ],
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _loading ? null : _masuk,
                        child: _loading
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                            : const Text('Masuk'),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
