# Quickstart: validação no Windhawk

## Pré-requisitos

- Máquina de referência: Windows 11 26H2, Windhawk 1.7.3, AX201 onboard + TP-Link USB, dock Dell
  e Realtek onboard.
- Fork local do Mac Island & Dock com o conteúdo de `src/windows/Windhawk/mac-island-doc/mod.wh.cpp`.

## Compilar (cada etapa)

1. Windhawk → mod → editar → colar o `mod.wh.cpp` → **Compile**.
2. Esperado: compila sem erro (SC-001). Se falhar por tamanho, guardar o diff (plano B).
3. Exit editing mode; acompanhar a aba Logs.

## Etapa 1: Wi-Fi

1. Com as duas placas, abrir o bubble → header `Wi-Fi · <nome>` (contrato
   [ui-wifi-bubble.md](contracts/ui-wifi-bubble.md)).
2. Clicar no header → outra placa, lista de redes refeita; clicar de novo → volta (ciclo).
3. Conectar pela TP-Link → conecta, 3 de 3 tentativas (SC-002).
4. Trocar de placa durante um scan → nenhuma lista misturada.
5. Escolher a TP-Link, deixar a AX201 conectar sozinha → header continua na TP-Link.
6. Remover a USB 3 vezes com o bubble aberto e 3 fechado → sem travar, volta para a AX201 (SC-003).
7. Senha errada na placa B → estado e profiles da A inalterados (SC-007).
8. Reiniciar o Windhawk → a escolha anterior não é lembrada.
9. Durante os cenários 1–8, observar o ícone de uso de localização na bandeja: ele não aparece
   mais vezes do que na 3.4.0 com o mesmo uso (FR-010).
10a. Com a TP-Link selecionada, começar uma conexão com senha e remover a USB → o bubble sai de
    "conectando", volta para a AX201 e não sobra profile temporário na TP-Link.
10b. Desligar o Wi-Fi pelo switch do bubble → as duas placas desligam, "Wi-Fi desligado"; o header ainda troca de placa.
10c. Aba Logs → uma linha ao refazer a lista e uma ao trocar de placa (FR-012).
10. Sem a USB e com a AX201 desativada em Configurações → bubble como na 3.4.0 sem Wi-Fi
    (Edge Case "nenhuma placa Wi-Fi").

## Etapa 2: cabos

1. Dock conectado, Realtek desconectada → duas linhas, dock com 1 Gbps (SC-004).
2. Conferir que nenhum dos 10 adaptadores virtuais aparece (SC-005).

## Regressão

- Sem a USB e com só um cabo: bubble idêntico à 3.4.0 (SC-006); comparar com captura de tela da
  3.4.0.

## Resultados (2026-11-29)

- Etapa 1: cenários 1–10c ok (T017).
- Etapa 2: cenários 1–2 ok; só aparecem 2 placas Wi-Fi e 3 cabos físicos, nenhum adaptador virtual (T024, SC-005).
- Regressão (T018/T025): aceita pelo dono com só o cabo onboard ligado; sem a TP-Link o título é só "Wi-Fi", como na 3.4.0; o dock e o adaptador Apple seguem presentes (sem link), então a tela não é idêntica à da 3.4.0 (`baseline/3.4.0-wifi-one-cable.png` x `baseline/fork-onboard-cable.png`). A linha única "Network cable" (FR-009, um só adaptador Ethernet) não foi vista na tela.
