# ARA 388 — Complexidade computacional em Chapel

![demo](assets/demo.gif)

![logo](assets/logo.svg)

**O labirinto tem saída; achá-la é outra história**

Um labirinto de jardim visto de cima: sebes verdes, caminhos de
cascalho e uma placa de madeira na entrada. Verificar um caminho que
alguém te entrega é fácil — basta seguir as instruções. Encontrar o
caminho sozinho, explorando cada bifurcação, pode custar uma
eternidade. Essa diferença entre *verificar* e *resolver* é o problema
**P contra NP**, e é o tema deste agente, com todo o núcleo matemático
escrito em **Chapel**, a linguagem de computação paralela da HPE
(herdeira do projeto Cray) — aqui usada em um único locale, sem
paralelismo, porque o assunto é justamente o custo da busca.

![print](assets/print.png)

![gráfico](assets/grafico.svg)

## Perguntas e respostas

| Pergunta | Resposta |
|---|---|
| Quantos passos custam n³ e 2ⁿ com n=50? | n³ = **125000**; 2⁵⁰ = **1125899906842624** |
| E com n=30? | n³ = **27000**; 2³⁰ = **1073741824** |
| A instância 3-SAT da casa (6 variáveis, 12 cláusulas) tem quantas soluções? | **6** em 64 atribuições |
| Qual é a primeira solução na ordem binária? | x = **(0, 0, 1, 1, 1, 0)**, a **29ª** atribuição testada |
| Quanto custa verificar esse certificado? | **19 literais** examinados (no máximo 36) |
| E a instância insatisfatível (3 variáveis, 8 cláusulas)? | **0 soluções** em 8 atribuições testadas |
| Maior clique do grafo da casa (7 vértices, 13 arestas)? | **{0, 1, 2, 3}**, tamanho 4, em 128 subconjuntos |
| Maior conjunto independente do grafo complementar (8 arestas)? | O mesmo **{0, 1, 2, 3}** — a redução CLIQUE ≤p INDEPENDENTE |
| Verificar o certificado da clique custa quanto? | **6 pares** = k(k−1)/2 para k=4 |
| Uma cláusula SAT de 10 literais vira quantas de 3-SAT? | **8 cláusulas**, com **7 variáveis novas** |
| Busca binária em 1024 elementos, pior caso? | **11 passos** (contra 1024 da linear) |
| Ordenação por bolha com n=100? | **4950 comparações** = 100·99/2 |
| Diagonalização finita com k=32 máquinas? | A linguagem diagonal discorda das **32** |
| P = NP? | **Em aberto** — um milhão de dólares do Instituto Clay espera |

## Como rodar

