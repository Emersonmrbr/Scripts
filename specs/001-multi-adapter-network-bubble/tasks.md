---

description: "Task list: vários adaptadores de rede no bubble Wi-Fi / network"
---

# Tasks: Vários adaptadores de rede no bubble Wi-Fi / network (Mac Island & Dock)

**Input**: Design documents from `/specs/001-multi-adapter-network-bubble/`

**Prerequisites**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md), [data-model.md](data-model.md), [contracts/ui-wifi-bubble.md](contracts/ui-wifi-bubble.md), [quickstart.md](quickstart.md)

**Tests**: o spec não pede testes automatizados (e não há como rodá-los fora do Windhawk). A
validação é manual, no Windhawk, pelos cenários do [quickstart.md](quickstart.md) (Princípio VI).

**Organization**: por história de usuário. Todo o código fica num único arquivo,
`src/windows/Windhawk/mac-island-doc/mod.wh.cpp` (abreviado **MOD** abaixo), então quase não há
paralelismo; localize sempre pelo símbolo (os números de linha do [research.md](research.md) são só
orientação).

## Format: `[ID] [P?] [Story] Description`

- **[P]**: pode rodar em paralelo (arquivo diferente, sem dependência pendente)
- **[Story]**: US1–US4 do [spec.md](spec.md)

---

## Phase 1: Setup

- [X] T001 Medir e anotar a linha de base de `src/windows/Windhawk/mac-island-doc/mod.wh.cpp` (linhas, bytes, `@version 3.4.0`) num novo `src/windows/Windhawk/mac-island-doc/README.md`, seção "Footprint" (R7)
- [ ] T002 Compilar o MOD sem alterações no Windhawk 1.7.3 e registrar o resultado em `src/windows/Windhawk/mac-island-doc/README.md` (confirma que a base compila antes de qualquer acréscimo, SC-001)
- [ ] T003 [P] Capturar telas de referência do bubble Wi-Fi / network da 3.4.0 (sem a USB e com um cabo) e guardar em `src/windows/Windhawk/mac-island-doc/baseline/` para a regressão de SC-006

---

## Phase 2: Foundational (bloqueia US1)

- [X] T004 Acrescentar `GUID iface` a `struct WlanConnectionEvent` e preenchê-lo com `data->InterfaceGuid` em `WlanNotificationCallback` em src/windows/Windhawk/mac-island-doc/mod.wh.cpp ([data-model.md](data-model.md) `WlanConnectionEvent.iface`; R3)
- [X] T005 Passar a chave do GUID (`GuidKey`, primeiros bytes) em `lParam` nos `WM_APP_WLAN` (código em `wParam`) em `WlanNotificationCallback`, em src/windows/Windhawk/mac-island-doc/mod.wh.cpp (R3, FR-005)

**Checkpoint**: compila; comportamento ainda idêntico (o GUID é só transportado).

---

## Phase 3: User Story 1 - Escolher a placa Wi-Fi usada pelo bubble (P1) 🎯 MVP

**Goal**: com duas placas, o header mostra "Wi-Fi · <alias>", alterna em ciclo e todas as ações
atuam na placa selecionada.

**Independent Test**: [quickstart.md](quickstart.md) Etapa 1, cenários 1–10.

