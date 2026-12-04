
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sportcar/componentes/cartao_produto.dart';
import 'package:sportcar/gerenciador_estado.dart';
import 'package:sportcar/servicos/carros_servico.dart';

class Produtos extends StatefulWidget {
  const Produtos({super.key});

  @override
  State<Produtos> createState() => _ProdutosState();
}

class _ProdutosState extends State<Produtos> {
  final List<dynamic> _produtos = [];

  final TextEditingController _controladorFiltro =
      TextEditingController();

  final ScrollController _scrollController = ScrollController();

  Timer? _timerPesquisa;

  bool _carregandoProdutos = true;
  bool _carregandoMais = false;
  bool _temMais = true;

  int _ultimoId = 0;
  int _versaoConsulta = 0;

  String _filtro = '';
  String? _erro;
  String? _erroMais;

  @override
  void initState() {
    super.initState();

    _scrollController.addListener(_verificarRolagem);

    _carregarProdutos(reiniciar: true);
  }

  @override
  void dispose() {
    _timerPesquisa?.cancel();
    _controladorFiltro.dispose();
    _scrollController.dispose();

    super.dispose();
  }

  // Detecta quando o usuário está chegando ao final da lista.
  void _verificarRolagem() {
    if (!_scrollController.hasClients) return;

    final posicao = _scrollController.position;

    if (posicao.maxScrollExtent - posicao.pixels < 300) {
      _carregarMais();
    }
  }

  // Carrega a primeira página ou reinicia a consulta.
  Future<void> _carregarProdutos({
    bool reiniciar = false,
  }) async {
    if (reiniciar) {
      _versaoConsulta++;

      setState(() {
        _produtos.clear();
        _ultimoId = 0;
        _temMais = true;
        _erro = null;
        _erroMais = null;
        _carregandoProdutos = true;
        _carregandoMais = false;
      });
    }

    await _buscarPagina(
      reiniciar: reiniciar,
      versao: _versaoConsulta,
    );
  }

  // Busca uma página de três carros no backend.
  Future<void> _buscarPagina({
    required bool reiniciar,
    required int versao,
  }) async {
    if (!reiniciar && (_carregandoMais || !_temMais)) {
      return;
    }

    if (!reiniciar) {
      setState(() {
        _carregandoMais = true;
        _erroMais = null;
      });
    }

    try {
      final resposta = await CarrosServico.listar(
        ultimoId: reiniciar ? 0 : _ultimoId,
        limite: 3,
        busca: _filtro,
        token: estadoApp.token,
      );

      if (!mounted || versao != _versaoConsulta) return;

      final novosCarros = List<dynamic>.from(
        resposta['carros'] ?? [],
      );
      debugPrint('========== LAZY LOADING ==========');
    debugPrint('Carros recebidos nesta página: ${novosCarros.length}');
    debugPrint('IDs recebidos: ${novosCarros.map((c) => c['_id']).toList()}');
    debugPrint('Total antes de adicionar: ${_produtos.length}');

      setState(() {
        _produtos.addAll(novosCarros);
        debugPrint('Total depois de adicionar: ${_produtos.length}');
        debugPrint('==================================');

        _ultimoId = resposta['ultimo_id'] ?? _ultimoId;

        _temMais = resposta['tem_mais'] ?? false;

        _carregandoProdutos = false;
        _carregandoMais = false;

        _erro = null;
        _erroMais = null;
      });
    } catch (e) {
      if (!mounted || versao != _versaoConsulta) return;

      setState(() {
        if (reiniciar) {
          _erro = e.toString();
          _carregandoProdutos = false;
        } else {
          _erroMais = e.toString();
        }

        _carregandoMais = false;
      });
    }
  }

  // Solicita a próxima página.
  Future<void> _carregarMais() async {
    if (_carregandoProdutos ||
        _carregandoMais ||
        !_temMais ||
        _erro != null) {
      return;
    }

    await _buscarPagina(
      reiniciar: false,
      versao: _versaoConsulta,
    );
  }

  // Pesquisa diretamente no backend.
  void _pesquisar(String texto) {
    _timerPesquisa?.cancel();

    _timerPesquisa = Timer(
      const Duration(milliseconds: 400),
      () {
        if (!mounted) return;

        _filtro = texto.trim();

        _carregarProdutos(reiniciar: true);
      },
    );
  }

