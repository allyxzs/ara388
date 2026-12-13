// ARA 388 — Complexidade computacional em Chapel.
// Classes P e NP, reduções polinomiais, SAT/3-SAT, clique, contagem de
// passos e o teorema da hierarquia em casos finitos. Tudo é calculado
// aqui, em Chapel, por busca exaustiva honesta em instâncias pequenas:
// o ponto do agente é justamente medir quanto essa busca custa.

use Math;

// ---------- utilidades numéricas ----------

proc potencia(base: int, expoente: int): int {
  var r = 1;
  for i in 1..expoente do r *= base;
  return r;
}

proc fatorial(n: int): int {
  var r = 1;
  for i in 2..n do r *= i;
  return r;
}

// maior k com 2^k <= n (log2 inteiro, piso)
proc log2Piso(n: int): int {
  var k = 0;
  var p = 1;
  while p * 2 <= n { p *= 2; k += 1; }
  return k;
}

// passos da busca binária no pior caso para n elementos ordenados
proc passosBinaria(n: int): int {
  return log2Piso(n) + 1;
}

// comparações da ordenação por bolha (sem saída antecipada)
proc comparacoesBolha(n: int): int {
  return n * (n - 1) / 2;
}

// ---------- 3-SAT ----------
// Instância fixa: 6 variáveis (x1..x6), 12 cláusulas de 3 literais.
// Literal negativo = negação. Âncoras conferidas em Python:
// 6 atribuições satisfazem; a primeira na ordem binária é a 29ª testada,
// x = (0,0,1,1,1,0).

const NVAR = 6;
const NCLA = 12;
const CLAUSULAS: [1..36] int = [
   5, -1,  4,
   4,  1, -3,
   1, -2,  5,
  -4, -6, -1,
  -2,  4, -5,
   2,  5,  6,
   6, -1, -5,
  -2, -4,  6,
  -6, -2,  3,
  -1, -4, -2,
  -4, -2,  1,
   2, -5,  3
];

proc literalOk(lit: int, atribuicao: [] int): bool {
  const v = atribuicao[abs(lit)];
  return if lit > 0 then v == 1 else v == 0;
}

// Verifica um certificado contando os literais examinados até cada
// cláusula fechar. É o coração do NP: verificar custa O(cláusulas).
proc verificarSat(atribuicao: [] int, ref literaisExaminados: int): bool {
  literaisExaminados = 0;
  for c in 0..NCLA-1 {
    var clausulaOk = false;
    for j in 1..3 {
      literaisExaminados += 1;
      if literalOk(CLAUSULAS[c*3 + j], atribuicao) {
        clausulaOk = true;
        break;
      }
    }
    if !clausulaOk then return false;
  }
  return true;
}

proc atribuicaoDaMascara(mascara: int): [1..NVAR] int {
  var a: [1..NVAR] int;
  for i in 1..NVAR do a[i] = (mascara >> (i - 1)) & 1;
  return a;
}

// Busca exaustiva: devolve (nº de soluções, máscara da 1ª, testadas até ela)
proc buscarSat(): (int, int, int) {
  var solucoes = 0;
  var primeiraMascara = -1;
  var testadasAtePrimeira = 0;
  for mascara in 0..potencia(2, NVAR)-1 {
    const a = atribuicaoDaMascara(mascara);
    var examinados: int;
    if verificarSat(a, examinados) {
      solucoes += 1;
      if primeiraMascara < 0 {
        primeiraMascara = mascara;
        testadasAtePrimeira = mascara + 1;
      }
    }
  }
  return (solucoes, primeiraMascara, testadasAtePrimeira);
}

// Instância insatisfatível clássica: 3 variáveis, as 8 cláusulas com
// todas as combinações de sinais. Nenhuma atribuição escapa.
proc contarUnsat(): (int, int) {
  var solucoes = 0;
  var testadas = 0;
  for mascara in 0..7 {
    testadas += 1;
    var tudoOk = true;
    for sinais in 0..7 {
      var clausulaOk = false;
      for v in 1..3 {
        const positivo = ((sinais >> (v - 1)) & 1) == 1;
        const valor = (mascara >> (v - 1)) & 1;
        if (positivo && valor == 1) || (!positivo && valor == 0) {
          clausulaOk = true;
          break;
        }
      }
      if !clausulaOk { tudoOk = false; break; }
    }
    if tudoOk then solucoes += 1;
  }
  return (solucoes, testadas);
}

