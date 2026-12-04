import 'dart:convert';
import 'package:http/http.dart' as http;

class Api {
  static const String baseUrl = 'http://127.0.0.1:8000';

  static Future<dynamic> get(
    String rota, {
    String? token,
  }) async {
    final resposta = await http.get(
      Uri.parse('$baseUrl$rota'),
      headers: {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );

    return _tratarResposta(resposta);
  }

  static Future<dynamic> post(
    String rota,
    Map<String, dynamic> dados, {
    String? token,
  }) async {
    final resposta = await http.post(
      Uri.parse('$baseUrl$rota'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(dados),
    );

    return _tratarResposta(resposta);
  }

  static Future<dynamic> delete(
    String rota, {
    String? token,
  }) async {
    final resposta = await http.delete(
      Uri.parse('$baseUrl$rota'),
      headers: {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );

    return _tratarResposta(resposta);
  }

  static dynamic _tratarResposta(http.Response resposta) {
    final corpo = resposta.body.isNotEmpty
        ? jsonDecode(resposta.body)
        : null;

    if (resposta.statusCode >= 200 &&
        resposta.statusCode < 300) {
      return corpo;
    }

    final mensagem = corpo is Map
        ? corpo['detail']?.toString() ?? 'Erro na API.'
        : 'Erro na API.';

    throw Exception(mensagem);
  }
}
