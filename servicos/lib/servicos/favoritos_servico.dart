import 'api.dart';

class FavoritosServico {
  static Future<Map<String, dynamic>> consultar(
    int carroId, {
    required String token,
  }) async {
    final resposta = await Api.get(
      '/carros/$carroId/favorito',
      token: token,
    );
    return Map<String, dynamic>.from(resposta);
  }

  static Future<Map<String, dynamic>> alternar(
    int carroId, {
    required String token,
  }) async {
    final resposta = await Api.post(
      '/carros/$carroId/favorito',
      {},
      token: token,
    );
    return Map<String, dynamic>.from(resposta);
  }
}
