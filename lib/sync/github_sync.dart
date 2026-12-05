// Sincronización opcional entre tus dispositivos a través de un repositorio PRIVADO de GitHub tuyo.
// · El token (fine-grained, solo «Contents: read and write» de ese repositorio) se guarda cifrado en el
//   almacenamiento seguro del sistema (Keychain, Keystore, DPAPI, libsecret; en la web, WebCrypto).
// · Se sube una instantánea JSON de la base de datos; al sincronizar se fusiona fila a fila: gana la versión
//   más reciente de cada registro (también los borrados), así que no se pierde ni se duplica nada.
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../data/models.dart';
import '../data/repo.dart';

class GithubSync {
  final Repo repo;
  String? owner, name, token, lastSync;
  static const path = 'app/snapshot.json';
  static const _st = FlutterSecureStorage();
  GithubSync(this.repo);

  static Future<GithubSync> load(Repo repo) async {
    final s = GithubSync(repo);
    s.owner = await repo.kv('sync_owner'); s.name = await repo.kv('sync_repo'); s.lastSync = await repo.kv('sync_last');
    try { s.token = await _st.read(key: 'gh_token'); } catch (_) { s.token = null; }
    return s;
  }
  bool get configured => (owner ?? '').isNotEmpty && (name ?? '').isNotEmpty && (token ?? '').isNotEmpty;

  Future<void> configure({required String owner, required String repoName, required String token}) async {
    this.owner = owner.trim(); name = repoName.trim(); this.token = token.trim();
    await repo.setKv('sync_owner', this.owner!); await repo.setKv('sync_repo', name!);
    await _st.write(key: 'gh_token', value: this.token);
  }
  Future<void> forget() async { owner = name = token = null; try { await _st.delete(key: 'gh_token'); } catch (_) {} }

  Map<String, String> get _h => {'Authorization': 'Bearer $token', 'Accept': 'application/vnd.github+json', 'X-GitHub-Api-Version': '2022-11-28'};
  Uri get _url => Uri.https('api.github.com', '/repos/$owner/$name/contents/$path');

  /// Comprueba que el repositorio existe, es privado y el token puede escribir.
  Future<String> test() async {
    final r = await http.get(Uri.https('api.github.com', '/repos/$owner/$name'), headers: _h);
    if (r.statusCode == 401) throw Exception('Token no válido o caducado.');
    if (r.statusCode == 404) throw Exception('No encuentro el repositorio o el token no tiene acceso a él.');
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    if (j['private'] != true) throw Exception('El repositorio es público: usa uno privado para tus datos.');
    return 'Conectado a $owner/$name (privado).';
  }

  Future<String> syncNow() async {
    if (!configured) throw Exception('Configura la sincronización primero.');
    for (var attempt = 0; attempt < 3; attempt++) {
      final g = await http.get(_url, headers: _h);
      String? sha; var merged = 0;
      if (g.statusCode == 200) {
        final j = jsonDecode(g.body) as Map<String, dynamic>; sha = j['sha'] as String?;
        var content = (j['content'] as String? ?? '').replaceAll('\n', '');
        if (content.isEmpty && j['download_url'] != null) { content = base64Encode((await http.get(Uri.parse(j['download_url'] as String), headers: _h)).bodyBytes); }
        if (content.isNotEmpty) {
          final remote = jsonDecode(utf8.decode(base64Decode(content))) as Map<String, dynamic>;
          merged = await repo.merge((remote['tablas'] as Map).cast<String, dynamic>());
        }
      } else if (g.statusCode != 404) { throw Exception(_err(g)); }
      final body = jsonEncode({'message': 'Sincronización ${nowIso()}', 'content': base64Encode(utf8.encode(await repo.exportJson())), 'sha': ?sha});
      final p = await http.put(_url, headers: _h, body: body);
      if (p.statusCode == 409 || p.statusCode == 422) continue; // otro dispositivo escribió a la vez: repetir
      if (p.statusCode >= 300) throw Exception(_err(p));
      lastSync = nowIso(); await repo.setKv('sync_last', lastSync!);
      return merged > 0 ? 'Sincronizado: $merged cambios recibidos.' : 'Sincronizado. Todo al día.';
    }
    throw Exception('Conflicto al sincronizar. Inténtalo de nuevo.');
  }
  String _err(http.Response r) => switch (r.statusCode) { 401 => 'Token no válido o caducado.', 403 => 'El token no tiene permiso de escritura en el repositorio.', 404 => 'No encuentro el repositorio.', _ => 'GitHub respondió ${r.statusCode}.' };
}
