# Mac Island & Dock: vários adaptadores de rede no bubble "Wi-Fi / network"

Documento de descoberta, usado como entrada do SDD (GitHub Spec Kit).

| Item             | Valor                                                                                                                                    |
| ---------------- | ---------------------------------------------------------------------------------------------------------------------------------------- |
| Mod              | Mac Island & Dock (`mac-island-dock`)                                                                                                    |
| Autor upstream   | caliberda (`@cesarkali`)                                                                                                                 |
| Versão analisada | 3.4.0                                                                                                                                    |
| Fonte            | `ramensoftware/windhawk-mods` → `mods/mac-island-dock.wh.cpp` (~168k linhas, ~9 MB, arquivo único)                                       |
| Windhawk         | 1.7.3                                                                                                                                    |
| SO de teste      | Windows 11 26H2 (build 26300.10075)                                                                                                      |
| Issue upstream   | `ramensoftware/windhawk-mods`: `[Mac Island & Dock] Wi-Fi / network bubble: show all Wi-Fi/Ethernet adapters (e.g. onboard + USB Wi-Fi)` |

---

## 1. Problema

O bubble **Wi-Fi / network** do Control center (Island settings → Control center → _Wi-Fi / network_) considera apenas **um adaptador Wi-Fi** e mostra **uma única linha "Network cable"**, com todos os adaptadores Ethernet físicos somados.

Em máquinas com mais de um adaptador, isso gera dois problemas:

- Um adaptador Wi-Fi extra (por exemplo um dongle USB) fica invisível: não aparecem as redes dele, e não dá para conectar, desconectar ou esquecer uma rede por ele.
- Não dá para saber qual cabo está ativo (dock, onboard) nem a velocidade de cada um.

### Cenário real (máquina de referência)

Saída de `Get-NetAdapter`: 14 adaptadores, dos quais apenas 4 são físicos.

| Nome             | Descrição                            | Tipo     | Status       |
| ---------------- | ------------------------------------ | -------- | ------------ |
| EthernetDockDell | Dell Giga Ethernet (dock)            | Ethernet | Up, 1 Gbps   |
| Ethernet         | Realtek Gaming 2.5GbE (onboard)      | Ethernet | Disconnected |
| Wi-Fi            | Intel Wi-Fi 6 AX201 160MHz (onboard) | Wi-Fi    | Disconnected |
| Wi-FiTpLink      | TP-Link Wireless Nano USB            | Wi-Fi    | Disconnected |

Os outros 10 são virtuais e já ficam fora hoje: vEthernet do Hyper-V (Default Switch, WSL, USB, USBIP, PCIe, WI-FI), Tailscale, Kaspersky VPN, Bluetooth PAN e Network Bridge.

---

## 2. Comportamento atual (análise do código)

> As linhas são referentes à v3.4.0 e servem apenas como orientação. Antes de editar, localize pelo nome do símbolo.

### 2.1 Wi-Fi: o adaptador fica fixo em `InterfaceInfo[0]`

`ControlPanel::StartWifi()` (~l. 111835):

```cpp
if (WlanEnumInterfaces(m_wlan, nullptr, &interfaces) == ERROR_SUCCESS) {
    if (interfaces->dwNumberOfItems > 0) {
        m_wifiInterface = interfaces->InterfaceInfo[0].InterfaceGuid;
        m_hasWifi = true;
    }
    WlanFreeMemory(interfaces);
}
```

- O GUID é escolhido **uma única vez**, quando o WLAN handle é aberto. Ele não é reavaliado em hot-plug (por exemplo, quando o USB é inserido ou removido) nem quando outro adaptador conecta.
- Qual adaptador é o `[0]` depende da ordem de enumeração do WLAN Service. Ele pode ser a placa USB, o que esconde a onboard, ou o contrário.
- O membro `GUID m_wifiInterface` (~l. 73138) é usado em todas as operações do bubble:

