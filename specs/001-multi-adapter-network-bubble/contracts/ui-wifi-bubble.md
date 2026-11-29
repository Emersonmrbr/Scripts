# UI Contract: bubble Wi-Fi / network

## Header

| Placas Wi-Fi | Texto | Clique |
| --- | --- | --- |
| 0 ou 1 | igual à 3.4.0 | igual à 3.4.0 |
| ≥ 2 | `Wi-Fi · <alias>` (descrição se vazio; "…" se não couber) | seleciona a próxima placa, em ciclo; refaz o scan |

## Linhas de cabo

| Adaptadores Ethernet físicos | Linhas |
| --- | --- |
| 0 | nenhuma |
| 1 | uma linha `Network cable` / `Cabo de rede` + `· Connected · N Gbps` ou `· not connected` (igual à 3.4.0) |
| ≥ 2 | uma linha por adaptador: `<Alias>` + mesmo sufixo de status/velocidade |

## Nunca exibidos

vEthernet (Hyper-V/WSL), Tailscale, VPN, Network Bridge, Bluetooth PAN, WWAN.

## Ações

Scan, conectar, desconectar, esquecer e entrar com senha atuam sempre na placa do header; o
liga/desliga Wi-Fi continua global (todas as placas), como na 3.4.0. Trocar de placa durante uma conexão não a cancela; o bubble só deixa de mostrar
"conectando". Linhas de cabo mudam na próxima atualização da view.
