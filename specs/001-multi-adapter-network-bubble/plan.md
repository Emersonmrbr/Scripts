# Implementation Plan: Vários adaptadores de rede no bubble Wi-Fi / network (Mac Island & Dock)

**Branch**: `main` (decisão do usuário) | **Date**: 2026-11-28 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/001-multi-adapter-network-bubble/spec.md`

## Summary

O bubble Wi-Fi / network do Control center fixa a placa Wi-Fi em `InterfaceInfo[0]` e soma todos
os cabos num único estado. O plano troca a origem de `m_wifiInterface` por uma lista de placas
reavaliada (abertura do bubble e hot-plug), filtra os eventos WLAN pelo GUID da placa selecionada,
faz o header "Wi-Fi · <nome>" ciclar entre placas quando há mais de uma e, numa segunda etapa,
transforma `m_wired`/`m_wiredRow` em vetores com uma linha por cabo físico. Tudo com o menor
acréscimo de código possível, por causa do limite do compilador 32-bit do Windhawk.

## Technical Context

**Language/Version**: C++ do mod Windhawk (arquivo único `mod.wh.cpp`), compilado pelo
compilador embutido no Windhawk 1.7.3.

**Primary Dependencies**: Win32 Native WiFi (`wlanapi.h`: `WlanEnumInterfaces`,
`WlanRegisterNotification`, `WLAN_NOTIFICATION_DATA.InterfaceGuid`), IP Helper (`GetIfTable2`,
`MIB_IF_ROW2`), Direct2D/DirectWrite já usados pelo mod. Nenhuma dependência nova.

**Storage**: N/A (escolha da placa só em memória, por sessão; ver Clarifications).

**Testing**: manual no Windhawk (Compile / Exit editing mode, aba Logs), na máquina de referência,
seguindo [quickstart.md](quickstart.md). Não há teste automatizado possível fora do Windhawk.

**Target Platform**: Windows 11 26H2 (build 26300.10075), Windhawk 1.7.3.

**Project Type**: mod Windhawk (desktop, código injetado no Explorer).

**Performance Goals**: nenhuma leitura extra de `WlanQueryInterface(current_connection)`
(contada como uso de localização); o estado de conexão vem de `WLAN_INTERFACE_INFO.isState`.

**Constraints**: footprint mínimo (arquivo no limite do compilador 32-bit); sem templates pesados,
headers ou dependências novas; compilar ao fim de cada etapa; plano B = diff anexado à issue.

**Scale/Scope**: até ~4 adaptadores físicos (2 Wi-Fi + 2 Ethernet na máquina de referência); dois
commits isolados (Wi-Fi, cabos).

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Princípio | Status | Nota |
| --- | --- | --- |
| I. Organização por plataforma | ⚠️ Pendência | O fork fica em `src/windows/Windhawk/mac-island-doc/`; a pasta MUST ganhar `README.md` (tarefa no plano). |
| II. Sem duplicação | ✅ | Reaproveita o filtro de adaptador físico, o loop de `WlanEnumInterfaces` e o fluxo `UpdateWifi(scan)` existentes. |
| III. Linguagem nativa / versões | ✅ | C++ exigido pelo Windhawk; nenhuma dependência nova a fixar. |
| IV. Segredos fora do código | ✅ | Nenhum segredo envolvido (senhas Wi-Fi seguem o fluxo atual do WLAN). |
| V. Ambiente containerizado | ✅ N/A | Nenhum serviço novo. |
| VI. Host limpo | ✅ | Compilação e teste só no Windhawk, como a constituição exige para mods. |
| VII. Código en-US | ✅ | Identificadores e comentários novos em inglês; textos de UI via `Tr()`. |
| VIII. Documentação oficial | ✅ | Consultada (abaixo). |

**Documentação oficial consultada (Microsoft Learn, 2026-11-28)**:
- `WLAN_INTERFACE_INFO` (wlanapi.h): `InterfaceGuid`, `strInterfaceDescription`, `isState`.
- `WLAN_NOTIFICATION_ACM` / `WLAN_NOTIFICATION_CALLBACK`: notificações valem para todas as
  interfaces registradas; `NotificationCode` determina `pData`.
- `L2_NOTIFICATION_DATA` / `WLAN_NOTIFICATION_DATA`: campo `InterfaceGuid` identifica a placa.
- `WLAN_CONNECTION_NOTIFICATION_DATA`: dados de `connection_complete` / `attempt_fail`.
- `GetIfTable2` (netioapi.h, Iphlpapi): enumera interfaces lógicas e físicas; a tabela é liberada
  com `FreeMibTable`; acesso às linhas deve considerar padding.
- `MIB_IF_ROW2`: `InterfaceGuid` (casa com o GUID da placa WLAN), `Alias`, `Description`, `Type`
  (`IF_TYPE_ETHERNET_CSMACD` = 6, `IF_TYPE_IEEE80211` = 71) e
  `InterfaceAndOperStatusFlags.HardwareInterface` / `.FilterInterface` (filtro de físicos).

Gate pós-design: aprovado, com a pendência do README registrada como tarefa.

## Project Structure

### Documentation (this feature)

```text
specs/001-multi-adapter-network-bubble/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── ui-wifi-bubble.md
├── checklists/
│   └── requirements.md
└── tasks.md             # /speckit-tasks
```

### Source Code (repository root)

```text
src/windows/Windhawk/mac-island-doc/
├── mod.wh.cpp                                      # fork do mac-island-dock (base 3.4.0)
├── README.md                                       # novo (Princípio I)
├── baseline/                                       # capturas da 3.4.0 para SC-006 (T003)
├── patches/                                        # diffs por etapa para o upstream (T027)
├── Mac-island-dock-multi-adapter-discovery.md      # descoberta
└── Mac Island & Dock 2026-11-2x.txt                # notas/logs existentes
```

**Structure Decision**: mod de arquivo único; todas as mudanças ficam em `mod.wh.cpp`, nos
símbolos listados em [research.md](research.md). Nenhum arquivo de código novo.

## Complexity Tracking

Sem violações a justificar.