- [X] T006 [US1] Declarar em `ControlPanel` o estado da lista e da seleção: `struct WifiAdapter`, `m_wifiAdapters`, `m_wifiChosen`, `m_wifiHasChoice` em src/windows/Windhawk/mac-island-doc/mod.wh.cpp ([data-model.md](data-model.md) `WifiAdapter.guid`, `WifiAdapter.name`, `WifiAdapter.connected`, Seleção Wi-Fi `m_wifiChosen`/`m_wifiHasChoice`, só em memória)
- [X] T007 [US1] Implementar `ControlPanel::RefreshWifiAdapters()` (WlanEnumInterfaces + nome pelo alias de `GetIfTable2` casado por `InterfaceGuid`, descrição se vazio + regra de seleção) em src/windows/Windhawk/mac-island-doc/mod.wh.cpp ([data-model.md](data-model.md) `WifiAdapter.name`, `WifiAdapter.connected` e transição 1 da Seleção Wi-Fi; FR-001, FR-002, FR-007a; sem `WlanQueryInterface` extra, FR-010)
- [X] T008 [US1] Trocar o bloco `InterfaceInfo[0]` de `ControlPanel::StartWifi()` pela chamada a `RefreshWifiAdapters()`, que passa a definir `m_wifiInterface`, em src/windows/Windhawk/mac-island-doc/mod.wh.cpp ([data-model.md](data-model.md) Seleção Wi-Fi `m_wifiInterface`; R1)
- [X] T009 [US1] Chamar `RefreshWifiAdapters()` na abertura da view Wi-Fi e aceitar `wlan_notification_acm_interface_arrival`/`_removal` no handler de `WM_APP_WLAN` em src/windows/Windhawk/mac-island-doc/mod.wh.cpp (R2, FR-006; remoção da selecionada volta à regra padrão)
- [X] T010 [US1] Em `ControlPanel::OnWifiJoinEnded`, limpar `m_createdProfiles` com `WlanDeleteProfile` em `event.iface` para qualquer placa e só tratar estado de join quando `event.iface == m_wifiInterface` em src/windows/Windhawk/mac-island-doc/mod.wh.cpp ([data-model.md](data-model.md) `WlanConnectionEvent.iface`; FR-005, R4a)
- [X] T011 [US1] Ignorar `scan_complete`/`disconnected` de placa não selecionada no handler de `WM_APP_WLAN` em src/windows/Windhawk/mac-island-doc/mod.wh.cpp (FR-005)
- [X] T012 [US1] Adicionar `Part::WifiAdapter` ao enum de partes do `ControlPanel` e o hit-test do header só quando `m_wifiAdapters.size() > 1` em src/windows/Windhawk/mac-island-doc/mod.wh.cpp (FR-003; [contracts/ui-wifi-bubble.md](contracts/ui-wifi-bubble.md) Header)
- [X] T013 [US1] Tratar o clique em `Part::WifiAdapter`: próxima placa em ciclo, gravar escolha da sessão, `m_connecting = false`, `m_connectingProfile.clear()`, `m_networks.clear()`, `m_wifiScanAgain = true`, `UpdateWifi(scan)` em src/windows/Windhawk/mac-island-doc/mod.wh.cpp ([data-model.md](data-model.md) transição 2 da Seleção Wi-Fi; FR-003, FR-005a)
- [X] T014 [US1] Desenhar o header "Wi-Fi · <nome>" com corte "…" (reaproveitando o trimming de texto existente, se houver) e manter o header da 3.4.0 com 0 ou 1 placa em src/windows/Windhawk/mac-island-doc/mod.wh.cpp ([data-model.md](data-model.md) `WifiAdapter.name`; FR-003, FR-007a, FR-009)
- [X] T014a [US1] Aplicar ao header com ≥ 2 placas o mesmo realce de hover das linhas de rede e manter o header clicável com o Wi-Fi (global) desligado, em src/windows/Windhawk/mac-island-doc/mod.wh.cpp (FR-003a, FR-004a)
- [X] T014b [US1] Registrar `Wh_Log` ao refazer a lista (quantidade e placa selecionada) e ao trocar de placa pelo header, em src/windows/Windhawk/mac-island-doc/mod.wh.cpp (FR-012)
- [X] T015 [US1] Conferir que as ações de rede (scan, conectar, desconectar, esquecer, senha) usam `m_wifiInterface` e que o liga/desliga continua global em src/windows/Windhawk/mac-island-doc/mod.wh.cpp ([data-model.md](data-model.md) Seleção Wi-Fi `m_wifiInterface`; FR-004)
- [X] T016 [US1] Compilar no Windhawk 1.7.3, anotar o novo tamanho em `src/windows/Windhawk/mac-island-doc/README.md` e, se estourar o limite, guardar o diff da etapa (plano B) (SC-001, R7)
- [ ] T017 [US1] Executar [quickstart.md](quickstart.md) Etapa 1 cenários 1–10 com AX201 + TP-Link e registrar o resultado em `specs/001-multi-adapter-network-bubble/quickstart.md` (SC-002, SC-003, SC-007, FR-010)

**Checkpoint**: US1 entregue; commit isolado "Wi-Fi" (FR-011).

---

## Phase 4: User Story 4 - Um adaptador de cada tipo fica igual (P1)

**Goal**: sem a USB, o bubble da etapa 1 é idêntico à 3.4.0.

**Independent Test**: [quickstart.md](quickstart.md) Regressão.

- [ ] T018 [US4] Com só a AX201 e um cabo, comparar o bubble com as telas de `src/windows/Windhawk/mac-island-doc/baseline/` e registrar em `specs/001-multi-adapter-network-bubble/quickstart.md` (SC-006, FR-009)

---

## Phase 5: User Story 2 - Uma linha por cabo de rede (P2)

**Goal**: uma linha por adaptador Ethernet físico, com nome, status e velocidade.

