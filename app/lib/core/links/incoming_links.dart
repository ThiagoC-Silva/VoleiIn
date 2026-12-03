import 'package:app_links/app_links.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Os links que abrem o app (docs/ui/telas.md, 11.1), atrás de uma interface
/// trocada por um dublê nos testes (docs/testes-referencia.md, seção 16.5).
abstract class IncomingLinks {
  /// O link que abriu o app fechado, ou nulo.
  Future<Uri?> launchLink();

  /// Os links que chegam com o app aberto ou em segundo plano.
  Stream<Uri> get openedLinks;
}

/// O `app_links`. O fluxo dele também entrega o link da abertura, que aqui
/// sai de [openedLinks] uma vez, porque já veio por [launchLink].
class AppLinksIncoming implements IncomingLinks {
  final _links = AppLinks();

  @override
  Future<Uri?> launchLink() => _links.getInitialLink();

  @override
  Stream<Uri> get openedLinks async* {
    final launch = await _links.getInitialLink();
    var skipLaunch = launch != null;
    await for (final uri in _links.uriLinkStream) {
      if (skipLaunch && uri == launch) {
        skipLaunch = false;
        continue;
      }
      skipLaunch = false;
      yield uri;
    }
  }
}

final incomingLinksProvider = Provider<IncomingLinks>(
  (ref) => AppLinksIncoming(),
);
