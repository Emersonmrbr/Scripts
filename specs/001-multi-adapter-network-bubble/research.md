# Research: Vários adaptadores de rede no bubble Wi-Fi / network

Os números de linha referem-se ao `src/windows/Windhawk/mac-island-doc/mod.wh.cpp` local
(`@version 3.4.0`, 163.752 linhas, ~9,1 MB), conferidos em 2026-11-28. Localize sempre pelo símbolo.

## R1. Origem da placa Wi-Fi selecionada

- **Decision**: novo `RefreshWifiAdapters()` em `ControlPanel`, que chama `WlanEnumInterfaces`,
  preenche `m_wifiAdapters` (GUID, `strInterfaceDescription`, `isState == connected`) e aplica a
  regra FR-002 para definir `m_wifiInterface`. `StartWifi()` (l. 111835) passa a chamá-lo no lugar
  do bloco `InterfaceInfo[0]` (l. 111847).
- **Rationale**: todas as chamadas do bubble já usam `m_wifiInterface`; trocar só a origem cobre
  FR-004 sem refatorar.
- **Alternatives considered**: passar o GUID como parâmetro a cada chamada (mais código, mais
  risco no limite do compilador).

## R2. Quando reavaliar a lista (FR-006)

- **Decision**: chamar `RefreshWifiAdapters()` na abertura da view Wi-Fi e ao receber
  `wlan_notification_acm_interface_arrival` / `_removal`. O handler de `WM_APP_WLAN` (l. 129611)
  hoje só aceita `scan_complete` e `disconnected`; os dois códigos entram nessa condição.
- **Rationale**: cobre hot-plug com o bubble aberto (AC-3) sem polling.
- **Alternatives considered**: só na abertura (não atende remoção com o bubble aberto).

## R3. Filtrar eventos pela placa (FR-005)

- **Decision**: acrescentar `GUID iface` a `WlanConnectionEvent` (l. 71926), preenchido com
  `data->InterfaceGuid` em `WlanNotificationCallback` (l. 71933). `OnWifiJoinEnded` retorna cedo
  quando `event.iface != m_wifiInterface`. Para `WM_APP_WLAN`, o callback passa em `lParam` os primeiros
  bytes do GUID (`GuidKey`, o código continua em `wParam`). Revisto na implementação: sem alocação,
  nada a liberar nem a drenar em `StopWifi`, menos código; os GUIDs de adaptador são aleatórios, então
  8 bytes bastam para distingui-los. O handler ignora
  `scan_complete`/`disconnected` cujo GUID difere de `m_wifiInterface`; `interface_arrival` e
  `_removal` nunca são filtrados (sempre disparam o refresh).
- **Rationale**: o callback recebe eventos de todas as interfaces (doc `WLAN_NOTIFICATION_ACM`).
- **Alternatives considered**: registrar notificação por interface (a API não oferece).

## R4. Regra de seleção e troca manual (FR-002, FR-003)

- **Decision**: `GUID m_wifiChosen` + `bool m_wifiHasChoice` só em memória. Seleção: escolha válida
  da sessão > placa conectada > primeira. Clique no header (novo `Part::WifiAdapter`, só quando
  `m_wifiAdapters.size() > 1`) avança para a próxima, grava a escolha, faz `m_networks.clear()`,
  `m_wifiScanAgain = true` e segue o fluxo atual de `UpdateWifi(scan)`.
- **Rationale**: decisões do clarify; reaproveita o fluxo de scan.
- **Alternatives considered**: lista de placas (mais código); persistir com `Wh_SetStringValue`
  (recusado no clarify).

## R4a. Decisões do segundo clarify (2026-11-28)

- **Liga/desliga**: o toggle usa `m_wifiInterface` (só a placa selecionada).
- **Troca durante join**: ao trocar, `m_connecting = false` e `m_connectingProfile.clear()`; o
  join segue. Em `OnWifiJoinEnded`, a limpeza de `m_createdProfiles` usa `event.iface` e roda para
  qualquer placa; o resto do handler só para `event.iface == m_wifiInterface`.
- **Nome**: alias via a linha de `GetIfTable2` com o mesmo `InterfaceGuid` (a tabela já é lida na
  view); descrição se vazio; corte com "…" pelo trimming do DirectWrite já usado no mod, se houver
  (confirmar na implementação).
- **Cabos**: sem nova notificação; leitura continua na atualização da view.

## R5. Scan em andamento ao trocar de placa

- **Decision**: manter o descarte existente por `m_wifiListId` (l. 129586); `WifiListJob` copia o
  GUID na criação (l. 111943). Validar no teste (quickstart, cenário 4).

## R6. Cabos (etapa 2, FR-007 a FR-009)

- **Decision**: `WiredState` ganha `std::wstring name` (`row.Alias`); `m_wired` vira
  `std::vector<WiredState>` e `m_wiredRow` (l. 73198) `std::vector<D2D1_RECT_F>`. Filtro mantido:
  `HardwareInterface && !FilterInterface && Type == IF_TYPE_ETHERNET_CSMACD`. Layout (l. 113112)
  reserva uma linha por item; `DrawWifi` (l. 120292) desenha no loop. Com um item, texto
  "Network cable" (FR-009); com mais, o alias.
- **Rationale**: o filtro atual já exclui vNICs do Hyper-V (que também reportam IfType 6).

## R7. Footprint

- **Decision**: medir o tamanho do `.wh.cpp` e compilar ao fim de cada etapa; commits separados.
  Se o compilador falhar por tamanho, guardar o diff da etapa para a issue upstream (plano B).
