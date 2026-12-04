import 'api.dart';

class AutenticacaoServico {

  // Cadastro de usuário
  static Future<Map<String, dynamic>> cadastrar({
    required String nome,
    required String email,
    required String senha,
  }) async {
    final resposta = await Api.post(
      '/auth/cadastro',
      {
        'nome': nome,
        'email': email,
        'senha': senha,
      },
    );

    return Map<String, dynamic>.from(resposta);
  }

  // Login de usuário
  static Future<Map<String, dynamic>> login({
    required String email,
    required String senha,
  }) async {
    final resposta = await Api.post(
      '/auth/login',
      {
        'email': email,
        'senha': senha,
      },
    );

    return Map<String, dynamic>.from(resposta);
  }

  // Consultar usuário autenticado
  static Future<Map<String, dynamic>> obterUsuario(
    String token,
  ) async {
    final resposta = await Api.get(
      '/auth/usuario',
      token: token,
    );

    return Map<String, dynamic>.from(resposta);
  }
}
