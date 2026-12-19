import 'api.dart';

// Autenticação pelo serviço de usuários.
class AutenticacaoServico {
  // Contas que aparecem no diálogo "Escolha uma conta"
  static Future<List<Map<String, dynamic>>> listarContas() async {
    final resposta = await Api.get('/auth/contas');

    return List<Map<String, dynamic>>.from(
      (resposta as List).map((conta) => Map<String, dynamic>.from(conta)),
    );
  }

  // Login pela conta escolhida: devolve o usuário e o token
  static Future<Map<String, dynamic>> login({required String email}) async {
    final resposta = await Api.post('/auth/login', {'email': email});

    return Map<String, dynamic>.from(resposta);
  }

  // Consultar usuário autenticado
  static Future<Map<String, dynamic>> obterUsuario(String token) async {
    final resposta = await Api.get('/auth/usuario', token: token);

    return Map<String, dynamic>.from(resposta);
  }
}