// ---------- clique e conjunto independente ----------
// Grafo fixo de 7 vértices (0..6) e 13 arestas. Âncoras em Python:
// maior clique = {0,1,2,3} (tamanho 4); no grafo complementar (8 arestas)
// o maior conjunto independente também é {0,1,2,3} — a redução
// CLIQUE <=p CONJUNTO INDEPENDENTE em ação.

const NVERT = 7;
const ARESTAS: [1..26] int = [
  0,1, 0,2, 0,3, 1,2, 1,3, 2,3, 3,4,
  4,5, 3,5, 5,6, 4,6, 2,4, 1,4
];

proc adjacencia(): [0..NVERT-1, 0..NVERT-1] bool {
  var adj: [0..NVERT-1, 0..NVERT-1] bool;
  for e in 0..12 {
    const u = ARESTAS[e*2 + 1];
    const v = ARESTAS[e*2 + 2];
    adj[u, v] = true;
    adj[v, u] = true;
  }
  return adj;
}

proc tamanhoMascara(mascara: int): int {
  var t = 0;
  for i in 0..NVERT-1 do if ((mascara >> i) & 1) == 1 then t += 1;
  return t;
}

proc adjacenciaComplementar(): [0..NVERT-1, 0..NVERT-1] bool {
  const adj = adjacencia();
  var comp: [0..NVERT-1, 0..NVERT-1] bool;
  for u in 0..NVERT-1 do
    for v in 0..NVERT-1 do
      comp[u, v] = u != v && !adj[u, v];
  return comp;
}

// Procura o maior clique (ehClique=true) ou o maior conjunto
// independente (ehClique=false), no grafo ou no complementar.
// Devolve (tamanho, máscara). A redução é: clique em G = conjunto
// independente no complementar de G.
proc maiorConjunto(ehClique: bool, complementar: bool = false): (int, int) {
  const adj = if complementar then adjacenciaComplementar() else adjacencia();
  var melhorTamanho = 0;
  var melhorMascara = 0;
  for mascara in 0..potencia(2, NVERT)-1 {
    var ok = true;
    for u in 0..NVERT-1 {
      if ((mascara >> u) & 1) == 0 then continue;
      for v in u+1..NVERT-1 {
        if ((mascara >> v) & 1) == 0 then continue;
        if ehClique && !adj[u, v] then ok = false;
        if !ehClique && adj[u, v] then ok = false;
      }
    }
    if ok && tamanhoMascara(mascara) > melhorTamanho {
      melhorTamanho = tamanhoMascara(mascara);
      melhorMascara = mascara;
    }
  }
  return (melhorTamanho, melhorMascara);
}

proc contarArestasComplementar(): int {
  const adj = adjacencia();
  var total = 0;
  for u in 0..NVERT-1 do
    for v in u+1..NVERT-1 do
      if !adj[u, v] then total += 1;
  return total;
}

// Verifica certificado de clique contando pares examinados: k(k-1)/2.
proc verificarClique(mascara: int, ref pares: int): bool {
  const adj = adjacencia();
  pares = 0;
  for u in 0..NVERT-1 {
    if ((mascara >> u) & 1) == 0 then continue;
    for v in u+1..NVERT-1 {
      if ((mascara >> v) & 1) == 0 then continue;
      pares += 1;
      if !adj[u, v] then return false;
    }
  }
  return true;
}

proc mascaraTexto(mascara: int): string {
  var s = "{";
  var primeiro = true;
  for i in 0..NVERT-1 {
    if ((mascara >> i) & 1) == 1 {
      if !primeiro then s += ", ";
      s += i:string;
      primeiro = false;
    }
  }
  return s + "}";
}

proc atribuicaoTexto(mascara: int): string {
  var s = "(";
  for i in 1..NVAR {
    if i > 1 then s += ", ";
    s += (((mascara >> (i - 1)) & 1):string);
  }
  return s + ")";
}

// ---------- reduções ----------
// SAT -> 3-SAT: uma cláusula com k > 3 literais vira k-2 cláusulas de
// 3 literais com k-3 variáveis novas (cadeia clássica de Cook–Levin).
proc clausulasAposReducao(k: int): int {
  return if k <= 3 then 1 else k - 2;
}
proc variaveisNovas(k: int): int {
  return if k <= 3 then 0 else k - 3;
}

