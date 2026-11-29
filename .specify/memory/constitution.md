<!--
Sync Impact Report
- Versão: template → 1.0.0 (ratificação inicial)
- Princípios definidos: I. Organização por Plataforma; II. Sem Duplicação de Código;
  III. Linguagem Nativa por Plataforma, Versões Estáveis Mais Recentes; IV. Segredos Fora do
  Código; V. Ambiente Containerizado; VI. Host Limpo; VII. Código em Inglês (en-US);
  VIII. Documentação Oficial Primeiro
- Seções adicionadas: Restrições Técnicas; Fluxo de Desenvolvimento; Governance
- Seções removidas: nenhuma
- Templates: plan/spec/tasks leem a constituição em tempo de execução; nenhum alterado
- TODOs: atualizar Python 3.12 no .devcontainer/devcontainer.json (Princípio III)
-->

# scripts Constitution

Coleção de scripts curtos para Windows e Linux e de partes de projetos maiores, como mods do
Windhawk.

## Core Principles

### I. Organização por Plataforma

- O código MUST ficar em `src/<plataforma>/<área-ou-projeto>/` (ex.: `src/windows/Windhawk/<mod>/`,
  `src/debian/`, `src/nas-automation/`).
- Cada script MUST ser autocontido e ter um cabeçalho com propósito e uso.
- Projetos maiores (mods do Windhawk, `nas-automation`) MUST ter pasta própria e `README.md`.

**Justificativa**: encontrar um script pela plataforma é imediato, e cada script pode ser copiado
e executado isoladamente sem depender de documentação externa.

### II. Sem Duplicação de Código

- Lógica repetida em dois ou mais lugares MUST ser extraída para um ponto único compartilhado
  dentro da plataforma.
- Antes de criar código novo, o código existente MUST ser verificado para reutilização.
- Um script autocontido MAY embutir um trecho pequeno repetido somente quando depender de um
  arquivo compartilhado quebraria sua distribuição isolada, com a justificativa registrada no
  `plan.md`.

**Justificativa**: duplicação multiplica o custo de manutenção e gera divergência entre cópias.

### III. Linguagem Nativa por Plataforma, Versões Estáveis Mais Recentes

- Linguagens padrão: PowerShell 7 (7.6 LTS, versão atual segundo o Microsoft Learn) no Windows;
  Bash no Linux; C++ para mods do Windhawk (exigido pelo Windhawk).
- Outra linguagem (Python, Node etc.) MAY ser usada quando oferecer ganho significativo e
  demonstrável, justificada no `plan.md`; o código continua sujeito aos demais princípios.
- Dependências (imagens Docker, pacotes, features do dev container, requirements) MUST usar a
  versão estável mais recente e ser fixadas explicitamente (sem ranges flutuantes nem `latest`).
- Ao sair nova versão estável de um runtime, runtime e pacotes MUST ser migrados em lockstep.
- Não há exceções a este princípio.

**Justificativa**: a linguagem nativa evita dependências extras em cada máquina; versões atuais e
fixadas trazem correções de segurança e execuções reprodutíveis.

### IV. Segredos Fora do Código

- Segredos (senhas, tokens, chaves de API, certificados) MUST NOT aparecer hard-coded em scripts,
  configurações, Dockerfile, compose, logs ou commits.
- Configuração sensível MUST vir de um arquivo `.env`, que MUST estar no `.gitignore`.
- `.env.example` MUST ser versionado com valores placeholder e atualizado no mesmo commit que
  adicionar ou remover uma variável.

**Justificativa**: impede vazamento de credenciais e documenta o que cada ambiente precisa.

### V. Ambiente Containerizado

- O dev container (`.devcontainer/devcontainer.json`, seguindo a especificação oficial Dev
  Containers, com `Dockerfile` e `docker-compose.yml` na raiz) é o ambiente de ferramentas Linux.
- Serviços de que um projeto precise MUST ser containerizados, com imagem de versão fixada.

**Justificativa**: o mesmo ambiente de ferramentas é reproduzido em qualquer máquina.

### VI. Host Limpo

- O host possui apenas git, Docker, VS Code e PowerShell.
- Scripts PowerShell MAY ser executados e testados no host.
- Mods do Windhawk MUST ser compilados e testados no próprio Windhawk, que tem suporte a compilar e
  testar.
- Todo o resto (Bash, shellcheck, Python, Node, lint, testes) MUST rodar no dev container.
- Instruções e scripts MUST NOT pedir instalação de pacotes no host.
- Se o container não estiver acessível, a ação MUST ser interrompida e o usuário avisado; MUST NOT
  ser usado outro ambiente como alternativa nem um teste ser pulado sem decisão do usuário.

