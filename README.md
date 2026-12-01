# Placar Esportivo

> **Resumo:** o app é só o **controle**. O placar que o público vê roda em uma
> página web (`server/`), aberta na TV. Quem toca nos botões do app não é
> espelhado na TV: ela só recebe o placar já atualizado.

App em Flutter/Dart para marcar placar de **qualquer esporte**. O app é o
controle; o placar que o público vê roda numa página web (`server/`).

## O que o app faz

- Tela inicial com um card para cada esporte pronto + **"Outro esporte"**, onde
  você cria qualquer modalidade do zero.
- Esportes prontos: futebol, futsal, handebol, basquete, rúgbi, vôlei, vôlei de
  praia, tênis, tênis de mesa e badminton.
- Todo esporte é descrito por **regras** (`lib/models/sport.dart`), em um destes
  três modos:
  - **Com cronômetro** (`tempo`): relógio regressivo, N períodos, faltas
    opcionais (futebol, basquete, handebol, rúgbi...).
  - **Em sets** (`sets`): sets para vencer, pontos por set, meta diferente no
    set decisivo e diferença mínima (vôlei, tênis, tênis de mesa, badminton...).
  - **Só pontos** (`simples`): placar simples, sem relógio nem sets.
- Edição dos nomes dos times, ajuste do tempo, reinício da partida (com
  confirmação) e aviso de fim de jogo nos esportes em sets.

## Como rodar

