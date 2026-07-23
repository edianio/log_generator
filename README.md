# log_generator

Pacote Flutter simples para logs coloridos no console, com suporte a tags, níveis e timestamps.

## Features

- Logs coloridos via ANSI (`verbose`, `debug`, `info`, `warning`, `error`, `analytics`)
- Logs com tag customizada (`withTag`)
- Filtro por nível (`minLevel`)
- Prefixo/sufixo e timestamp via `Printer`
- Controle de habilitação (`enabled`, padrão `kDebugMode`)
- `error` com `error` e `stackTrace` opcionais
- Compatível com Web (sem `dart:io`)

## Getting started

Adicione a dependência no `pubspec.yaml`:

```yaml
dependencies:
  log_generator:
    path: ../log_generator # ou a origem do seu repositório
```

## Usage

```dart
import 'package:log_generator/log_generator.dart';

final log = LogGenerator(
  minLevel: LogLevel.info,
  printer: const Printer(showTimestamp: true),
);

log.verbose('detalhe fino'); // filtrado se minLevel for info
log.debug('estado interno');
log.info('Aplicação iniciada');
log.warning('Cache quase cheio');
log.error('Falha ao salvar', error: e, stackTrace: st);
log.analytics('screen_view: home');
log.withTag(tag: 'Auth', object: 'Usuário autenticado');

// Prefixo/sufixo customizados
final decorated = LogGenerator(
  printer: const Printer(start: '>> ', end: ' <<'),
);
decorated.info('mensagem');

// Desligar logs explicitamente
final silent = LogGenerator(enabled: false);
silent.info('não aparece');
```

## Additional information

Issues e contribuições: [github.com/edianio/log_generator](https://github.com/edianio/log_generator).
