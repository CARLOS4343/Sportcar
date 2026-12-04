import 'api.dart';

class CarrosServico {
  static Future<List<dynamic>> listar() async {
    final resposta = await Api.get('/carros');
    return List<dynamic>.from(resposta);
  }

  static Future<Map<String, dynamic>> obter(int id) async {
    final resposta = await Api.get('/carros/$id');
    return Map<String, dynamic>.from(resposta);
  }

  static Future<Map<String, dynamic>> obterDetalhesTecnicos(
    int id, {
    required String token,
  }) async {
    final resposta = await Api.get(
      '/carros/$id/detalhes-tecnicos',
      token: token,
    );
    return Map<String, dynamic>.from(resposta);
  }

  static Future<Map<String, dynamic>> cadastrar(
    Map<String, dynamic> dados, {
    required String token,
  }) async {
    final resposta = await Api.post('/carros', dados, token: token);
    return Map<String, dynamic>.from(resposta);
  }
}
