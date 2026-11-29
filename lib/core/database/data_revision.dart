import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Contador incrementado a cada escrita relevante no SQLite.
///
/// Os providers de leitura observam este valor para atualizar as telas
/// automaticamente depois de alterações no banco.
class DataRevision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final dataRevisionProvider = NotifierProvider<DataRevision, int>(
  DataRevision.new,
);
