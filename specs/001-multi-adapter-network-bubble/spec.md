# Feature Specification: Vários adaptadores de rede no bubble Wi-Fi / network (Mac Island & Dock)

**Feature Branch**: `main` (decisão do usuário: alteração direta na `main`)

**Created**: 2026-11-28

**Status**: Draft

**Input**: User description: "de acordo com @src/windows/Windhawk/mac-island-doc/Mac-island-dock-multi-adapter-discovery.md"

## Clarifications

### Session 2026-11-28

- Q: A placa Wi-Fi escolhida manualmente deve ser lembrada após reiniciar o Windhawk ou o PC? → A: Não; a escolha vale só durante a sessão.
- Q: Com o bubble aberto e a placa A escolhida, se a placa B conectar em segundo plano, o bubble troca sozinho? → A: Não; a escolha manual prevalece enquanto houver uma na sessão.
- Q: Como o usuário alterna entre as placas Wi-Fi? → A: Clique no header "Wi-Fi · <nome da placa>" passa para a próxima placa, em ciclo.
- Q: Com duas placas, o botão liga/desliga Wi-Fi atua em qual? → A: ~~Só na placa selecionada.~~ Revisto na implementação (2026-11-28): continua global, em todas as placas, como na 3.4.0, porque o código liga/desliga todos os rádios Wi-Fi juntos e o tile principal compartilha o estado; fazer por placa exigiria mais código no limite do compilador.
- Q: Trocar de placa durante uma conexão em andamento na placa antiga faz o quê? → A: A conexão segue em segundo plano; o bubble deixa de mostrar "conectando"; o profile temporário ainda é removido se ela falhar.
- Q: Que nome aparece para placas e cabos, e se não couber? → A: Alias do Windows (descrição se o alias estiver vazio), cortado com "…".
- Q: As linhas de cabo se atualizam na hora ao plugar/desplugar com o bubble aberto? → A: Não; na próxima atualização da view, como na 3.4.0.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Escolher a placa Wi-Fi usada pelo bubble (Priority: P1)

Um usuário com duas placas Wi-Fi (onboard + USB) abre o bubble Wi-Fi / network do Control center, vê
qual placa está em uso, alterna para a outra e conecta a uma rede por ela.

**Why this priority**: hoje a segunda placa fica invisível; não há como ver as redes dela nem
conectar por ela. É o maior valor da feature, e o que exige menos código.

**Independent Test**: com a placa onboard e um dongle USB, abrir o bubble, alternar de placa, ver a
lista de redes da placa escolhida e conectar pela USB.

**Acceptance Scenarios**:

1. **Given** duas placas Wi-Fi presentes, **When** o usuário abre o bubble, **Then** o nome da placa
   em uso aparece e existe um controle para alternar.
2. **Given** a placa A em uso, **When** o usuário alterna para a B, **Then** a lista de redes é
   refeita com as redes vistas pela B.
3. **Given** a placa B em uso, **When** o usuário conecta, desconecta, esquece uma rede ou entra
   com senha, **Then** a ação acontece na placa B.
4. **Given** a placa B escolhida pelo usuário nesta sessão, **When** a placa A conecta em segundo
   plano ou o bubble é reaberto, **Then** a placa B continua selecionada.
5. **Given** duas placas, **When** o usuário clica no header "Wi-Fi · <nome>", **Then** a próxima
   placa é selecionada, em ciclo.

---

### User Story 2 - Uma linha por cabo de rede (Priority: P2)

Um usuário com dois adaptadores Ethernet (dock + onboard) vê uma linha por cabo, com nome, status e
velocidade.

**Why this priority**: hoje tudo aparece somado numa linha "Network cable", sem dizer qual cabo
está ativo.

**Independent Test**: com o dock conectado e a porta onboard desconectada, abrir o bubble e conferir
duas linhas com o status correto e a velocidade do dock.

**Acceptance Scenarios**:

1. **Given** dois adaptadores Ethernet físicos, um conectado a 1 Gbps e outro desconectado,
   **When** o bubble abre, **Then** aparecem duas linhas com o nome de cada um, o status e, na
   conectada, a velocidade de 1 Gbps.

---

### User Story 3 - Adaptadores virtuais continuam ocultos (Priority: P2)

Um usuário com Hyper-V, WSL, VPN e Tailscale continua vendo só os adaptadores físicos.

**Why this priority**: listar adaptadores sem filtro poluiria o bubble com até dez itens virtuais.

