# Data Model: Vários adaptadores de rede no bubble Wi-Fi / network

Estado em memória do `ControlPanel`; nada é gravado.

## WifiAdapter (etapa 1)

| Campo | Origem | Regra |
| --- | --- | --- |
| `guid` | `WLAN_INTERFACE_INFO.InterfaceGuid` | identidade da placa |
| `name` | `MIB_IF_ROW2.Alias` da linha com o mesmo `InterfaceGuid`; se vazio, `strInterfaceDescription` | exibido no header, cortado com "…"; não traduzido |
| `connected` | `isState == wlan_interface_state_connected` | sem `WlanQueryInterface` extra |

Coleção: `m_wifiAdapters`, refeita por `RefreshWifiAdapters()` na abertura do bubble e em
`interface_arrival` / `interface_removal`.

## Seleção Wi-Fi

| Campo | Regra |
| --- | --- |
| `m_wifiInterface` | placa selecionada; usada por todas as ações do bubble |
| `m_wifiChosen` + `m_wifiHasChoice` | última escolha manual da sessão; zerada ao reiniciar |

Transições:
1. Refresh: se há escolha e ela está em `m_wifiAdapters` → ela; senão a primeira conectada na
   ordem da lista; senão a primeira; sem placas → `m_hasWifi = false`.
2. Clique no header (≥ 2 placas): próxima placa em ciclo → vira escolha da sessão → limpa
   redes e refaz scan.
3. Outra placa conecta: nada muda (a escolha prevalece).

## WlanConnectionEvent

Acrescenta `iface` (GUID de `WLAN_NOTIFICATION_DATA.InterfaceGuid`). Evento com `iface` diferente
de `m_wifiInterface` não altera `m_connecting`; a limpeza de profile temporário de
`m_createdProfiles` é feita com `WlanDeleteProfile` em `event.iface` (a placa do evento), para que
uma conexão deixada para trás ao trocar de placa (FR-005a) ainda seja limpa.

## WiredState (etapa 2)

| Campo | Origem |
| --- | --- |
| `name` | `MIB_IF_ROW2.Alias`; se vazio, `Description` |
| `connected` | `OperStatus == IfOperStatusUp && MediaConnectState == Connected` |
| `speed` | `ReceiveLinkSpeed` |

Coleção `m_wired` (um item por adaptador físico Ethernet) e `m_wiredRow` (um retângulo por item).