// ---------- hierarquia em casos finitos ----------
// Diagonalização finita: enumere máquinas M0..M(k-1) onde Mi aceita a
// entrada i se o bit i dela for 0 (brinquedo determinístico). A linguagem
// diagonal D discorda de cada Mi na entrada i por construção — é o motor
// da prova de que mais tempo compra linguagens novas.
proc diagonalDiscorda(k: int): int {
  var discordancias = 0;
  for i in 0..k-1 {
    const miAceitaI = ((i >> i) & 1) == 0; // bit i da entrada i (i>=1 => 0)
    const dAceitaI = !miAceitaI;
    if dAceitaI != miAceitaI then discordancias += 1;
  }
  return discordancias;
}

// ---------- comandos ----------

proc comandoCrescimento(nMax: int) {
  writeln("Crescimento: polinomial contra exponencial");
  writeln("  n      n^2       n^3          2^n");
  for n in [5, 10, 20, 30, 40, 50] {
    if n > nMax then continue;
    writeln("  ", n, "    ", n*n, "    ", n*n*n, "    ", potencia(2, n));
  }
  writeln("Em n=50, 2^n já passa de um quatrilhão de passos; n^3 fica em 125000.");
  writeln("É essa muralha — não a velocidade do relógio — que separa P de NP.");
}

proc comandoSat() {
  const (solucoes, primeira, testadas) = buscarSat();
  writeln("3-SAT: 6 variáveis, 12 cláusulas, ", potencia(2, NVAR),
          " atribuições possíveis");
  writeln("  soluções encontradas: ", solucoes);
  writeln("  primeira solução: x = ", atribuicaoTexto(primeira),
          " (", testadas, "ª atribuição testada na ordem binária)");
  var examinados: int;
  const ok = verificarSat(atribuicaoDaMascara(primeira), examinados);
  writeln("  verificar esse certificado: ", if ok then "sim" else "não",
          ", examinando só ",
          examinados, " literais (no máximo ", NCLA * 3, ")");
  const (unsat, testadasUnsat) = contarUnsat();
  writeln("Instância insatisfatível (3 variáveis, 8 cláusulas de todos os sinais): ",
          unsat, " soluções em ", testadasUnsat, " atribuições testadas.");
  writeln("Buscar pode custar 2^n; verificar custa O(cláusulas). Isso é NP.");
}

proc comandoClique() {
  const (tamClique, mascClique) = maiorConjunto(true);
  const (tamIndep, mascIndep) = maiorConjunto(false, true);
  writeln("Grafo de ", NVERT, " vértices e 13 arestas; ",
          potencia(2, NVERT), " subconjuntos examinados por força bruta");
  writeln("  maior clique: ", mascaraTexto(mascClique),
          " (tamanho ", tamClique, ")");
  writeln("  grafo complementar: ", contarArestasComplementar(), " arestas");
  writeln("  maior conjunto independente do complementar: ",
          mascaraTexto(mascIndep), " (tamanho ", tamIndep, ")");
  var pares: int;
  const ok = verificarClique(mascClique, pares);
  writeln("  verificar o certificado da clique: ",
          if ok then "sim" else "não", ", com ", pares,
          " pares examinados (k(k-1)/2 para k=", tamClique, ")");
  writeln("Redução: clique em G é conjunto independente no complementar de G.");
}

proc comandoReducoes() {
  writeln("Reduções polinomiais (A <=p B: resolver B resolve A, com custo polinomial)");
  writeln("  SAT <=p 3-SAT: cláusula de k literais vira k-2 cláusulas de 3,");
  writeln("                 com k-3 variáveis novas. Exemplos:");
  for k in [1, 2, 3, 4, 5, 10] {
    writeln("    k=", k, " -> ", clausulasAposReducao(k),
            " cláusula(s), ", variaveisNovas(k), " variável(is) nova(s)");
  }
  writeln("  3-SAT <=p CLIQUE: um vértice por literal de cláusula, arestas entre");
  writeln("                    literais compatíveis de cláusulas distintas;");
  writeln("                    fórmula satisfatível <=> clique do tamanho nº de cláusulas.");
  writeln("                    Nossa instância: 12 cláusulas -> grafo de ",
          NCLA * 3, " vértices, clique alvo de tamanho ", NCLA, ".");
  writeln("  CLIQUE <=p CONJUNTO INDEPENDENTE: trocar o grafo pelo complementar");
  writeln("                    (13 arestas viram ", contarArestasComplementar(),
          " no nosso grafo de ", NVERT, " vértices).");
  writeln("Se um NP-completo caísse em P, todos cairiam: é a força da redução.");
}

