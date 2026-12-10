import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api.dart';

class SessionState {
  const SessionState({required this.ready, this.token, this.nama, this.email, this.baseUrl = ''});
  final bool ready;
  final String? token;
  final String? nama;
  final String? email;
  final String baseUrl;

  bool get loggedIn => token != null;

  // Emulator Android memakai 10.0.2.2 untuk localhost Mac; simulator iOS memakai localhost.
  static String get defaultBaseUrl =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android ? 'http://10.0.2.2:8000' : 'http://localhost:8000';
}

class Session extends Notifier<SessionState> {
  @override
  SessionState build() {
    ref.read(apiProvider).onUnauthorized = () {
      if (state.loggedIn) _clear();
    };
    _load();
    return const SessionState(ready: false);
  }

  Api get _api => ref.read(apiProvider);

  Future<void> _load() async {
    final token = await Storage.token();
    final base = await Storage.baseUrl() ?? SessionState.defaultBaseUrl;
    _api.configure(baseUrl: base, token: token);
    state = SessionState(ready: true, token: token, baseUrl: base);
    if (token != null) {
      try {
        final me = await _api.get('/auth/me');
        final u = me['user'] as Map;
        state = SessionState(ready: true, token: token, baseUrl: base, nama: u['nama'] as String?, email: u['email'] as String?);
      } catch (_) {/* 401 ditangani interceptor; offline: tetap masuk */}
    }
  }

  Future<void> login(String baseUrl, String email, String password) async {
    _api.configure(baseUrl: baseUrl);
    final res = await _api.post('/auth/login', {'email': email, 'password': password, 'device_name': 'jaskita-mobile'});
    final token = res['token'] as String;
    final u = res['user'] as Map;
    await Storage.setBaseUrl(baseUrl);
    await Storage.setToken(token);
    _api.configure(baseUrl: baseUrl, token: token);
    state = SessionState(ready: true, token: token, baseUrl: baseUrl, nama: u['nama'] as String?, email: u['email'] as String?);
  }

  Future<void> logout() async {
    try {
      await _api.post('/auth/logout');
    } catch (_) {}
    await _clear();
  }

  Future<void> _clear() async {
    await Storage.setToken(null);
    _api.configure(baseUrl: state.baseUrl);
    state = SessionState(ready: true, baseUrl: state.baseUrl);
  }
}

final sessionProvider = NotifierProvider<Session, SessionState>(Session.new);