Requer o Chapel 2.5.0 (pacote `.deb` oficial para Ubuntu 24.04, em
[chapel-lang.org](https://chapel-lang.org/download.html)). O lançador
`bin/ara388` procura o compilador nesta ordem: `$CHPL`, uma extração
local do pacote em `~/chapel-ara388` (sem instalação global) e `chpl`
no PATH. Na primeira execução ele compila `src/ara388.chpl` para
`build/ara388-core` e depois só executa o binário.

Detalhe importante do pacote oficial: o runtime pré-compilado é o de
LLVM com RE2 embutido, então o lançador define `CHPL_LLVM=system` e
`CHPL_RE2=bundled` (respeitando valores já definidos no ambiente) e
`CHPL_HOME=/usr/share/chapel/2.5` quando ele existe.

```sh
chmod +x bin/ara388
./bin/ara388 --version
./bin/ara388 demo
./bin/ara388 sat
./bin/ara388 clique
make test
make serve   # http://127.0.0.1:3880
```

Saída real de `./bin/ara388 sat`:

```text
3-SAT: 6 variáveis, 12 cláusulas, 64 atribuições possíveis
  soluções encontradas: 6
  primeira solução: x = (0, 0, 1, 1, 1, 0) (29ª atribuição testada na ordem binária)
  verificar esse certificado: sim, examinando só 19 literais (no máximo 36)
Instância insatisfatível (3 variáveis, 8 cláusulas de todos os sinais): 0 soluções em 8 atribuições testadas.
Buscar pode custar 2^n; verificar custa O(cláusulas). Isso é NP.
```

Saída real de `./bin/ara388 clique`:

```text
Grafo de 7 vértices e 13 arestas; 128 subconjuntos examinados por força bruta
  maior clique: {0, 1, 2, 3} (tamanho 4)
  grafo complementar: 8 arestas
  maior conjunto independente do complementar: {0, 1, 2, 3} (tamanho 4)
  verificar o certificado da clique: sim, com 6 pares examinados (k(k-1)/2 para k=4)
Redução: clique em G é conjunto independente no complementar de G.
```

## Comandos

| Comando | O que faz |
|---|---|
| `demo` | demonstração completa e determinística |
| `crescimento [n]` | tabela n², n³ contra 2ⁿ |
| `sat` | 3-SAT por busca exaustiva + verificação de certificado |
| `clique` | maior clique e a redução ao grafo complementar |
| `reducoes` | SAT→3-SAT, 3-SAT→CLIQUE, CLIQUE→CONJUNTO INDEPENDENTE |
| `hierarquia` | teorema da hierarquia do tempo em casos finitos |
| `passos` | contagem de passos: busca linear/binária, bolha, fatorial |
| `classes` | o mapa P, NP, NP-completo, coNP, PSPACE, EXPTIME |
| `grafico` | SVG do crescimento em escala log₂ (byte-idêntico ao versionado) |
| `pagina` | página HTML do labirinto de jardim |
| `api <rota> [n]` | JSON: `resumo`, `sat`, `clique`, `crescimento`, `passos`, `hierarquia` |
| `testes` | bateria interna em Chapel (61 verificações) |
| `ajuda` | lista de comandos |
| `--version` | `ARA 388 1.0.0` |

## Web e API

```sh
python3 src/web.py 3880
```

O despachante `src/web.py` é só isso — um despachante: ele escuta
**apenas em 127.0.0.1:3880** e repassa cada rota para o executável
Chapel, porque o programa Chapel de linha de comando não expõe um
servidor HTTP. Toda a matemática continua no núcleo Chapel.

- `GET /` — página do labirinto (HTML gerado pelo núcleo)
- `GET /api/resumo`, `/api/sat`, `/api/clique`, `/api/passos`,
  `/api/hierarquia` — JSON do núcleo
- `GET /api/crescimento?n=30` — JSON com n², n³ e 2ⁿ (`n` de 1 a 60;
  fora disso, **400**)
- rota desconhecida → **404**; método diferente de GET → **405**

Exemplo real de `GET /api/sat`:

```json
{"variaveis":6,"clausulas":12,"atribuicoes":64,"solucoes":6,"primeira_solucao":"(0, 0, 1, 1, 1, 0)","testadas_ate_primeira":29,"literais_para_verificar":19}
```

## Testes

```sh
make test        # integração (24 verificações) + testes Chapel (61)
./bin/ara388 testes
```

Os valores-âncora (6 soluções do 3-SAT, primeira na 29ª atribuição,
clique {0,1,2,3}, complementar com 8 arestas, tabela 2ⁿ contra n³)
foram conferidos de forma independente em Python antes de entrar no
núcleo. O `assets/grafico.svg` versionado é byte-idêntico ao gerado
por `./bin/ara388 grafico` (com newline final), e o CI confere isso
com `git diff --exit-code`.

## Estrutura

```text
src/ara388.chpl   núcleo Chapel: SAT, clique, reduções, hierarquia, SVG, HTML, JSON
src/web.py        despachante HTTP mínimo (só 127.0.0.1:3880)
bin/ara388        lançador: compila o núcleo na 1ª execução e executa
tests/testes.sh   integração
tools/make_gifs.py  gera demo.gif e print.png (PIL, 820×460)
assets/           logo.svg, grafico.svg, demo.gif, print.png
```

## Ressalvas honestas

- As instâncias são pequenas de propósito: a busca é exaustiva de
  verdade (2⁶ atribuições, 2⁷ subconjuntos) para o custo ser medido,
  não estimado. Nada aqui é um resolvedor SAT competitivo — DPLL/CDCL
  e heurísticas ficam fora do escopo.
- A "diagonalização finita" é um brinquedo determinístico que mostra o
  motor da prova do teorema da hierarquia; a prova de verdade fala de
  máquinas de Turing e de orçamentos assintóticos, não de k máquinas.
- Contagem de passos é um modelo: constantes, cache e paralelismo
  (a especialidade do Chapel!) mudam o relógio, não a classe.
- A compilação do núcleo com o `chpl` do pacote oficial pode levar
  alguns minutos na primeira execução; depois o binário em `build/`
  é reutilizado.
- P contra NP continua em aberto. Se um dia cair, este README vai
  precisar de uma placa nova.

## Licença

MIT — veja [LICENSE](LICENSE).
