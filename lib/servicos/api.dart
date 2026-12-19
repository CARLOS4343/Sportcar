import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class Api {
  // Computador onde os serviços rodam. Pode ser trocado com
  // --dart-define=API_HOST=http://192.168.0.10
  static const String _hostDefinido = String.fromEnvironment('API_HOST');

  static String get _host {
    if (_hostDefinido.isNotEmpty) return _hostDefinido;

    // No emulador Android, o localhost do PC é 10.0.2.2.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2';
    }

    return 'http://127.0.0.1';
  }

  // Cada serviço do back-end roda em uma porta.
  static const int portaCarros = 6001;
  static const int portaComentarios = 6002;
  static const int portaFavoritos = 6003;
  static const int portaArquivos = 6005;
  static const int portaUsuarios = 6006;

  static int _porta(String rota) {
    if (rota.startsWith('/auth')) return portaUsuarios;
    if (rota.contains('/comentarios')) return portaComentarios;
    if (rota.contains('/favorito')) return portaFavoritos;
    return portaCarros;
  }

  static Uri _url(String rota) => Uri.parse('$_host:${_porta(rota)}$rota');

  // As imagens dos carros ficam no serviço de arquivos.
  static String urlArquivo(String arquivo) => '$_host:$portaArquivos/$arquivo';

  // Chamado quando a API recusa o token (sessão expirada).
  static void Function()? aoExpirarSessao;

  static Future<dynamic> get(
    String rota, {
    String? token,
  }) async {
    final resposta = await http.get(
      _url(rota),
      headers: {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );

    return _tratarResposta(resposta, token);
  }

  static Future<dynamic> post(
    String rota,
    Map<String, dynamic> dados, {
    String? token,
  }) async {
    final resposta = await http.post(
      _url(rota),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(dados),
    );

    return _tratarResposta(resposta, token);
  }

  static Future<dynamic> delete(
    String rota, {
    String? token,
  }) async {
    final resposta = await http.delete(
      _url(rota),
      headers: {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );

    return _tratarResposta(resposta, token);
  }

  static dynamic _tratarResposta(http.Response resposta, String? token) {
    final corpo = resposta.body.isNotEmpty
        ? jsonDecode(resposta.body)
        : null;

    if (resposta.statusCode >= 200 &&
        resposta.statusCode < 300) {
      return corpo;
    }

    if (resposta.statusCode == 401 && token != null) {
      aoExpirarSessao?.call();
    }

    String mensagem = 'Erro na API.';

    if (corpo is Map) {
      final detalhe = corpo['detail'];

      // Erros de validação vêm como lista.
      if (detalhe is List && detalhe.isNotEmpty) {
        mensagem = detalhe.first['msg']?.toString() ?? mensagem;
      } else if (detalhe != null) {
        mensagem = detalhe.toString();
      }
    }

    throw Exception(mensagem);
  }
}