proc comandoHierarquia() {
  writeln("Teorema da hierarquia do tempo (casos finitos)");
  writeln("  DTIME(n) está estritamente contido em DTIME(n^2), que está em");
  writeln("  DTIME(n^3), e assim por diante: mais tempo, mais linguagens.");
  writeln("  A prova é diagonalização. Brinquedo finito com k máquinas:");
  for k in [4, 8, 16, 32] {
    writeln("    k=", k, " máquinas: a linguagem diagonal discorda de ",
            diagonalDiscorda(k), " delas, cada uma na sua própria entrada");
  }
  writeln("  Orçamentos de passos para entrada de tamanho n:");
  for n in [10, 100, 1000] {
    writeln("    n=", n, ": n=", n, ", n^2=", n*n, ", n^3=", n*n*n,
            ", 2^n=", if n <= 10 then potencia(2, n):string else "astronômico");
  }
  writeln("Ou seja: a hierarquia é teorema; P contra NP continua em aberto");
  writeln("porque NP fala de verificação, não de um orçamento de busca maior.");
}

proc comandoPassos() {
  writeln("Contagem de passos (o relógio de verdade é o número de operações)");
  for n in [16, 256, 1024, 1048576] {
    writeln("  n=", n, ": busca linear no pior caso = ", n,
            " passos; busca binária = ", passosBinaria(n), " passos");
  }
  writeln("  ordenação por bolha com n=100: ", comparacoesBolha(100),
          " comparações = 100*99/2");
  writeln("  fatorial: 10! = ", fatorial(10), ", 20! = ", fatorial(20),
          " (permutar tudo é pior que 2^n)");
  const (solucoes, primeira, testadas) = buscarSat();
  var examinados: int;
  verificarSat(atribuicaoDaMascara(primeira), examinados);
  writeln("  3-SAT da casa: buscar achou a 1ª solução após ", testadas,
          " atribuições; verificar o certificado examina ", examinados,
          " literais");
}

proc comandoClasses() {
  writeln("O mapa das classes (o labirinto visto de cima)");
  writeln("  P          resolver em tempo polinomial (busca binária, caminhos mínimos)");
  writeln("  NP         verificar um certificado em tempo polinomial (3-SAT, clique)");
  writeln("  NP-completo  em NP e todo NP se reduz a ele (3-SAT, clique, caixeiro-viajante)");
  writeln("  coNP       o certificado é para o NÃO (tautologia, não-clique)");
  writeln("  PSPACE     espaço polinomial, tempo pode explodir (xadrez generalizado)");
  writeln("  EXPTIME    tempo exponencial determinístico");
  writeln("  Sabemos: P ⊆ NP ⊆ PSPACE ⊆ EXPTIME, e P ≠ EXPTIME (hierarquia).");
  writeln("  Não sabemos: P = NP? Um milhão de dólares do Instituto Clay espera.");
}

proc comandoDemo() {
  writeln("ARA 388 — Complexidade computacional");
  writeln("Slogan: O labirinto tem saída; achá-la é outra história");
  writeln("");
  comandoCrescimento(50);
  writeln("");
  comandoSat();
  writeln("");
  comandoClique();
  writeln("");
  comandoHierarquia();
}

// ---------- gráfico SVG ----------
// Barras em escala log2: altura de n^3 é 3*log2(n); a de 2^n é o próprio n.

