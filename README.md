# Diário de Anomalias

Diário de campo para Android inspirado no Diário 3 de *Gravity Falls*. Abra o livro, assine com seu nome e registre ocorrências com uma foto e as coordenadas da descoberta.

## Executar

Com Flutter 3.47.8, o SDK do Android e um aparelho ou emulador configurado:

```sh
flutter pub get
flutter run
```

`flutter test` verifica abertura do diário, identificação, recusa simulada de câmera, gravação e releitura de uma ocorrência.

## Código

- `lib/main.dart` inicia o app e configura o tema.
- `lib/livro.dart` contém a capa, a moldura das páginas e a transição.
- `lib/telas.dart` contém identificação, índice, formulário e detalhes.
- `lib/diario.dart` define os dados, o armazenamento com SharedPreferences e o canal com Android.
- `MainActivity.kt` pede as permissões no momento de uso, abre a câmera do Android e consulta a localização. As fotos salvas ficam na pasta privada do aplicativo.
- `lib/assets/` contém a capa do diário e o fundo de papel.

O nome é solicitado na primeira abertura. Depois, a página de propriedade mostra a assinatura por cerca de cinco segundos e vira automaticamente para o índice. O nome também aparece nas novas ocorrências.

Depois de tirar uma foto, use **Posição da foto** para colocá-la antes do título, antes das anotações ou no fim da página. O diário guarda a posição junto com a ocorrência.

## Demonstração

1. Abra o livro, informe um nome e toque em **Nova ocorrência**.
2. Preencha título e descrição. Toque em **Tirar foto** e negue a permissão para mostrar a mensagem. No mesmo formulário, toque novamente, permita e confirme a foto.
3. Toque em **Marcar localização**, permita o acesso e aguarde as coordenadas. Em um emulador, use o painel **Location** para enviar uma posição.
4. Salve, feche e reabra o app. Entre no diário e abra a ocorrência novamente para mostrar os dados, a foto e as coordenadas.