**Independent Test**: na máquina de referência (14 adaptadores, 4 físicos), conferir que o bubble
mostra só os 4 físicos.

**Acceptance Scenarios**:

1. **Given** adaptadores vEthernet, Tailscale, VPN, Network Bridge e Bluetooth PAN, **When** o
   bubble abre, **Then** nenhum deles aparece.

---

### User Story 4 - Máquina com um adaptador de cada tipo fica igual (Priority: P1)

Um usuário com só uma placa Wi-Fi e um cabo não percebe nenhuma diferença em relação à 3.4.0.

**Why this priority**: é o caso da maioria dos usuários, e uma regressão visual atingiria todos.

**Independent Test**: em máquina com 1 Wi-Fi e 1 Ethernet, comparar o bubble com a 3.4.0.

**Acceptance Scenarios**:

1. **Given** uma placa Wi-Fi e um cabo, **When** o bubble abre, **Then** layout e textos são
   idênticos aos da 3.4.0 (texto "Network cable", sem seletor de placa).

---

### Edge Cases

- A placa USB é removida com o bubble aberto ou fechado: o bubble não trava e volta para a placa
  restante.
- Uma placa é inserida com o bubble fechado: ela aparece na próxima abertura.
- Senha errada na placa B: o estado de conexão e os profiles criados pela placa A não mudam.
- O usuário alterna de placa durante um scan: o resultado do scan anterior é descartado.
- O usuário alterna de placa durante uma conexão: ela segue em segundo plano (FR-005a).
- A placa selecionada é removida durante uma conexão com senha: o bubble sai do estado
  "conectando", volta à regra padrão de seleção (FR-002) e o profile temporário criado para a
  conexão é descartado.
- Cabo plugado/desplugado com o bubble aberto: aparece na próxima atualização da view.
- A placa escolhida por último não existe mais: vale a regra de seleção padrão.
- Nenhuma placa Wi-Fi presente: o bubble se comporta como na 3.4.0 sem Wi-Fi.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: O bubble MUST considerar todas as placas Wi-Fi presentes, não apenas a primeira
  enumerada.
- **FR-002**: Seleção da placa Wi-Fi: se o usuário escolheu uma placa nesta sessão e ela ainda
  existe, ela MUST continuar selecionada, mesmo que outra placa conecte. Sem escolha válida na
  sessão: a conectada (se mais de uma, a primeira conectada na ordem da lista); se nenhuma, a
  primeira da lista. A escolha MUST NOT ser gravada; ao
  reiniciar o Windhawk ela se perde.
- **FR-003**: Com duas ou mais placas Wi-Fi, o header do bubble MUST mostrar "Wi-Fi · <nome da
  placa>", e cada clique nele MUST selecionar a próxima placa, em ciclo; a troca refaz o scan e a
  lista de redes da placa escolhida. Com uma placa, o header fica como na 3.4.0.
- **FR-004**: Scan, conectar, desconectar, esquecer e entrar com senha MUST atuar só na placa
  selecionada. O botão liga/desliga Wi-Fi continua como na 3.4.0, atuando em todas as placas.
- **FR-005**: Eventos de uma placa não selecionada (fim de conexão, fim de scan, desconexão) MUST
  NOT alterar o estado de conexão em andamento, a lista de redes nem os profiles da placa
  selecionada. A limpeza de um profile temporário MUST ser feita na placa que gerou o evento.
- **FR-005a**: Trocar de placa durante uma conexão em andamento MUST NOT cancelar essa conexão; o
  bubble deixa de mostrar "conectando" para ela, e o profile temporário é removido se ela falhar.
- **FR-006**: A lista de placas Wi-Fi MUST ser reavaliada na inserção e na remoção de uma placa, e
  no mínimo a cada abertura do bubble.
- **FR-007**: O bubble MUST mostrar uma linha por adaptador Ethernet físico, com nome, status
  (conectado / desconectado) e velocidade quando conectado. As linhas são atualizadas junto com a
  view (abertura, scans, eventos Wi-Fi), como na 3.4.0, sem reação imediata a plugar/desplugar.
- **FR-007a**: O nome exibido de placas e cabos MUST ser o alias do Windows (ex.: "Wi-FiTpLink",
  "EthernetDockDell"), ou a descrição do adaptador se o alias estiver vazio; se não couber, MUST
  ser cortado com "…".
