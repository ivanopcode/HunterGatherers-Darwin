# Multiplayer Rotate And Undo Commands

## Description
Реализовать вариант 1: добавить в wire-протокол и обработку команд мультиплеера авторитативные действия rotateCommittedTile и undoCommittedTilePlacement для фазы meepleAction, чтобы исключить локальные full-replay артефакты и обеспечить консистентный синк между клиентами.

## Scope
1) API и протокол
- Расширить GameCommand новыми кейсами: rotateCommittedTile(coordinate, rotation), undoCommittedTilePlacement.
- Поднять MultiplayerProtocolVersion и задокументировать breaking change.
- Проверить, что сериализация/десериализация новых команд работает в persisted commit log.

2) MultiplayerSaga
- В apply(command) добавить маппинг новых команд в GameEffect.
- Сохранить существующую модель authoritative commit/reject для optimistic UI.
- Убедиться, что replay/restore применяет новые команды в корректном порядке.

3) GameLoopSaga
- Добавить обработчики GameEffect.rotateCommittedTile и GameEffect.undoCommittedTilePlacement.
- Для rotate: валидировать только активный placed tile текущего хода, пересобрать topology детерминированно, пересчитать meeple options/highlights.
- Для undo: откатить только текущий committed tile placement (без полного restart/startGame replay), вернуть фазу placement и currentTile.
- Обновить guard-условия/сообщения об ошибках (wrong phase, wrong coordinate, illegal rotation).

4) UI контейнер
- В multiplayer режиме отправлять новые GameCommand вместо локального hotseat-only поведения.
- Сохранить локальную временную нелегальную ротацию как UI preview; отправка rotate-команды только при легальной ориентации.
- Confirm/undo остаются фазо-зависимыми и доступны только активному игроку.

5) Тесты
- Добавить/обновить тесты для:
  - кодирования команд и версии протокола;
  - применения rotate/undo в game loop без reset всего матча;
  - стабильности replay/resync с новыми командами;
  - persistence compaction в hotseat store при несовпадении rotation между provisional place и final commit.

## Acceptance Criteria
- Новые команды присутствуют в GameCommand и корректно сериализуются/восстанавливаются.
- MultiplayerSaga применяет rotate/undo команды и распространяет состояние без визуального full-board reset.
- GameLoopSaga корректно обрабатывает rotate/undo только для текущего committed tile, с валидными guard-ошибками для невалидных входов.
- В мультиплеере после rotate/undo не возникает массового исчезновения/перерисовки всего поля; меняется только затронутый ход.
- Resync/replay после reconnect воспроизводит те же состояния, что и live-поток команд.
- Build + целевые тесты (core/game loop + app tests по hotseat/gameboard + multiplayer tests если есть) проходят.