| Uso                                                                                            | Local aprox.                   |
| ---------------------------------------------------------------------------------------------- | ------------------------------ |
| `WlanQueryInterface` (estado/radio)                                                            | 111888                         |
| `WlanDeleteProfile` (forget / limpeza)                                                         | 111900, 112063, 112302, 129637 |
| `WifiListJob{..., m_wifiInterface, ...}` → `WlanScan` + `WlanGetAvailableNetworkList` (thread) | 111943 / 111973–111976         |
| `WlanGetProfile` / `WlanSetProfile` (join)                                                     | 112250, 112271                 |
| `WlanConnect`                                                                                  | 112295                         |
| `WlanDisconnect`                                                                               | 128092                         |

**Conclusão:** trocar a origem de `m_wifiInterface` é suficiente para o bubble inteiro passar a operar em outro adaptador. Não é preciso refatorar as chamadas.

### 2.2 Notificações WLAN não filtram o adaptador

`WlanNotificationCallback` (~l. 71933) é registrado com `WLAN_NOTIFICATION_SOURCE_ACM` para **todos** os adaptadores. O callback descarta `data->InterfaceGuid`:

- `connection_complete` / `connection_attempt_fail` viram `WlanConnectionEvent` contendo apenas o código, o reason e o nome do profile.
- As demais notificações viram `WM_APP_WLAN` com o código.

Com mais de um adaptador, um evento da placa **não selecionada** pode encerrar o estado "connecting" (`OnWifiJoinEnded`) ou apagar um profile criado (`m_createdProfiles`) por engano. O evento precisa carregar o `InterfaceGuid`, para que o handler descarte o que não for do adaptador atual.

### 2.3 Cabo de rede: tudo somado num único estado

Em `ControlPanel` (~l. 73192):

```cpp
struct WiredState {
    bool present = false;
    bool connected = false;
    ULONG64 speed = 0;
} m_wired;
D2D1_RECT_F m_wiredRow{};
```

Preenchimento na atualização da view Wi-Fi (~l. 112773):

```cpp
if (!row.InterfaceAndOperStatusFlags.HardwareInterface ||
    row.InterfaceAndOperStatusFlags.FilterInterface ||
    row.Type != IF_TYPE_ETHERNET_CSMACD) continue;
m_wired.present = true;
if (row.OperStatus == IfOperStatusUp &&
    row.MediaConnectState == MediaConnectStateConnected) {
    m_wired.connected = true;
    m_wired.speed = std::max(m_wired.speed, row.ReceiveLinkSpeed);
}
```

- O filtro de adaptadores físicos **já está correto**: `HardwareInterface && !FilterInterface && IF_TYPE_ETHERNET_CSMACD` exclui as vNICs do Hyper-V, que também reportam `IfType` 6. Esse filtro deve ser reaproveitado.
- O problema é a agregação num único `m_wired`, com velocidade máxima, e num único `m_wiredRow`.
- Layout (~l. 113112): com `m_wired.present`, uma linha é reservada antes das redes.
- Desenho: `ControlPanel::DrawWifi()` (~l. 120286), com glifo `0xE839`, texto `Tr(L"Network cable", L"Cabo de rede")` + `· Connected · N Gbps` ou `· not connected`.

### 2.4 O que já funciona: ícone da pill / tray

A rotina de status de rede (~l. 147195–147275) já:

- percorre **todos** os adaptadores físicos (Ethernet, Wi-Fi, WWAN 243/244) via `GetIfTable2`;
- percorre **todos** os adaptadores WLAN e usa o que estiver `wlan_interface_state_connected` para mostrar SSID e sinal, com cache por `m_wifiReadInterface`.

Então o ícone da pill está correto e o problema está restrito ao **bubble do Control center**. Esse trecho também serve de referência de padrão dentro do próprio código.

### 2.5 Outras observações

- `Part::WifiRow` (~l. 119094, 128086) é o hit-test das linhas de rede. Uma linha de cabo clicável ou um seletor de adaptador exige um novo `Part` no enum do `ControlPanel`.
- Leitura de SSID/sinal: segundo comentário no código, em builds novos do Windows 11 cada `WlanQueryInterface(current_connection)` conta como uso de localização (ícone na tray), e por isso existe o throttling `kWifiReadSeconds`. Um seletor de adaptador não deve aumentar a frequência dessas leituras.
- Strings localizadas usam `Tr(L"en", L"pt-BR")` e tabelas `L"en\0" L"xx\0"` para cerca de 14 idiomas (~l. 17963+). Os nomes de adaptador vêm do sistema (`MIB_IF_ROW2.Description` / `Alias`, `WLAN_INTERFACE_INFO.strInterfaceDescription`) e não exigem tradução.