proc comandoGrafico() {
  const largura = 820;
  const altura = 460;
  writeln("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"", largura,
          "\" height=\"", altura, "\" viewBox=\"0 0 ", largura, " ", altura, "\">");
  writeln("<rect width=\"820\" height=\"460\" fill=\"#e8dfc8\"/>");
  writeln("<text x=\"410\" y=\"36\" text-anchor=\"middle\" font-family=\"Georgia,serif\" font-size=\"22\" fill=\"#3d2b16\">n^3 contra 2^n (escala log2 dos passos)</text>");
  // sebes decorativas nas bordas, como o labirinto de jardim
  for i in 0..9 {
    writeln("<rect x=\"", i*82 + 6, "\" y=\"52\" width=\"70\" height=\"14\" fill=\"#2e5d33\"/>");
    writeln("<rect x=\"", i*82 + 6, "\" y=\"428\" width=\"70\" height=\"14\" fill=\"#2e5d33\"/>");
  }
  const ns = [10, 20, 30, 40, 50];
  for idx in 0..4 {
    const n = ns[idx];
    const xBase = 90 + idx * 140;
    const hPoli = (3.0 * log2(n:real) * 6.0):int;
    const hExpo = n * 6;
    writeln("<rect x=\"", xBase, "\" y=\"", 400 - hPoli,
            "\" width=\"44\" height=\"", hPoli, "\" fill=\"#7a9a4d\"/>");
    writeln("<rect x=\"", xBase + 50, "\" y=\"", 400 - hExpo,
            "\" width=\"44\" height=\"", hExpo, "\" fill=\"#8a5a2b\"/>");
    writeln("<text x=\"", xBase + 47, "\" y=\"420\" text-anchor=\"middle\" font-family=\"Georgia,serif\" font-size=\"15\" fill=\"#3d2b16\">n=", n, "</text>");
    writeln("<text x=\"", xBase + 22, "\" y=\"", 392 - hPoli,
            "\" text-anchor=\"middle\" font-family=\"Georgia,serif\" font-size=\"12\" fill=\"#2e5d33\">", n*n*n, "</text>");
    writeln("<text x=\"", xBase + 72, "\" y=\"", 392 - hExpo,
            "\" text-anchor=\"middle\" font-family=\"Georgia,serif\" font-size=\"12\" fill=\"#8a5a2b\">2^", n, "</text>");
  }
  writeln("<rect x=\"90\" y=\"76\" width=\"16\" height=\"16\" fill=\"#7a9a4d\"/>");
  writeln("<text x=\"112\" y=\"89\" font-family=\"Georgia,serif\" font-size=\"14\" fill=\"#3d2b16\">n^3 (polinomial)</text>");
  writeln("<rect x=\"290\" y=\"76\" width=\"16\" height=\"16\" fill=\"#8a5a2b\"/>");
  writeln("<text x=\"312\" y=\"89\" font-family=\"Georgia,serif\" font-size=\"14\" fill=\"#3d2b16\">2^n (exponencial)</text>");
  writeln("</svg>");
}

// ---------- página HTML ----------

