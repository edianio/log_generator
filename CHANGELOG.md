## 0.0.2

* Adiciona `LogLevel` com filtro via `minLevel`.
* Novos métodos `verbose` e `debug`.
* `Printer.showTimestamp` para incluir data/hora ISO-8601.
* `error` aceita `error` e `stackTrace` opcionais.

## 0.0.1

* Release inicial com logs coloridos (`info`, `warning`, `error`, `analytics`, `withTag`).
* Saída única via `debugPrint` (sem duplicação e sem `dart:io`).
* Flag `enabled` (padrão `kDebugMode`) para controlar logs em release.
* Suporte a Web.