---

## 3. Restrição crítica: limite do compilador

O README do mod informa que **novas features estão congeladas desde a 3.2**: o arquivo atingiu o tamanho máximo que o compilador atual do Windhawk (32-bit) consegue compilar, então as versões novas trazem só correções até existir um compilador 64-bit. A 3.3 teve duas exceções.

Implicações para o SDD:

- **NFR principal: footprint mínimo.** Código novo deve ser pequeno, sem templates pesados nem novas dependências/headers. Sempre que possível, reaproveitar funções existentes (`GetIfTable2`, o loop de `WlanEnumInterfaces`, `DrawGlyph`, `GlassFill`, os formats já criados).
- **Validação:** o critério nº 1 de aceite é que o **fork compile no Windhawk 1.7.3**. Esse build só é possível na máquina Windows; não existe validação fora dela.
- **Estratégia incremental:** entregar o Wi-Fi primeiro (maior valor, pouco código) e só depois o cabo. Compilar a cada etapa.
- Se o limite estourar, plano B: manter o patch como diff anexado à issue para quando o compilador 64-bit sair.

---

## 4. Entrada sugerida para `/speckit.specify` (o quê / por quê)

> Feature: suporte a múltiplos adaptadores de rede no bubble Wi-Fi / network do Mac Island & Dock.

### Histórias de usuário

1. **Como** usuário com duas placas Wi-Fi (onboard + USB), **quero** ver e escolher qual placa o bubble usa, **para** conectar a redes pela placa que eu preferir.
2. **Como** usuário com dois adaptadores Ethernet (dock + onboard), **quero** ver uma linha por cabo, com nome, status e velocidade, **para** saber qual está ativo.
3. **Como** usuário com Hyper-V, WSL, VPN e Tailscale, **quero** que adaptadores virtuais **não** apareçam, **para** o bubble continuar limpo.
4. **Como** usuário com **um único** adaptador de cada tipo, **quero** que o bubble fique **idêntico** ao atual.

### Requisitos funcionais

- **FR-1:** Enumerar todos os adaptadores WLAN, não apenas `InterfaceInfo[0]`.
- **FR-2:** Seleção padrão do adaptador Wi-Fi: o que estiver conectado. Sem nenhum conectado, o último escolhido pelo usuário. Sem escolha anterior, o primeiro da lista.
- **FR-3:** Com 2 ou mais adaptadores Wi-Fi, mostrar o nome do adaptador ativo no bubble (por exemplo, no header ou numa linha seletora) e permitir alternar entre eles. A troca refaz o scan e a lista de redes daquele adaptador.
- **FR-4:** Todas as ações do bubble (scan, connect, disconnect, forget, join com senha) atuam no adaptador selecionado.
- **FR-5:** Eventos WLAN de um adaptador não selecionado não alteram o estado de join/connecting nem os profiles criados do adaptador selecionado.
- **FR-6:** Reavaliar a lista de adaptadores Wi-Fi em hot-plug (inserção/remoção USB) ou, no mínimo, a cada abertura do bubble.
- **FR-7:** Mostrar uma linha por adaptador Ethernet **físico**, com nome (alias ou descrição), status (conectado / desconectado) e velocidade.
- **FR-8:** Manter o filtro atual de adaptadores físicos (`HardwareInterface && !FilterInterface`). Virtuais nunca aparecem.
- **FR-9:** Com um único adaptador de cada tipo, o layout e os textos ficam iguais aos da 3.4.0 (texto "Network cable", sem seletor).

### Fora de escopo

- Habilitar ou desabilitar adaptadores (exige elevação).
- Mobile broadband (WWAN), Bluetooth PAN e adaptadores virtuais.
- Novas opções na página de settings. Se uma opção for necessária, ela vai para uma etapa futura.
- Mudanças no ícone da pill, que já trata múltiplos adaptadores.