proc comandoPagina() {
  const (solucoes, primeira, testadas) = buscarSat();
  const (tamClique, mascClique) = maiorConjunto(true);
  writeln("<!DOCTYPE html>");
  writeln("<html lang=\"pt-BR\"><head><meta charset=\"utf-8\">");
  writeln("<title>ARA 388 — Complexidade computacional</title>");
  writeln("<style>");
  writeln("body{margin:0;background:#e8dfc8;color:#3d2b16;font-family:Georgia,serif}");
  writeln(".labirinto{display:grid;grid-template-columns:repeat(12,1fr);gap:0;height:150px}");
  writeln(".sebe{background:#2e5d33}.sebe2{background:#3c7342}.caminho{background:#d9c9a3}");
  writeln(".placa{max-width:760px;margin:28px auto;background:#8a5a2b;color:#f7ecd2;");
  writeln("border:6px solid #6d4420;padding:26px 34px;text-align:center}");
  writeln(".placa h1{margin:0 0 6px;font-size:34px;letter-spacing:1px}");
  writeln(".cartao{max-width:760px;margin:18px auto;background:#f4ecd8;");
  writeln("border:2px solid #b39b6b;padding:20px 28px;line-height:1.55}");
  writeln("table{border-collapse:collapse;margin:10px auto}");
  writeln("td,th{border:1px solid #b39b6b;padding:5px 14px;text-align:right}");
  writeln("th{background:#2e5d33;color:#f4ecd8}");
  writeln("code{background:#e8dfc8;padding:1px 6px}");
  writeln("</style></head><body>");
  // labirinto de jardim visto de cima: sebes e caminhos de cascalho
  writeln("<div class=\"labirinto\">");
  const padrao = "SSSSCCSSSSSS" + "SCCCCSCSSSCC" + "SCSSSSCSCCCS" +
                 "SCCCSSSCCSSS" + "SSSCSCCCCSCS" + "CCCCSSSCSSSC";
  for i in 1..padrao.size {
    const c = padrao[i-1];
    if c == "S" {
      if i % 3 == 0 then writeln("<div class=\"sebe2\"></div>");
      else writeln("<div class=\"sebe\"></div>");
    } else {
      writeln("<div class=\"caminho\"></div>");
    }
  }
  writeln("</div>");
  writeln("<div class=\"placa\"><h1>ARA 388</h1>");
  writeln("<p>Complexidade computacional<br>");
  writeln("<em>O labirinto tem saída; achá-la é outra história</em></p></div>");
  writeln("<div class=\"cartao\">");
  writeln("<p>Verificar uma saída do labirinto é fácil; encontrá-la pode custar ",
          "uma eternidade. Essa diferença é o problema <strong>P contra NP</strong>.</p>");
  writeln("<table><tr><th>n</th><th>n^3</th><th>2^n</th></tr>");
  for n in [10, 20, 30, 40, 50] {
    writeln("<tr><td>", n, "</td><td>", n*n*n, "</td><td>",
            potencia(2, n), "</td></tr>");
  }
  writeln("</table>");
  writeln("<p>3-SAT da casa: ", solucoes, " soluções em 64 atribuições; a primeira, x = ",
          atribuicaoTexto(primeira), ", aparece na ", testadas, "ª testada.</p>");
  writeln("<p>Maior clique do grafo da casa: ", mascaraTexto(mascClique),
          " (tamanho ", tamClique, ") — e o mesmo conjunto é o maior conjunto ",
          "independente do grafo complementar.</p>");
  writeln("<p>Rotas da API: <code>/api/resumo</code>, <code>/api/sat</code>, ",
          "<code>/api/clique</code>, <code>/api/crescimento?n=30</code>, ",
          "<code>/api/passos</code>, <code>/api/hierarquia</code></p>");
  writeln("</div></body></html>");
}

// ---------- API JSON ----------

proc comandoApi(rota: string, n: int) {
  if rota == "resumo" {
    writeln("{\"agente\":\"ARA 388\",\"tema\":\"complexidade computacional\",",
            "\"linguagem\":\"Chapel\",\"slogan\":\"O labirinto tem saída; achá-la é outra história\"}");
  } else if rota == "sat" {
    const (solucoes, primeira, testadas) = buscarSat();
    var examinados: int;
    verificarSat(atribuicaoDaMascara(primeira), examinados);
    writeln("{\"variaveis\":", NVAR, ",\"clausulas\":", NCLA,
            ",\"atribuicoes\":", potencia(2, NVAR),
            ",\"solucoes\":", solucoes,
            ",\"primeira_solucao\":\"", atribuicaoTexto(primeira), "\"",
            ",\"testadas_ate_primeira\":", testadas,
            ",\"literais_para_verificar\":", examinados, "}");
  } else if rota == "clique" {
    const (tamClique, mascClique) = maiorConjunto(true);
    const (tamIndep, mascIndep) = maiorConjunto(false, true);
    writeln("{\"vertices\":", NVERT, ",\"arestas\":13",
            ",\"maior_clique\":\"", mascaraTexto(mascClique), "\"",
            ",\"tamanho_clique\":", tamClique,
            ",\"arestas_complementar\":", contarArestasComplementar(),
            ",\"maior_independente_complementar\":\"", mascaraTexto(mascIndep), "\"",
            ",\"tamanho_independente\":", tamIndep, "}");
  } else if rota == "crescimento" {
    writeln("{\"n\":", n, ",\"n2\":", n*n, ",\"n3\":", n*n*n,
            ",\"dois_elevado_n\":", potencia(2, n), "}");
  } else if rota == "passos" {
    writeln("{\"busca_linear_1024\":1024,\"busca_binaria_1024\":",
            passosBinaria(1024), ",\"bolha_100\":", comparacoesBolha(100),
            ",\"fatorial_10\":", fatorial(10), "}");
  } else if rota == "hierarquia" {
    writeln("{\"diagonal_k32\":", diagonalDiscorda(32),
            ",\"dtime\":\"DTIME(n) contido estrito em DTIME(n^2)\"}");
  } else {
    writeln("{\"erro\":\"rota desconhecida\"}");
  }
}