  // Atualiza a listagem.
  Future<void> _atualizarProdutos() async {
    _timerPesquisa?.cancel();

    _controladorFiltro.clear();
    _filtro = '';

    await _carregarProdutos(reiniciar: true);
  }

  // Login pela API.
  Future<void> _login() async {
    final emailController = TextEditingController();
    final senhaController = TextEditingController();

    String? erroLogin;
    bool carregando = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, atualizarDialog) {
            return AlertDialog(
              title: const Text('Entrar na SportCar'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'E-mail',
                      prefixIcon: Icon(Icons.email),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: senhaController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Senha',
                      prefixIcon: Icon(Icons.lock),
                    ),
                  ),
                  if (erroLogin != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      erroLogin!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: carregando
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: carregando
                      ? null
                      : () async {
                          if (emailController.text.trim().isEmpty ||
                              senhaController.text.isEmpty) {
                            atualizarDialog(() {
                              erroLogin = 'Preencha e-mail e senha.';
                            });
                            return;
                          }

                          atualizarDialog(() {
                            carregando = true;
                            erroLogin = null;
                          });

                          try {
                            await estadoApp.loginComApi(
                              email: emailController.text.trim(),
                              senha: senhaController.text,
                            );

                            if (!mounted || !dialogContext.mounted) {
                              return;
                            }

                            Navigator.pop(dialogContext);

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Login realizado com sucesso!',
                                ),
                              ),
                            );

                            await _carregarProdutos(reiniciar: true);
                          } catch (e) {
                            if (!dialogContext.mounted) return;

                            atualizarDialog(() {
                              carregando = false;
                              erroLogin = e
                                  .toString()
                                  .replaceFirst('Exception: ', '');
                            });
                          }
                        },
                  child: carregando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Entrar'),
                ),
              ],
            );
          },
        );
      },
    );

    emailController.dispose();
    senhaController.dispose();
  }

  // Logout.
  void _logout() {
    estadoApp.logout();

    _carregarProdutos(reiniciar: true);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Você foi desconectado com sucesso.'),
      ),
    );
  }

  // Indicador da próxima página.
  Widget _construirCarregamentoMais() {
    if (_erroMais != null) {
      return Center(
        child: TextButton.icon(
          onPressed: _carregarMais,
          icon: const Icon(Icons.refresh),
          label: const Text('Tentar carregar mais'),
        ),
      );
    }

    if (_carregandoMais) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(
            color: Colors.green,
          ),
        ),
      );
    }

    return const SizedBox(height: 20);
  }

  @override
  Widget build(BuildContext context) {
    final usuarioLogado = estadoApp.usuario != null;

    return Scaffold(
      appBar: AppBar(
        actions: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 10,
              ),
              child: TextField(
                controller: _controladorFiltro,
                onChanged: _pesquisar,
                decoration: const InputDecoration(
                  hintText: 'Pesquisar carros...',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.search),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 15),
            child: IconButton(
              tooltip: usuarioLogado ? 'Sair' : 'Entrar',
              onPressed: usuarioLogado ? _logout : _login,
              icon: Icon(
                usuarioLogado ? Icons.logout : Icons.login,
              ),
            ),
          ),
        ],
      ),
      body: _carregandoProdutos
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : _erro != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 48,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Não foi possível carregar os carros.\n$_erro',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            _carregarProdutos(reiniciar: true);
                          },
                          child: const Text('Tentar novamente'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  color: Colors.green,
                  onRefresh: _atualizarProdutos,
                  child: _produtos.isEmpty
                      ? ListView(
                          controller: _scrollController,
                          physics:
                              const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 150),
                            Center(
                              child: Text(
                                'Nenhum carro encontrado.',
                                style: TextStyle(fontSize: 16),
                              ),
                            ),
                          ],
                        )
                      : GridView.builder(
                          controller: _scrollController,
                          physics:
                              const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(4),
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 350,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                            mainAxisExtent: 480,
                          ),
                              itemCount: _produtos.length +
                              (_temMais || _carregandoMais ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index >= _produtos.length) {
                              return _construirCarregamentoMais();
                            }

                            return CartaoProduto(
                              produto: _produtos[index],
                            );
                          },
                        ),
                ),
    );
  }
}
