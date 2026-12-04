import 'api.dart';

class TesteApi {
  static Future<void> verificarConexao() async {
    try {
      final resposta = await Api.get('/');

      print('CONEXÃO COM A API ESTABELECIDA!');
      print(resposta);
    } catch (erro) {
      print('ERRO AO CONECTAR COM A API: $erro');
    }
  }
}