proc comandoAjuda() {
  writeln("ARA 388 — Complexidade computacional (Chapel)");
  writeln("Uso: ara388 <comando> [argumento]");
  writeln("  demo                 demonstração completa e determinística");
  writeln("  crescimento [n]      tabela n^2, n^3 contra 2^n");
  writeln("  sat                  3-SAT: busca exaustiva e verificação de certificado");
  writeln("  clique               maior clique e a redução ao complementar");
  writeln("  reducoes             SAT->3-SAT, 3-SAT->CLIQUE, CLIQUE->INDEPENDENTE");
  writeln("  hierarquia           teorema da hierarquia em casos finitos");
  writeln("  passos               contagem de passos de algoritmos clássicos");
  writeln("  classes              o mapa P, NP, NP-completo, PSPACE...");
  writeln("  grafico              SVG do crescimento (log2 dos passos)");
  writeln("  pagina               página HTML do labirinto de jardim");
  writeln("  api <rota> [n]       JSON: resumo, sat, clique, crescimento, passos, hierarquia");
  writeln("  testes               bateria interna de testes");
  writeln("  --version            versão");
  writeln("Web: python3 src/web.py 3880  (só 127.0.0.1)");
}

// ---------- testes internos ----------

var totalTestes = 0;
var falhasTestes = 0;

proc conferir(condicao: bool, nome: string) {
  totalTestes += 1;
  if !condicao {
    falhasTestes += 1;
    writeln("FALHOU: ", nome);
  }
}

