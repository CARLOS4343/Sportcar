import 'package:flutter/material.dart';
import 'package:sportcar/usuario.dart';
import 'package:sportcar/servicos/api.dart';
import 'package:sportcar/servicos/autenticacao_servico.dart';

enum EmExibicao { telaProdutos, telaDetalhes }

class GerenciadorEstado extends ChangeNotifier {
  GerenciadorEstado() {
    // Se o token expirar, volta a ser visitante.
    Api.aoExpirarSessao = () {
      if (_token != null) logout();
    };
  }

  // Navegação
  EmExibicao _exibicao = EmExibicao.telaProdutos;
  EmExibicao get exibicao => _exibicao;

  int _idProduto = -1;
  int get idProduto => _idProduto;

  // Usuário
  Usuario? _usuario;
  Usuario? get usuario => _usuario;

  bool get usuarioLogado => _usuario != null;

  // Token JWT
  String? _token;
  String? get token => _token;

  // Navegação para produtos
  void exibirProdutos() {
    _exibicao = EmExibicao.telaProdutos;
    notifyListeners();
  }

  // Navegação para detalhes
  void exibirDetalhes(int idProduto) {
    _exibicao = EmExibicao.telaDetalhes;
    _idProduto = idProduto;
    notifyListeners();
  }

  // Login pela conta escolhida
  Future<void> loginComApi({required String email}) async {
    final resposta = await AutenticacaoServico.login(email: email);

    final dadosUsuario = resposta['usuario'];

    _token = resposta['access_token'];

    _usuario = Usuario(
      dadosUsuario['nome'],
      dadosUsuario['email'],
    );

    notifyListeners();
  }

  // Consultar usuário autenticado na API
  Future<void> atualizarUsuario() async {
    if (_token == null) {
      throw Exception('Usuário não autenticado.');
    }

    final dadosUsuario = await AutenticacaoServico.obterUsuario(
      _token!,
    );

    _usuario = Usuario(
      dadosUsuario['nome'],
      dadosUsuario['email'],
    );

    notifyListeners();
  }

  // Logout
  void logout() {
    _usuario = null;
    _token = null;
    _exibicao = EmExibicao.telaProdutos;
    _idProduto = -1;

    notifyListeners();
  }
}

late GerenciadorEstado estadoApp;