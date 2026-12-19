import 'package:intl/intl.dart';

final _moeda = NumberFormat.currency(locale: 'pt_BR', symbol: r'R$');

// Formata o preço no padrão brasileiro, por exemplo R$ 40.000.000,00.
String formatarPreco(dynamic valor) {
  if (valor is num) return _moeda.format(valor);
  return 'Preço não informado';
}