proc comandoTestes() {
  // crescimento
  conferir(potencia(2, 10) == 1024, "2^10");
  conferir(potencia(2, 50) == 1125899906842624, "2^50");
  conferir(potencia(3, 0) == 1, "3^0");
  conferir(50*50*50 == 125000, "50^3");
  conferir(fatorial(10) == 3628800, "10!");
  conferir(fatorial(20) == 2432902008176640000, "20!");
  conferir(fatorial(0) == 1, "0!");
  conferir(log2Piso(1024) == 10, "log2 1024");
  conferir(log2Piso(1000) == 9, "log2 1000");
  conferir(log2Piso(1) == 0, "log2 1");
  conferir(passosBinaria(1024) == 11, "binaria 1024");
  conferir(passosBinaria(16) == 5, "binaria 16");
  conferir(passosBinaria(1048576) == 21, "binaria 2^20");
  conferir(comparacoesBolha(100) == 4950, "bolha 100");
  conferir(comparacoesBolha(2) == 1, "bolha 2");
  conferir(comparacoesBolha(1) == 0, "bolha 1");
  // exponencial vence polinomial a partir de certo n
  conferir(potencia(2, 10) > 10*10*10, "2^10 > 10^3");
  conferir(potencia(2, 30) == 1073741824, "2^30");
  conferir(potencia(2, 30) > 30*30*30 * 1000, "2^30 >> 30^3");

  // 3-SAT
  const (solucoes, primeira, testadas) = buscarSat();
  conferir(solucoes == 6, "3-SAT tem 6 solucoes");
  conferir(testadas == 29, "primeira solucao e a 29a testada");
  conferir(atribuicaoTexto(primeira) == "(0, 0, 1, 1, 1, 0)",
           "primeira solucao (0,0,1,1,1,0)");
  var examinados: int;
  conferir(verificarSat(atribuicaoDaMascara(primeira), examinados),
           "certificado da primeira solucao verifica");
  conferir(examinados <= NCLA * 3, "verificacao examina no maximo 36 literais");
  conferir(examinados > 0, "verificacao examina algum literal");
  var examinadosZero: int;
  conferir(!verificarSat(atribuicaoDaMascara(0), examinadosZero),
           "atribuicao toda zero nao satisfaz");
  // toda solução contada de fato verifica; nenhuma outra verifica
  var recontagem = 0;
  for mascara in 0..63 {
    var ex: int;
    if verificarSat(atribuicaoDaMascara(mascara), ex) then recontagem += 1;
  }
  conferir(recontagem == solucoes, "recontagem das solucoes confere");
  const (unsat, testadasUnsat) = contarUnsat();
  conferir(unsat == 0, "instancia unsat nao tem solucao");
  conferir(testadasUnsat == 8, "unsat testa as 8 atribuicoes");
  var aTeste: [1..6] int = [0, 0, 1, 0, 0, 0];
  conferir(literalOk(3, aTeste), "literal positivo verdadeiro");
  conferir(!literalOk(2, aTeste), "literal positivo falso");
  conferir(literalOk(-2, aTeste), "literal negado verdadeiro");
  conferir(!literalOk(-3, aTeste), "literal negado falso");

  // clique / independente
  const (tamClique, mascClique) = maiorConjunto(true);
  conferir(tamClique == 4, "maior clique tem tamanho 4");
  conferir(mascaraTexto(mascClique) == "{0, 1, 2, 3}", "maior clique {0,1,2,3}");
  const (tamIndep, mascIndep) = maiorConjunto(false, true);
  conferir(tamIndep == 4, "maior independente do complementar tem tamanho 4");
  conferir(mascIndep == mascClique, "reducao preserva o conjunto otimo");
  conferir(contarArestasComplementar() == 8, "complementar tem 8 arestas");
  conferir(13 + contarArestasComplementar() == NVERT*(NVERT-1)/2,
           "arestas + complementar = total de pares");
  var pares: int;
  conferir(verificarClique(mascClique, pares), "certificado de clique verifica");
  conferir(pares == 6, "verificar clique de 4 examina 6 pares");
  var paresRuins: int;
  conferir(!verificarClique(0b1111111, paresRuins),
           "conjunto todo nao e clique");
  conferir(tamanhoMascara(0) == 0, "mascara vazia");
  conferir(tamanhoMascara(0b1010101) == 4, "mascara alternada");
  conferir(mascaraTexto(0) == "{}", "mascara vazia texto");

  // reduções
  conferir(clausulasAposReducao(1) == 1, "reducao k=1");
  conferir(clausulasAposReducao(3) == 1, "reducao k=3");
  conferir(clausulasAposReducao(4) == 2, "reducao k=4");
  conferir(clausulasAposReducao(10) == 8, "reducao k=10");
  conferir(variaveisNovas(3) == 0, "variaveis novas k=3");
  conferir(variaveisNovas(4) == 1, "variaveis novas k=4");
  conferir(variaveisNovas(10) == 7, "variaveis novas k=10");
  conferir(NCLA * 3 == 36, "3-SAT->CLIQUE: 36 vertices");

  // hierarquia / diagonalização finita
  conferir(diagonalDiscorda(4) == 4, "diagonal discorda de 4");
  conferir(diagonalDiscorda(8) == 8, "diagonal discorda de 8");
  conferir(diagonalDiscorda(32) == 32, "diagonal discorda de 32");
  conferir(diagonalDiscorda(1) == 1, "diagonal discorda de 1");

  // relações entre orçamentos
  conferir(100*100 < 100*100*100, "n^2 < n^3 para n=100");
  conferir(passosBinaria(1048576) < 1048576 / 1000, "binaria << linear");
  conferir(fatorial(10) > potencia(2, 10), "10! > 2^10");
  conferir(comparacoesBolha(1000) == 499500, "bolha 1000");

  writeln("Testes Chapel: ", totalTestes - falhasTestes, "/", totalTestes,
          " passaram");
  if falhasTestes > 0 then exit(1);
}

// ---------- entrada ----------

proc main(args: [] string) {
  const comando = if args.size >= 2 then args[1] else "demo";
  select comando {
    when "--version" do writeln("ARA 388 1.0.0");
    when "demo" do comandoDemo();
    when "crescimento" {
      const n = if args.size >= 3 then args[2]:int else 50;
      comandoCrescimento(n);
    }
    when "sat" do comandoSat();
    when "clique" do comandoClique();
    when "reducoes" do comandoReducoes();
    when "hierarquia" do comandoHierarquia();
    when "passos" do comandoPassos();
    when "classes" do comandoClasses();
    when "grafico" do comandoGrafico();
    when "pagina" do comandoPagina();
    when "api" {
      const rota = if args.size >= 3 then args[2] else "resumo";
      const n = if args.size >= 4 then args[3]:int else 30;
      comandoApi(rota, n);
    }
    when "testes" do comandoTestes();
    when "ajuda" do comandoAjuda();
    otherwise {
      writeln("Comando desconhecido: ", comando);
      comandoAjuda();
      exit(2);
    }
  }
}
