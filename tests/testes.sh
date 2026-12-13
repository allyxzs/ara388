#!/bin/sh
# Testes de integração do ARA 388.
set -eu
cd "$(dirname "$0")/.."
falhas=0
total=0
conferir() {
    total=$((total + 1))
    if [ "$1" = "$2" ]; then
        :
    else
        falhas=$((falhas + 1))
        echo "FALHOU: $3 (esperado [$2], obtido [$1])"
    fi
}
contem() {
    total=$((total + 1))
    case "$1" in
        *"$2"*) : ;;
        *) falhas=$((falhas + 1)); echo "FALHOU: $3 não contém [$2]" ;;
    esac
}

conferir "$(./bin/ara388 --version)" "ARA 388 1.0.0" "versão"
demo=$(./bin/ara388 demo)
contem "$demo" "1125899906842624" "demo 2^50"
contem "$demo" "soluções encontradas: 6" "demo SAT soluções"
contem "$demo" "x = (0, 0, 1, 1, 1, 0)" "demo SAT primeira"
contem "$demo" "29ª atribuição testada" "demo SAT ordem"
contem "$demo" "examinando só 19 literais" "demo verificação"
contem "$demo" "maior clique: {0, 1, 2, 3}" "demo clique"
contem "$demo" "maior conjunto independente do complementar: {0, 1, 2, 3}" "demo redução"
contem "$demo" "k=32 máquinas: a linguagem diagonal discorda de 32" "demo hierarquia"
contem "$(./bin/ara388 sat)" "0 soluções em 8 atribuições" "sat unsat"
contem "$(./bin/ara388 clique)" "grafo complementar: 8 arestas" "clique complementar"
contem "$(./bin/ara388 crescimento 30)" "1073741824" "crescimento 30"
contem "$(./bin/ara388 reducoes)" "k=10 -> 8 cláusula(s), 7 variável(is)" "reduções"
contem "$(./bin/ara388 passos)" "busca binária = 11 passos" "passos binária"
contem "$(./bin/ara388 passos)" "4950 comparações" "passos bolha"
contem "$(./bin/ara388 classes)" "NP-completo" "classes"
contem "$(./bin/ara388 api resumo)" '"linguagem":"Chapel"' "api resumo"
contem "$(./bin/ara388 api sat)" '"solucoes":6' "api sat"
contem "$(./bin/ara388 api clique)" '"tamanho_clique":4' "api clique"
contem "$(./bin/ara388 api crescimento 30)" '"dois_elevado_n":1073741824' "api crescimento"
contem "$(./bin/ara388 pagina)" "labirinto" "página"
contem "$(./bin/ara388 ajuda)" "grafico" "ajuda"

# grafico.svg gerado pelo núcleo deve ser byte-idêntico ao versionado
./bin/ara388 grafico > /tmp/ara388-grafico-teste.svg
total=$((total + 1))
if ! cmp -s /tmp/ara388-grafico-teste.svg assets/grafico.svg; then
    falhas=$((falhas + 1)); echo "FALHOU: grafico.svg difere do gerado"
fi

# testes internos em Chapel (61 verificações)
./bin/ara388 testes > /tmp/ara388-testes-teste.txt
contem "$(cat /tmp/ara388-testes-teste.txt)" "61/61" "testes Chapel"

echo "Integração: $((total - falhas))/$total passaram"
[ "$falhas" -eq 0 ]