### Critérios de aceite

- **AC-1:** O fork compila no Windhawk 1.7.3 (Windows 11 26H2).
- **AC-2:** Com AX201 + TP-Link USB, o bubble permite alternar e lista as redes de cada placa. Conectar pela USB funciona.
- **AC-3:** Remover a USB com o bubble aberto ou fechado não trava nem quebra o bubble, que volta para a AX201.
- **AC-4:** Com o dock Dell conectado e a Realtek desconectada, aparecem duas linhas de cabo com o status correto, e a do dock mostra 1 Gbps.
- **AC-5:** Nenhum vEthernet, Tailscale, VPN, Bridge ou Bluetooth PAN aparece.
- **AC-6:** Uma máquina com 1 Wi-Fi e 1 Ethernet tem comportamento visual idêntico à 3.4.0.
- **AC-7:** A conexão com senha errada na placa B não afeta o estado nem os profiles da placa A.

---

## 5. Contexto técnico para `/speckit.plan`

### Abordagem proposta

**Etapa 1: Wi-Fi (prioridade)**

- Novo estado em `ControlPanel`:
  ```cpp
  struct WifiAdapter { GUID guid; std::wstring name; bool connected; };
  std::vector<WifiAdapter> m_wifiAdapters;   // m_wifiInterface continua sendo o selecionado
  ```
- `RefreshWifiAdapters()`: chama `WlanEnumInterfaces`, preenche o vetor e aplica a regra FR-2 para definir `m_wifiInterface`. É chamado em `StartWifi()`, na abertura da view Wi-Fi e em `wlan_notification_acm_interface_arrival` / `_removal`.
- O `WlanNotificationCallback` passa `data->InterfaceGuid` (no `WlanConnectionEvent` e/ou via `lParam`) e o handler ignora eventos de outro GUID (FR-5).
- UI: com `m_wifiAdapters.size() > 1`, o texto do header passa a ser `Wi-Fi · <nome>` e um novo `Part::WifiAdapter` no header alterna para o próximo adaptador. Ao alternar: `m_networks.clear()`, `m_wifiScanAgain = true` e o fluxo atual de `UpdateWifi(scan)`.
- Persistência do último escolhido (opcional): `Wh_SetStringValue` com o GUID em texto.

**Etapa 2: cabos**

- `WiredState m_wired` → `std::vector<WiredState> m_wired` com `name` (`row.Alias`), `connected` e `speed`. `m_wiredRow` → `std::vector<D2D1_RECT_F>`.
- Layout: uma linha por item. Desenho: o loop atual de `DrawWifi`. Com um único item, manter o texto "Network cable" (FR-9). Com mais de um, usar o alias do adaptador.

### Pontos de atenção

- **Threading:** `WifiListJob` copia o GUID na criação. Se o usuário alternar durante um scan, a resposta antiga é descartada por `m_wifiListId`, comportamento que já existe. Validar.
- **Localização:** evitar `WlanQueryInterface(current_connection)` extra para descobrir qual adaptador está conectado. `WLAN_INTERFACE_INFO.isState` já informa isso sem custo.
- **Tamanho:** medir quanto o `.wh.cpp` cresce a cada etapa e compilar logo após cada uma.
- **Teste sem a USB:** cobrir o caminho de 1 adaptador (FR-9 / AC-6).

### Ambiente de desenvolvimento

- Criar o fork pelo botão **Fork** do Windhawk. O fork vira um mod local e **não recebe as atualizações do upstream**.
- Compilar e testar pelo editor do Windhawk (Compile / Exit editing mode). Os logs ficam na aba Logs do mod ou na página **Logs** do Island settings.
- Versionar o fork num repositório git próprio (base: `mac-island-dock.wh.cpp` v3.4.0 do upstream), com o Spec Kit na raiz.

### Entrega upstream

- Anexar o diff à issue aberta ou abrir um PR em `ramensoftware/windhawk-mods`, deixando a decisão ao autor por causa do congelamento de features.
- Manter o diff mínimo e isolado por etapa (Wi-Fi e cabos em commits separados), para o autor poder aceitar só uma parte.
