import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:page_view_dot_indicator/page_view_dot_indicator.dart';

import 'package:sportcar/componentes/cartao_comentario.dart';
import 'package:sportcar/componentes/cartao_detalhes_produto.dart';
import 'package:sportcar/componentes/controles_usuario.dart';
import 'package:sportcar/gerenciador_estado.dart';
import 'package:sportcar/servicos/api.dart';

class Detalhes extends StatefulWidget {
  const Detalhes({super.key});

  @override
  State<Detalhes> createState() => _DetalhesState();
}

class _DetalhesState extends State<Detalhes> {
  dynamic _produto;

  List<dynamic> _comentarios = [];

  bool _carregandoProduto = true;
  bool _carregandoComentarios = false;

  // Lazy-loading dos comentários
  static const int _comentariosPorPagina = 5;
  int _ultimoComentario = 0;
  bool _temMaisComentarios = false;
  bool _carregandoMaisComentarios = false;
  bool _curtiu = false;
  bool _carregandoFavorito = false;

  String? _erro;
  String? _tokenProcessado;
  int? _idProcessado;

  final TextEditingController _controladorNovoComentario =
      TextEditingController();

  final ScrollController _controladorListaProdutos =
      ScrollController();

  late PageController _controladorSlides;
  int _slideSelecionado = 0;

  @override
  void initState() {
    super.initState();

    _controladorSlides = PageController(initialPage: 0);

    // Perto do fim da tela, busca a próxima página de comentários.
    _controladorListaProdutos.addListener(() {
      final posicao = _controladorListaProdutos.position;
      if (posicao.maxScrollExtent - posicao.pixels < 200) {
        _carregarMaisComentarios();
      }
    });

    _carregarProduto();
    _carregarComentarios();
  }

  @override
  void dispose() {
    _controladorNovoComentario.dispose();
    _controladorListaProdutos.dispose();
    _controladorSlides.dispose();
    super.dispose();
  }

