import 'package:flutter/material.dart';
import 'package:sportcar/servicos/autenticacao_servico.dart';

// Diálogo "Escolha uma conta". As contas vêm do serviço de usuários.
// Retorna o e-mail da conta escolhida, ou null se a pessoa cancelar.
Future<String?> escolherConta(BuildContext context) async {
  final contas = await AutenticacaoServico.listarContas();
  if (!context.mounted) return null;

  return showDialog<String>(
    context: context,
    builder: (contexto) => SimpleDialog(
      title: const Text('Escolha uma conta'),
      children: [
        for (final conta in contas)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(contexto, conta['email'].toString()),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(child: Text(conta['nome'].toString()[0])),
              title: Text(conta['nome'].toString()),
              subtitle: Text(conta['email'].toString()),
            ),
          ),
      ],
    ),
  );
}