- **FR-007b**: Placas no ciclo e linhas de cabo MUST seguir a ordem em que o sistema as enumera.
  Como o alias do Windows é único por adaptador, não há regra extra para nomes iguais.
- **FR-007c**: A velocidade MUST usar o formato da 3.4.0: `N Gbps` a partir de 1000 Mbps, `N Mbps`
  abaixo, com casas decimais só quando houver (ex.: `2.5 Gbps`, `100 Mbps`).
- **FR-003a**: Com duas ou mais placas, o header "Wi-Fi · <nome>" MUST ter o mesmo realce de hover
  das linhas de rede do bubble, indicando que é clicável.
- **FR-004a**: O estado "Wi-Fi desligado" segue o rádio Wi-Fi global, como na 3.4.0; com ele
  desligado, o header continua permitindo trocar de placa.
- **FR-008**: Adaptadores virtuais (vEthernet, VPN, Tailscale, Network Bridge, Bluetooth PAN) MUST
  NOT aparecer; o critério de adaptador físico atual é mantido.
- **FR-009**: Com um único adaptador de cada tipo, layout e textos MUST ser iguais aos da 3.4.0.
- **FR-010**: A feature MUST NOT aumentar a frequência das leituras de rede conectada que o Windows
  conta como uso de localização.
- **FR-011**: A entrega MUST ser feita em duas etapas independentes (Wi-Fi primeiro, cabos depois),
  cada uma compilável e aceitável sozinha. O tamanho do arquivo MUST ser medido e registrado a cada
  etapa; não há orçamento fixo, porque compilar no Windhawk (SC-001) é o critério de aceite.
- **FR-012**: O mod MUST registrar uma linha de log (aba Logs) ao refazer a lista de placas (com a
  quantidade e a selecionada) e ao trocar de placa pelo header.

### Key Entities

- **Placa Wi-Fi**: identificador, nome exibido (alias; descrição se vazio), se está conectada.
- **Adaptador Ethernet físico**: nome exibido (alias; descrição se vazio), status, velocidade.
- **Escolha do usuário**: a última placa Wi-Fi selecionada manualmente; vale só durante a sessão.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: O fork compila no Windhawk 1.7.3 no Windows 11 26H2, ao fim de cada etapa.
- **SC-002**: Com AX201 + TP-Link USB, o usuário alterna de placa, vê as redes de cada uma e conecta
  pela USB em 3 de 3 tentativas.
- **SC-003**: Remover a USB, 3 vezes com o bubble aberto e 3 com ele fechado, não causa
  travamento nem erro em nenhuma tentativa, e o bubble passa a usar a AX201.
- **SC-004**: Com o dock Dell conectado e a Realtek desconectada, aparecem exatamente duas linhas de
  cabo com status correto, e a do dock mostra 1 Gbps.
- **SC-005**: Na máquina de referência, 0 dos 10 adaptadores virtuais aparece no bubble.
- **SC-006**: Em máquina com 1 Wi-Fi e 1 Ethernet, nenhuma diferença visual em relação à 3.4.0.
- **SC-007**: Uma conexão com senha errada na placa B deixa estado e profiles da placa A
  inalterados.

## Assumptions

- Base: Mac Island & Dock 3.4.0 (`mac-island-dock.wh.cpp` do upstream), versionado como fork local
  em `src/windows/Windhawk/mac-island-doc/`; o fork não recebe atualizações do upstream.
- Novas features estão congeladas no upstream por limite de tamanho do compilador 32-bit; por isso
  o código novo tem de ser mínimo. Se o limite estourar, o patch fica como diff anexado à issue
  upstream até existir compilador 64-bit.
- Compilação e testes só são possíveis no Windhawk, na máquina Windows de referência.
- O ícone da pill/tray já trata vários adaptadores e não muda. A diferença é intencional: a pill
  mostra a placa conectada, e o bubble mostra a placa escolhida para operar (FR-002).
- Reaplicar o patch numa versão nova do upstream está fora de escopo; os diffs por etapa em
  `patches/` servem de base para isso.
- Fora de escopo: habilitar/desabilitar adaptadores, WWAN, Bluetooth PAN, adaptadores virtuais,
  novas opções na página de settings e mudanças no ícone da pill.
- Nomes de adaptador (alias/descrição) vêm do sistema e não são traduzidos; textos novos seguem o padrão de
  localização existente do mod.
- A entrega upstream (diff na issue ou PR em `ramensoftware/windhawk-mods`) fica a critério do
  autor do mod, com Wi-Fi e cabos em commits separados.
