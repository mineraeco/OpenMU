# MekkaMU

[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Site](https://img.shields.io/badge/site-mekkamu.online-orange.svg)](https://mekkamu.online)

**MekkaMU** é um servidor de MU Online Season 6 que se joga direto no navegador,
em [mekkamu.online](https://mekkamu.online). Este repositório é o código do
servidor do jogo: um fork do [OpenMU](https://github.com/MUnique/OpenMU) com as
regras, os eventos e os sistemas próprios do MekkaMU.

*MekkaMU is a browser-playable MU Online Season 6 server. This repository holds
its game server, a fork of [OpenMU](https://github.com/MUnique/OpenMU).*

## O servidor

- **Season 6 Episode 3**, com as sete classes e a árvore Master.
- **Jogar no navegador:** o cliente web
  ([OpenMu-Client-Babylon](https://github.com/mineraeco/OpenMu-Client-Babylon))
  roda em [mekkamu.online/game](https://mekkamu.online/game), no computador e
  no celular, sem instalar nada.
- **Experiência 100×** (Master 5×), com bônus de party por classes diferentes.
- **Resets** por comando (`/reset`, `/resetinfo`, `/resetmaster`, `/resetstats`),
  com pontos por faixa de reset e WCoin C por reset.
- **Planos VIP** (Bronze, Prata e Gold) com mais experiência, nível de reset
  menor, mais joias por tempo online e tempo diário de `/offlevel`.
- **MU Helper** no cliente e **upar offline** (`/offlevel`) no servidor.
- **Eventos** no horário de São Paulo: Blood Castle, Devil Square, Chaos Castle,
  Illusion Temple, Doppelganger, Kanturu, invasões e Castle Siege aos sábados,
  com inscrição de guild a partir de 10 membros.
- **Mercado** entre jogadores, loja de WCoin e rankings de personagens e de
  guilds por Combat Power (CP).

As notas de cada versão aparecem no jogo e no site.

## Sobre o OpenMU

O [OpenMU](https://github.com/MUnique/OpenMU) é um servidor de MU Online de
código aberto, escrito do zero em C# (.NET), sem usar fontes descompiladas dos
servidores originais. Ele suporta várias versões do jogo, com foco na Season 6
Episode 3, e foi feito para ser fácil de estender: as regras do jogo, os itens,
os mapas e os eventos ficam no banco de dados e se configuram por um painel
administrativo web, e os comportamentos podem ser trocados por plug-ins.

O MekkaMU acompanha o OpenMU e traz as correções do projeto original para cá.
Todo o crédito pelo servidor base é do time e dos contribuidores do OpenMU.

- Projeto original: [github.com/MUnique/OpenMU](https://github.com/MUnique/OpenMU)
- Documentação: [munique.net](https://munique.net)
- Discord do OpenMU: [discord.gg/2u5Agkd](https://discord.gg/2u5Agkd)

## Rodar a partir do código

O jeito de compilar e depurar é o mesmo do OpenMU: veja
[Run from source](docs-website/docs/getting-started/from-source.md) e a
[arquitetura](docs-website/docs/development/architecture.md). Para quem
contribui, as regras de código estão em
[`docs/CODING_RULES.md`](docs/CODING_RULES.md) e o ponto de partida está em
[`AGENTS.md`](AGENTS.md).

```bash
dotnet build src/MUnique.OpenMU.sln
dotnet test tests/MUnique.OpenMU.Tests --no-build
```

## Licença

Distribuído sob a [licença MIT](LICENSE), a mesma do OpenMU.
