import 'api.dart';

class CarrosServico {
static Future<Map<String, dynamic>> listar({
  int ultimoId = 0,
  int limite = 3,
  String busca = '',
  String? token,
}) async {
  final parametros = {
    'ultimo_id': ultimoId.toString(),
    'limite': limite.toString(),
    'busca': busca,
  };

  final query = parametros.entries
      .map(
        (entrada) =>
            '${Uri.encodeQueryComponent(entrada.key)}='
            '${Uri.encodeQueryComponent(entrada.value)}',
      )
      .join('&');

  final resposta = await Api.get(
    '/carros?$query',
    token: token,
  );

  return Map<String, dynamic>.from(resposta);
}

  static Future<Map<String, dynamic>> obter(int id) async {
    final resposta = await Api.get('/carros/$id');

    return Map<String, dynamic>.from(resposta);
  }

  static Future<Map<String, dynamic>> obterDetalhesTecnicos(
    int id,
    String token,
  ) async {
    final resposta = await Api.get(
      '/carros/$id/detalhes-tecnicos',
      token: token,
    );

    return Map<String, dynamic>.from(resposta);
  }

  static Future<Map<String, dynamic>> cadastrar(
    Map<String, dynamic> dados,
    String token,
  ) async {
    final resposta = await Api.post(
      '/carros',
      dados,
      token: token,
    );

    return Map<String, dynamic>.from(resposta);
  }
}