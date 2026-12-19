import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class CartaoComentario extends StatelessWidget {
  final dynamic comentario;
  final bool somenteLeitura;

  const CartaoComentario({
    super.key,
    required this.comentario,
    required this.somenteLeitura,
  });

  @override
  Widget build(BuildContext context) {
    final data = DateTime.tryParse(comentario["datetime"]?.toString() ?? '');
    final dataFormatada =
        data != null ? DateFormat('dd/MM/yyyy HH:mm').format(data) : '';

    return Card(
      color: somenteLeitura ? Colors.white54 : Colors.green[100],
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 6),
            child: Container(
              alignment: Alignment.topLeft,
              child: Text(
                comentario["content"],
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(bottom: 6.0),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 10.0, left: 6.0),
                  child: Text(
                    dataFormatada,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 10.0),
                  child: Text(
                    comentario["user"]["name"],
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