**Justificativa**: mantém o host previsível e garante que os testes rodem sempre no mesmo ambiente.

### VII. Código em Inglês (en-US)

- Identificadores, comentários, nomes de arquivos de código, chaves de configuração, variáveis de
  ambiente e mensagens de log MUST ser em inglês americano (en-US).
- Textos exibidos ao usuário seguem o idioma definido na especificação.
- Governança e especificações são escritas em pt-BR.

**Justificativa**: um único idioma no código evita nomes mistos e mantém consistência com as APIs.

### VIII. Documentação Oficial Primeiro

- Antes de qualquer ação, a documentação oficial atual MUST ser consultada via Context7 e/ou
  Microsoft Learn, ou no site oficial do fornecedor (inclusive a documentação do Windhawk).
- Nomes, versões, APIs e parâmetros MUST NOT ser presumidos de memória.
- Na dúvida, a pergunta MUST ser feita ao usuário antes de prosseguir.
- Se a consulta falhar, a ação MUST ser interrompida, o motivo informado ao usuário, e só MAY
  prosseguir depois que o usuário decidir como seguir.

**Justificativa**: evita APIs inexistentes ou desatualizadas e decisões tomadas por suposição.

## Restrições Técnicas

- Linguagens: PowerShell 7 (Windows), Bash (Linux), C++ (mods do Windhawk); outras só nas
  condições do Princípio III.
- Organização: `src/<plataforma>/<área-ou-projeto>/` (Princípio I).
- Ambiente: dev container para ferramentas Linux (Princípio V).
- Host: git, Docker, VS Code e PowerShell; mods testados no Windhawk (Princípio VI).
- Documentação: oficial antes de qualquer ação (Princípio VIII).
- Configuração: variáveis via `.env`; `.env.example` versionado (Princípio IV).
- Idioma do código: en-US (Princípio VII).
- Sem ORM nem banco de dados.

## Fluxo de Desenvolvimento

- Mudanças de escopo MUST seguir o Spec Kit, nesta ordem:
  1. `/speckit-specify` — gera `spec.md`;
  2. `/speckit-clarify` — resolve ambiguidades antes do plano;
  3. revisão do `spec.md` pelo usuário (gate);
  4. `/speckit-plan` — gera `plan.md` com Constitution Check e a documentação oficial consultada;
  5. `/speckit-checklist` — checklists de qualidade dos requisitos;
  6. revisão do `plan.md` pelo usuário (gate);
  7. `/speckit-tasks` — gera `tasks.md`;
  8. `/speckit-analyze` — achados CRITICAL MUST ser corrigidos antes de implementar;
  9. `/speckit-implement` — executa `tasks.md`;
  10. `/speckit-converge` — acrescenta ao `tasks.md` o que faltar; volta ao passo 9 até não haver
      trabalho pendente.
- Ao final do `/speckit-converge`, se a branch atual não for a `main`, o usuário MUST ser
  perguntado sobre o merge. Se sim: commit das alterações pendentes, push da branch, merge na
  `main` (com push) e exclusão da branch local e remota. Se não: a branch permanece como está.
- Antes de qualquer alteração em arquivos versionados, o usuário MUST ser perguntado se ela será
  feita na `main` ou em uma branch nova com nome sugerido (`feat/<assunto>`, `fix/<assunto>`,
  `docs/<assunto>`); a alteração MUST NOT começar antes da resposta.
- Nenhum passo MUST ser pulado sem decisão explícita do usuário registrada nos artefatos.
- Revisões de código MUST verificar: organização por plataforma e cabeçalho de uso, ausência de
  duplicação, linguagem fora do padrão justificada, versões fixadas e atualizadas, ausência de
  segredos, nada instalado no host além do permitido, mods testados no Windhawk e código en-US.

## Governance

- Esta constituição prevalece sobre quaisquer outras práticas do projeto.
- Emendas MUST ser feitas via `/speckit-constitution`, registrando motivo, versão e data.
- Versionamento semântico: MAJOR para remoção ou redefinição incompatível de princípios; MINOR
  para novo princípio/seção ou ampliação material; PATCH para esclarecimentos e redação.
- A conformidade é verificada em cada plano (Constitution Check) e em cada revisão de código.

**Version**: 1.0.0 | **Ratified**: 2026-11-28 | **Last Amended**: 2026-11-28
