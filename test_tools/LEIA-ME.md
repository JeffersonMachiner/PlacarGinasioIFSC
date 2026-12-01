# Testes usados para validar o projeto

Estes dois arquivos foram executados com o Dart SDK 3.13 contra os arquivos
reais `lib/models/sport.dart` e `lib/models/match_state.dart` (com um stub
mínimo do Flutter, pois testam só lógica pura):

- `testes.dart`: 47 verificações das regras (sets, set decisivo, esporte
  personalizado, cronômetro, JSON de todos os esportes).
- `app_simulado.dart`: "app" que usa a mesma lógica e envia ao servidor como o
  `PlacarSyncService` (um envio por vez, só o mais recente).

Eles não fazem parte do app e podem ser apagados.
