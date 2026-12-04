import 'api.dart';

class ComentariosServico {
  static Future<List<dynamic>> listar(int carroId) async {
    final resposta = await Api.get('/carros/$carroId/comentarios');
    return List<dynamic>.from(resposta);
  }

  static Future<Map<String, dynamic>> adicionar(
    int carroId,
    String conteudo, {
    required String token,
  }) async {
    final resposta = await Api.post(
      '/carros/$carroId/comentarios',
      {'conteudo': conteudo},
      token: token,
    );
    return Map<String, dynamic>.from(resposta);
  }

  static Future<void> excluir(
    int comentarioId, {
    required String token,
  }) async {
    await Api.delete('/comentarios/$comentarioId', token: token);
  }
}