**Independent Test**: [quickstart.md](quickstart.md) Etapa 2 cenário 1.

- [X] T019 [US2] Converter `WiredState m_wired` em `std::vector<WiredState>` com `name`, e `m_wiredRow` em `std::vector<D2D1_RECT_F>` em src/windows/Windhawk/mac-island-doc/mod.wh.cpp ([data-model.md](data-model.md) `WiredState.name`, `WiredState.connected`, `WiredState.speed`; R6)
- [X] T020 [US2] Preencher um item por linha física no loop de `GetIfTable2` da atualização da view Wi-Fi, mantendo o filtro atual, em src/windows/Windhawk/mac-island-doc/mod.wh.cpp ([data-model.md](data-model.md) `WiredState.name` (alias; descrição se vazio), `WiredState.connected`, `WiredState.speed`; FR-007, FR-008)
- [X] T021 [US2] Reservar uma linha por item no layout (antes das redes) em src/windows/Windhawk/mac-island-doc/mod.wh.cpp (R6)
- [X] T022 [US2] Desenhar as linhas em `ControlPanel::DrawWifi()` em loop: um item → "Network cable"/"Cabo de rede"; dois ou mais → nome com "…"; ordem de enumeração do sistema; velocidade no formato atual `%g Gbps`/`%g Mbps` em src/windows/Windhawk/mac-island-doc/mod.wh.cpp ([contracts/ui-wifi-bubble.md](contracts/ui-wifi-bubble.md) Linhas de cabo; FR-007a, FR-007b, FR-007c, FR-009)
- [X] T023 [US2] Compilar no Windhawk 1.7.3, anotar o tamanho em `src/windows/Windhawk/mac-island-doc/README.md` (plano B se estourar) e executar [quickstart.md](quickstart.md) Etapa 2 cenário 1 (SC-001, SC-004)

**Checkpoint**: US2 entregue; commit isolado "cabos" (FR-011).

---

## Phase 6: User Story 3 - Adaptadores virtuais continuam ocultos (P2)

**Goal**: nenhum dos 10 adaptadores virtuais da máquina de referência aparece.

**Independent Test**: [quickstart.md](quickstart.md) Etapa 2 cenário 2.

- [ ] T024 [US3] Na máquina de referência, conferir que nenhum vEthernet, Tailscale, VPN, Bridge ou Bluetooth PAN aparece nas placas Wi-Fi nem nos cabos e registrar em `specs/001-multi-adapter-network-bubble/quickstart.md` (SC-005, FR-008)

---

## Phase 7: Polish & Cross-Cutting

- [ ] T025 Repetir a regressão de T018 com a etapa 2 aplicada e registrar em `specs/001-multi-adapter-network-bubble/quickstart.md` (SC-006)
- [ ] T026 [P] Completar `src/windows/Windhawk/mac-island-doc/README.md`: propósito do fork, base 3.4.0, como compilar/testar no Windhawk, tamanho por etapa, link para o spec (Princípio I)
- [ ] T027 [P] Preparar o diff upstream por etapa (Wi-Fi e cabos separados) em `src/windows/Windhawk/mac-island-doc/patches/` para anexar à issue em `ramensoftware/windhawk-mods`
- [ ] T028 Revisar comentários e identificadores novos em en-US e textos via `Tr()` em src/windows/Windhawk/mac-island-doc/mod.wh.cpp (Princípio VII)

---

## Dependencies & Execution Order

- Setup (T001–T003) → Foundational (T004–T005) → US1 (T006–T017) → US4 (T018) → US2 (T019–T023) → US3 (T024) → Polish.
- US2 não depende de US1 no código (partes diferentes do MOD), mas FR-011 pede Wi-Fi primeiro; US3 depende de US1 e US2 aplicados.
- Dentro de cada história as tarefas são sequenciais (mesmo arquivo).

## Parallel Opportunities

- T003 em paralelo com T001–T002 (só capturas de tela).
- T026 e T027 em paralelo entre si (arquivos diferentes), depois de T023.

## Implementation Strategy

- **MVP**: Phases 1–4 (US1 + regressão US4): entrega a placa USB utilizável, compilada e commitada sozinha.
- **Incremento 2**: US2 + US3 (cabos), commit separado.
- A cada etapa: compilar, medir tamanho, acionar o plano B se o compilador recusar.
- Antes de editar o `mod.wh.cpp` (e antes de cada commit de etapa), perguntar ao usuário se a
  alteração vai na `main` ou numa branch nova (Fluxo de Desenvolvimento da constituição).