Pré-requisitos: [Flutter SDK](https://docs.flutter.dev/get-started/install)
instalado (canal stable) e um emulador/dispositivo conectado (ou Chrome, para
rodar no navegador).

```bash
cd placar_esportivo
flutter pub get
flutter run
```

Para rodar no navegador:

```bash
flutter run -d chrome
```

Para gerar um APK Android:

```bash
flutter build apk --release
```

## Estrutura do projeto

```
lib/
  main.dart                      # ponto de entrada
  models/
    sport.dart                   # regras de cada esporte (catálogo + personalizado)
    match_state.dart             # estado da partida (pontos, sets, cronômetro)
  screens/
    splash_screen.dart           # tela de carregamento com logo do IFSC
    home_screen.dart             # seleção de esporte
    scoreboard_screen.dart       # tela de controle do placar
  services/
    placar_sync_service.dart     # envio ao servidor, status e retentativas
  widgets/
    led_digit_box.dart           # dígitos de LED, rótulos e parafusos do painel
    custom_sport_dialog.dart     # formulário "Outro esporte"
    server_config_dialog.dart    # diálogo de URL/token/ativar/testar
server/
  server.js                      # servidor Node (sem dependências)
  public/index.html              # placar web exibido na TV
```

## Personalizações fáceis

- **Esporte novo só para você, sem mexer no código**: na tela inicial, toque em
  "Outro esporte", escolha o modo (cronômetro, sets ou só pontos) e preencha as
  regras. A última configuração fica salva no aparelho.
- **Esporte novo fixo na tela inicial**: em `sport.dart`, copie um dos
  `static const` (ex.: `Sport.volei`), ajuste os campos e inclua-o em
  `Sport.catalogo`.
- **Mudar cores/ícones**: campos `cor` e `icone` de cada esporte.
- **Mudar regras de set/vitória**: `setsParaVencer`, `metaSetPadrao`,
  `metaSetDecisivo` e `diferencaMinima`.

## Estética do painel (v2)

A tela do placar foi redesenhada para imitar um painel físico de ginásio:

- Chapa preta com moldura, parafusos nos cantos e rótulos serigrafados
  (SETS/FALTAS, PONTOS, PERÍODO, nomes LOCAL/VISITANTE em caixa alta).
- Dígitos de LED desenhados em `CustomPainter` como matriz de pontos
  (7 segmentos formados por círculos), com pontos apagados visíveis e halo
  de brilho — cronômetro em âmbar, demais displays em vermelho.
- O painel é montado em uma largura de projeto fixa (760px) e escalado com
  `FittedBox`, então as proporções ficam iguais em qualquer tela.
- Os controles (+/-, faltas, cronômetro, período) ficam abaixo do painel,
  fora da "chapa", para não poluir o visual.

Toda a lógica de partida em `lib/models/match_state.dart` permanece igual.

## Cronômetro regressivo (v3)

O cronômetro deixou de contar para cima e virou regressivo:

- `MatchState.tempoRestante` começa em `duracaoPeriodo` (padrão por esporte:
  45min futebol, 30min handebol, 10min basquete) e decresce a cada segundo
  enquanto ativo, até zerar (`tempoEsgotado`).
- Um novo ícone de relógio na barra superior (visível só em esportes com
  cronômetro) abre um diálogo para digitar minutos/segundos e chamar
  `MatchState.definirDuracao`. Só funciona com o cronômetro pausado.
- Ao chegar em 00:00, o cronômetro para sozinho e o display fica vermelho.
- "Próx. período" já recarrega o tempo para a duração definida.

## Tela de carregamento (v4)

Foi adicionada uma splash screen exibida ao abrir o app, antes da tela
inicial de escolha de esporte:

- `lib/screens/splash_screen.dart`: fundo branco, logo do IFSC centralizado
  (`assets/images/logo_ifsc.png`), indicador de progresso e texto
  "Carregando placar...".
- Fica visível por 2 segundos e então navega para `HomeScreen` com uma
  transição de fade.
- O logo foi adicionado em `assets/images/logo_ifsc.png` e declarado em
  `pubspec.yaml` (seção `flutter: assets:`).
- `main.dart` agora abre `SplashScreen` como tela inicial do `MaterialApp`.

## Controle remoto do placar web (v5)

O app funciona como **controle remoto**: tudo que você faz nele
(pontos, faltas, nomes, cronômetro, período, reset) é enviado ao servidor,
que repassa ao placar exibido na web. (Desde a v6, o painel de LED no app é
apenas uma pré-visualização opcional; veja abaixo.)

### Como usar

1. Na tela inicial (ícone de rede no topo) ou dentro de um placar (ícone de
   nuvem no topo), abra **Placar web**.
2. Informe a **URL do servidor** (ex.: `http://192.168.0.10:3000/api/placar`),
   o token (opcional) e ligue **Enviar placar ao servidor**.
3. Toque em **Testar** para conferir a conexão e depois em **Salvar**.

O ícone de nuvem mostra o estado: cinza = desativado, âmbar = enviando,
verde = servidor atualizado, vermelho = erro (toque para ver/corrigir; o
app tenta reenviar sozinho a cada 3 s).

### Contrato com o servidor

A cada mudança o app faz `POST <URL>` com `Content-Type: application/json`
(e `Authorization: Bearer <token>` se houver token). Resposta esperada: HTTP 2xx.

Cada envio é um **retrato completo** da partida (não um comando "+1"), então
o servidor só precisa guardar o último e repassá-lo ao placar web:

```json
{
  "esporte": "basquete",
  "esporteNome": "Basquete",
  "regras": {
    "modo": "tempo",
    "rotuloPontos": "pontos",
    "rotuloPeriodo": "Período",
    "usaFaltas": true
  },
  "timeA": { "nome": "Time A", "pontos": 12, "sets": 0, "faltas": 3 },
  "timeB": { "nome": "Time B", "pontos": 9,  "sets": 0, "faltas": 2 },
  "periodo": 2,
  "totalPeriodos": 4,
  "setAtual": null,
  "historicoSets": [],
  "cronometro": {
    "restanteMs": 431000,
    "duracaoMs": 600000,
    "ativo": true,
    "esgotado": false
  },
  "jogoFinalizado": false,
  "mensagemFinal": null,
  "atualizadoEm": "2026-10-26T18:30:00.000Z"
}
```

Notas:

- `esporte` é o identificador do esporte (`futebol`, `volei`, `tenis_mesa`,
  `personalizado`...) e `esporteNome` é o nome para exibir.
- `regras` diz à TV como montar o painel de qualquer esporte: `modo` (`tempo`,
  `sets` ou `simples`), o nome do que se marca (`rotuloPontos`: gols, pontos,
  games...), o nome do período e se há faltas. A TV não precisa conhecer cada
  esporte. Se um app antigo não enviar `regras`, a TV deduz do restante.
- No modo `sets`, `setAtual` e `historicoSets` são usados e `cronometro` é
  `null`; no modo `tempo`, `cronometro` existe e `setAtual` é `null`; no modo
  `simples` os dois são `null`. Em tênis, `pontos` representa **games**.
- **Cronômetro:** o app NÃO envia um dado por segundo. Ele envia quando o
  cronômetro inicia/pausa/zera, quando o tempo é ajustado, e um reenvio a cada
  15 s enquanto roda. O placar web deve, ao receber `ativo: true`, contar
  regressivamente sozinho a partir de `restanteMs` (usando o relógio do próprio
  navegador, não o `atualizadoEm`, para não depender do relógio do celular).
- Se o seu servidor espera outro formato (outro método HTTP, outros nomes de
  campo, WebSocket...), as adaptações ficam em dois lugares:
  `PlacarSyncService._postar` (`lib/services/placar_sync_service.dart`) e
  `MatchState.toJson` (`lib/models/match_state.dart`).

### Configuração de plataforma (pasta `android/` e `ios/`)

Estas pastas são geradas por `flutter create .` e não fazem parte do projeto
enviado, então ajuste-as no seu computador:

- **Android — permissão de internet:** em
  `android/app/src/main/AndroidManifest.xml`, dentro de `<manifest>`, adicione
  `<uses-permission android:name="android.permission.INTERNET" />`
  (o Flutter só a inclui nos builds de debug; sem isso o APK de release não
  consegue enviar nada).
- **Android — servidor em `http://` (sem HTTPS):** adicione
  `android:usesCleartextTraffic="true"` na tag `<application>` do mesmo
  arquivo. Se o servidor usar `https://`, não precisa.
- **iOS — servidor em `http://`:** libere o domínio/IP em `NSAppTransportSecurity`
  no `ios/Runner/Info.plist`.
- Celular e servidor precisam estar na mesma rede (ou o servidor, acessível
  pela internet). Use o IP da máquina do servidor, não `localhost`.

### Arquivos novos

```
lib/services/placar_sync_service.dart   # envio ao servidor, status e retentativas
lib/widgets/server_config_dialog.dart   # diálogo de URL/token/ativar/testar
```

Dependências novas no `pubspec.yaml`: `http` e `shared_preferences`
(rode `flutter pub get`).

## Placar web na TV (v6)

Fluxo:

```
App (controle)  --POST /api/placar-->  servidor  --SSE /events-->  TV (navegador)
```

- A TV abre uma página que só **exibe** o placar (painel de LED idêntico ao do
  app), adaptado às regras do esporte em jogo. Ela não tem botões e não envia nada ao servidor.
- Só o app altera a partida, e o servidor pode exigir um **token** para aceitar
  os envios.
- Se a TV recarregar ou a rede cair, ela se reconecta sozinha e recebe o último
  estado da partida.
- O cronômetro da TV conta regressivamente sozinho (relógio do navegador) e é
  corrigido a cada envio do app.
- No app, a tela do placar mostra agora um **resumo compacto** (pontos, período
  e tempo) + os controles. O ícone de olho no topo liga/desliga a
  pré-visualização do painel de LED.

### Como subir o servidor

Pré-requisito: Node.js 18 ou superior no computador que ficará ligado.

```bash
cd server
TOKEN=minhasenha PORT=3000 node server.js     # Windows (PowerShell): $env:TOKEN="minhasenha"; node server.js
```

O terminal mostra os endereços, por exemplo:

```
Abra na TV:  http://192.168.0.10:3000/
No app:      http://192.168.0.10:3000/api/placar
```

1. Na TV (ou no TV box/notebook ligado a ela), abra o primeiro endereço no
   navegador. Dê dois cliques (ou use o modo tela cheia do navegador) para
   ocupar a tela toda.
2. No app, abra **Placar web** (ícone de rede), cole a URL do segundo endereço,
   informe o token, ligue **Enviar placar ao servidor**, toque em **Testar** e
   **Salvar**.
3. Escolha o esporte e comece a marcar: a TV acompanha.

### Endpoints do servidor

| Rota | Quem usa | O que faz |
| ---- | -------- | --------- |
| `POST /api/placar` | app | Recebe o estado da partida (exige `Authorization: Bearer <TOKEN>` se `TOKEN` estiver definido). |
| `GET /events` | TV | Fluxo SSE: envia o estado atual e cada atualização. |
| `GET /api/placar` | teste | Mostra o último estado recebido. |
| `GET /health` | teste | Informa quantas telas estão conectadas. |
| `GET /` | TV | Página do placar. |

### Para usar pela internet (fora da rede local)

O servidor fala HTTP puro. Para acessá-lo de fora, publique-o atrás de um proxy
HTTPS (por exemplo Caddy, Nginx ou um túnel como Cloudflare Tunnel) e use sempre
um `TOKEN` forte. A URL da TV (`/`) fica pública, enquanto só quem tem o token
consegue alterar o placar. Em HTTPS você não precisa do ajuste de
`usesCleartextTraffic` no Android.

## Atualizações desta versão

- README: removidos `team_score_card.dart` e `timer_display.dart` da estrutura
  (não existem mais) e incluídos os arquivos reais.
- Adicionados `server/` (servidor Node) e a página da TV.
- Tela do placar no app passou a ser de controle (resumo compacto).
- Suporte a qualquer esporte: regras configuráveis (`Sport`), mais 5 esportes
  prontos, formulário "Outro esporte" e painel da TV guiado por `regras`.