  Future<void> _carregarProduto() async {
    final int idProduto = estadoApp.idProduto;
    final String? token = estadoApp.token;

    _idProcessado = idProduto;
    _tokenProcessado = token;

    setState(() {
      _carregandoProduto = true;
      _erro = null;
    });

    try {
      dynamic resposta;

      if (token != null) {
        // Usuário autenticado recebe os detalhes técnicos.
        resposta = await Api.get(
          '/carros/$idProduto/detalhes-tecnicos',
          token: token,
        );
      } else {
        // Visitante recebe somente as informações públicas.
        resposta = await Api.get('/carros/$idProduto');
      }

      if (!mounted) return;

      setState(() {
        _produto = resposta;
        _carregandoProduto = false;
      });

      if (token != null) {
        await _carregarFavorito();
      } else {
        setState(() {
          _curtiu = false;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _erro = e.toString().replaceFirst('Exception: ', '');
        _carregandoProduto = false;
      });
    }
  }

  Future<void> _carregarComentarios() async {
    final int idProduto = estadoApp.idProduto;

    setState(() {
      _carregandoComentarios = true;
      _ultimoComentario = 0;
      _temMaisComentarios = false;
    });

    try {
      final resposta = await Api.get(
        '/carros/$idProduto/comentarios?ultimo_id=0&limite=$_comentariosPorPagina',
      );

      if (!mounted) return;

      setState(() {
        _comentarios = List<dynamic>.from(resposta['comentarios'] ?? []);
        _ultimoComentario = resposta['ultimo_id'] ?? 0;
        _temMaisComentarios = resposta['tem_mais'] == true;
        _carregandoComentarios = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _carregandoComentarios = false;
      });

      _mostrarMensagem(
        'Não foi possível carregar os comentários.',
      );
    }
  }

  // Próxima página de comentários.
  Future<void> _carregarMaisComentarios() async {
    if (_carregandoComentarios ||
        _carregandoMaisComentarios ||
        !_temMaisComentarios) {
      return;
    }

    final int idProduto = estadoApp.idProduto;

    setState(() {
      _carregandoMaisComentarios = true;
    });

    try {
      final resposta = await Api.get(
        '/carros/$idProduto/comentarios'
        '?ultimo_id=$_ultimoComentario&limite=$_comentariosPorPagina',
      );

      if (!mounted) return;

      setState(() {
        _comentarios.addAll(List<dynamic>.from(resposta['comentarios'] ?? []));
        _ultimoComentario = resposta['ultimo_id'] ?? _ultimoComentario;
        _temMaisComentarios = resposta['tem_mais'] == true;
        _carregandoMaisComentarios = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _carregandoMaisComentarios = false;
      });

      _mostrarMensagem('Não foi possível carregar mais comentários.');
    }
  }

  Future<void> _carregarFavorito() async {
    final token = estadoApp.token;

    if (token == null) return;

    try {
      final resposta = await Api.get(
        '/carros/${estadoApp.idProduto}/favorito',
        token: token,
      );

      if (!mounted) return;

      setState(() {
        _curtiu = resposta['favoritado'] == true;

        if (_produto != null &&
            _produto['likes'] != null) {
          _produto['likes'] = resposta['likes'];
        }
      });
    } catch (e) {
      if (!mounted) return;

      _mostrarMensagem(
        'Não foi possível consultar o favorito: '
        '${e.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }

  Future<void> _alternarFavorito() async {
    final token = estadoApp.token;

    if (token == null || _carregandoFavorito) return;

    setState(() {
      _carregandoFavorito = true;
    });

    try {
      final resposta = await Api.post(
        '/carros/${estadoApp.idProduto}/favorito',
        {},
        token: token,
      );

      if (!mounted) return;

      setState(() {
        _curtiu = resposta['favoritado'] == true;

        if (_produto != null) {
          _produto['likes'] = resposta['likes'];
        }

        _carregandoFavorito = false;
      });

      _mostrarMensagem(
        _curtiu
            ? 'Obrigado pela avaliação!'
            : 'Avaliação removida.',
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _carregandoFavorito = false;
      });

      _mostrarMensagem(
        'Não foi possível atualizar o favorito: '
        '${e.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }

  Future<void> _adicionarComentario() async {
    final token = estadoApp.token;
    final conteudo = _controladorNovoComentario.text.trim();

    if (token == null) {
      _mostrarMensagem('Faça login para comentar.');
      return;
    }

    if (conteudo.isEmpty) {
      _mostrarMensagem('Digite um comentário.');
      return;
    }

    try {
      final resposta = await Api.post(
        '/carros/${estadoApp.idProduto}/comentarios',
        {
          'conteudo': conteudo,
        },
        token: token,
      );

      if (!mounted) return;

      setState(() {
        _comentarios.insert(0, resposta);
        _controladorNovoComentario.clear();
      });

      _mostrarMensagem('Comentário adicionado com sucesso!');
    } catch (e) {
      if (!mounted) return;

      _mostrarMensagem(
        'Não foi possível adicionar o comentário: '
        '${e.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }

  Future<bool> _confirmarExclusao() async {
    final resultado = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Excluir comentário'),
          content: const Text(
            'Deseja realmente apagar este comentário?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('NÃO'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('SIM'),
            ),
          ],
        );
      },
    );

    return resultado == true;
  }

  Future<bool> _excluirComentario(dynamic comentario) async {
    final token = estadoApp.token;

    if (token == null) return false;

    final idComentario = comentario['_id'];

    try {
      await Api.delete(
        '/comentarios/$idComentario',
        token: token,
      );

      if (!mounted) return false;

      setState(() {
        _comentarios.removeWhere(
          (item) => item['_id'] == idComentario,
        );
      });

      _mostrarMensagem('Comentário excluído.');

      return true;
    } catch (e) {
      if (!mounted) return false;

      _mostrarMensagem(
        'Não foi possível excluir o comentário.',
      );

      return false;
    }
  }

  void _mostrarMensagem(String mensagem) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem)),
    );
  }

  Widget _exibirMensagemComentariosInexistentes() {
    return const Padding(
      padding: EdgeInsets.all(24),
      child: Center(
        child: Column(
          children: [
            Icon(Icons.comment, size: 26),
            Text(
              'Não existem comentários',
              style: TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget _exibirComentarios() {
    if (_carregandoComentarios) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_comentarios.isEmpty) {
      return _exibirMensagemComentariosInexistentes();
    }

    // A lista rola junto com a tela inteira.
    final lista = ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _comentarios.length,
        itemBuilder: (context, index) {
          final comentario = _comentarios[index];

          final usuarioLogadoComentou =
              estadoApp.usuario != null &&
              estadoApp.usuario!.email ==
                  comentario['user']['email'];

          return Dismissible(
              key: ValueKey(comentario['_id']),
              direction: usuarioLogadoComentou
                  ? DismissDirection.endToStart
                  : DismissDirection.none,
              background: Container(
                alignment: Alignment.centerRight,
                child: const Padding(
                  padding: EdgeInsets.only(right: 12),
                  child: Icon(
                    Icons.delete,
                    color: Colors.red,
                  ),
                ),
              ),
              confirmDismiss: (direction) async {
                final confirmou = await _confirmarExclusao();

                if (!confirmou) return false;

                return await _excluirComentario(comentario);
              },
              child: CartaoComentario(
                comentario: comentario,
                somenteLeitura: !usuarioLogadoComentou,
              ),
          );
        },
    );

    return Column(
      children: [
        lista,
        if (_carregandoMaisComentarios)
          const Padding(
            padding: EdgeInsets.all(16),
            child: CircularProgressIndicator(color: Colors.green),
          )
        else if (_temMaisComentarios)
          TextButton(
            onPressed: _carregarMaisComentarios,
            child: const Text('Ver mais comentários'),
          ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _exibirProduto() {
    final usuarioLogado = estadoApp.usuario != null;

    final nomeFabricante =
        _produto['company']?['name']?.toString() ?? 'Fabricante';

    final List<String> imagens = List<String>.from(
      _produto['product']?['images'] ?? [],
    );
    if (imagens.isEmpty) imagens.add('');

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Row(
          children: [
            Row(
              children: [
                Image.asset(
                  'recursos/imagens/logo.jpeg',
                  width: 38,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(Icons.directions_car);
                  },
                ),
                Padding(
                  padding: const EdgeInsets.only(
                    left: 10,
                    bottom: 5,
                  ),
                  child: Text(
                    nomeFabricante,
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
              ],
            ),
            const Spacer(),
            GestureDetector(
              onTap: () {
                estadoApp.exibirProdutos();
              },
              child: const Icon(
                Icons.arrow_back,
                size: 30,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        controller: _controladorListaProdutos,
        children: [
          SizedBox(
            height: 230,
            child: Stack(
              children: [
                PageView.builder(
                  itemCount: imagens.length,
                  controller: _controladorSlides,
                  onPageChanged: (slide) {
                    setState(() {
                      _slideSelecionado = slide;
                    });
                  },
                  itemBuilder: (context, pagePosition) {
                    return Image.network(
                      Api.urlArquivo(imagens[pagePosition]),
                      fit: BoxFit.cover,
                      width: double.infinity,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: Colors.black12,
                          width: double.infinity,
                          child: const Icon(
                            Icons.directions_car,
                            size: 90,
                          ),
                        );
                      },
                    );
                  },
                ),
                Align(
                  alignment: Alignment.topRight,
                  child: ControlesUsuario(
                    produto: _produto,
                    usuarioCurtiu: _curtiu,
                    usuarioLogado: usuarioLogado,
                    onCurtiu: _alternarFavorito,
                    onDescurtiu: _alternarFavorito,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: PageViewDotIndicator(
              currentItem: _slideSelecionado,
              count: imagens.length,
              unselectedColor: Colors.black26,
              selectedColor: Colors.green,
              duration: const Duration(milliseconds: 200),
              boxShape: BoxShape.circle,
            ),
          ),
          CartaoDetalhesProduto(
            produto: _produto,
            curtiu: _curtiu,
            onCurtir: usuarioLogado ? _alternarFavorito : null,
          ),
          const Center(
            child: Text(
              'Comentários',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          if (usuarioLogado)
            Padding(
              padding: const EdgeInsets.all(6),
              child: TextField(
                controller: _controladorNovoComentario,
                keyboardType: TextInputType.text,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  hintText: 'Digite aqui seu comentário...',
                  suffixIcon: IconButton(
                    onPressed: _adicionarComentario,
                    icon: const Icon(
                      Icons.send,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),
            ),
          _exibirComentarios(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<GerenciadorEstado>();

    // Recarrega os dados quando o usuário entra ou sai da conta.
    // Assim, os detalhes técnicos acompanham o estado da autenticação.
    if (_tokenProcessado != estado.token ||
        _idProcessado != estado.idProduto) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _carregarProduto();
          _carregarComentarios();
        }
      });
    }

    if (_carregandoProduto) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_erro != null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Detalhes do carro'),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: Colors.red,
                  size: 48,
                ),
                const SizedBox(height: 12),
                Text(
                  _erro!,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _carregarProduto,
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_produto == null) {
      return const Scaffold(
        body: Center(
          child: Text('Carro não encontrado.'),
        ),
      );
    }

    return _exibirProduto();
  }
}