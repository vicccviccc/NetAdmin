#!/bin/sh
# Testes automatizados com comandos simulados para reproduzir os exemplos.
# O programa real não contém nem usa resultados fixos: os mocks só entram no PATH dos testes.
set -eu
RAIZ=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TEMP=$(mktemp -d)
trap 'rm -rf -- "$TEMP"' 0
trap 'exit 130' INT
trap 'exit 143' TERM
export PATH="$RAIZ/testes/comandos:$PATH"
cd "$TEMP"
N=0

executar_teste() {
    esperado=$1; shift
    retorno=0
    sh "$RAIZ/netadmin.sh" "$@" > saida.txt 2> erros.txt || retorno=$?
    if test "$retorno" -ne "$esperado"; then
        printf 'FALHOU: %s (esperado %s, recebido %s)\n' "$*" "$esperado" "$retorno" >&2
        cat saida.txt erros.txt >&2
        exit 1
    fi
    N=$((N + 1))
}

contem() {
    if ! grep -Fq -- "$1" "$2"; then
        printf 'FALHOU: texto não encontrado: %s em %s\n' "$1" "$2" >&2
        cat "$2" >&2; exit 1
    fi
}

for arquivo in "$RAIZ/netadmin.sh" "$RAIZ"/modulos/*.sh; do sh -n "$arquivo"; done
executar_teste 0 -h
contem 'Uso:' saida.txt
executar_teste 2
executar_teste 2 -z
contem 'Opção inválida' erros.txt
executar_teste 2 -p
contem 'exige um argumento' erros.txt
executar_teste 2 -p -v
contem 'exige um argumento' erros.txt
executar_teste 2 -i argumento
contem 'Argumento inesperado' erros.txt

executar_teste 0 -i
contem 'Interfaces encontradas: 3' saida.txt
contem 'Interfaces ativas: 2' saida.txt
contem 'Interfaces desativadas: 1' saida.txt
contem 'Interfaces sem endereço IPv4: 2' saida.txt
contem 'Situações que merecem atenção: 4' saida.txt
contem 'Rota padrão: NÃO CONFIGURADA' saida.txt
executar_teste 0 -i -v
contem 'Situações que merecem atenção: 4' saida.txt
contem 'Endereço MAC: 08:00:27:12:34:56' saida.txt
contem 'IPv6: fe80::a00:27ff:feab:cdef/64' saida.txt
contem 'MTU: 1500' saida.txt
export NETADMIN_ROTA=sim
executar_teste 0 -i
contem 'Rota padrão: CONFIGURADA' saida.txt
contem 'Situações que merecem atenção: 3' saida.txt
unset NETADMIN_ROTA

executar_teste 0 -p 127.0.0.1 -v
contem 'Resultado: SUCESSO' saida.txt
contem 'Pacotes recebidos: 4' saida.txt
contem 'Tentativa 4: RESPOSTA - 12.5 ms' saida.txt
contem 'Tempo médio: 12.5 ms' saida.txt
executar_teste 0 -p parcial.test -v
contem 'SUCESSO COM AVISO DE PERDA' saida.txt
contem 'Tentativa 2: SEM RESPOSTA' saida.txt
contem 'Pacotes perdidos: 1' saida.txt
contem 'Perda: 25%' saida.txt
executar_teste 1 -p 192.0.2.1 -v
contem 'Perda: 100%' saida.txt
contem 'FALHA: sem resposta' saida.txt
executar_teste 1 -p nome.invalid
contem 'FALHA: nome não resolvido' saida.txt
executar_teste 1 -p rede.test
contem 'FALHA: rede inacessível' saida.txt
executar_teste 1 -p permissao.test
contem 'FALHA: sem permissão' saida.txt
executar_teste 1 -p 'host com espaço'
contem 'Destino inválido' erros.txt
printf '# comentario\r\n\r\nnome.invalid\r\n127.0.0.1' > destinos.txt
executar_teste 1 -P destinos.txt
contem 'Resumo: 2 destinos; 1 com resposta; 1 falhas.' saida.txt
executar_teste 1 -P nao-existe.txt
contem 'Arquivo não existe' erros.txt

executar_teste 0 -s -v
contem 'Sockets TCP: 4' saida.txt
contem 'Sockets UDP: 2' saida.txt
contem 'Total de sockets encontrados: 6' saida.txt
contem 'Escuta em todas as interfaces IPv6.' saida.txt
contem 'Disponível somente localmente.' saida.txt
executar_teste 1 -c 80,8080,8081,9999
contem 'Porta 80: NÃO ENCONTRADA' saida.txt
contem 'Porta 8080: ABERTA (TCP e UDP)' saida.txt
contem 'Porta 8081: ABERTA (TCP)' saida.txt
contem 'Porta 9999: NÃO ENCONTRADA' saida.txt
executar_teste 0 -c 00022
contem 'Porta 22: ABERTA (TCP)' saida.txt
executar_teste 1 -c abc,0,70000
contem '3 inválidas' saida.txt
executar_teste 1 -c 22,,80
contem 'Lista de portas inválida' erros.txt

executar_teste 0 -l "$RAIZ/exemplos/acessos_basico.log" -v
contem 'Registros processados: 10' saida.txt
contem 'Linhas inválidas: 0' saida.txt
contem '200: 5' saida.txt
contem '404: 2' saida.txt
contem '500: 1' saida.txt
contem '192.0.2.10: 4' saida.txt
contem 'GET: 8' saida.txt
contem 'POST: 2' saida.txt
contem '2xx: 5 (50%)' saida.txt
contem 'Primeira requisição: 09:00:00' saida.txt
contem 'Última requisição: 09:09:00' saida.txt
cat "$RAIZ/exemplos/acessos_basico.log" > misto.log
printf 'linha invalida\n' >> misto.log
printf '%s' '192.0.2.20 - - [18/Nov/2026:09:10:00 -0300] "GET /200 HTTP/1.1" 404 200' >> misto.log
executar_teste 0 -l misto.log -v
contem 'Registros processados: 11' saida.txt
contem 'Linhas inválidas: 1' saida.txt
contem '200: 5' saida.txt
contem '404: 3' saida.txt
: > vazio.log
executar_teste 0 -l vazio.log -v
contem 'arquivo vazio' saida.txt
executar_teste 1 -l inexistente.log -p 127.0.0.1
contem 'Arquivo não existe' erros.txt
contem 'Resultado: SUCESSO' saida.txt

executar_teste 0 -i -s -o 'relatorio teste.txt'
contem 'DIAGNÓSTICO DE REDE' 'relatorio teste.txt'
contem 'SERVIÇOS E PORTAS LOCAIS' 'relatorio teste.txt'
executar_teste 0 -o completo.txt
contem 'SERVIÇOS E PORTAS LOCAIS' completo.txt
executar_teste 1 -l inexistente.log -s -o falha.txt
contem 'Arquivo não existe' falha.txt
contem 'SERVIÇOS E PORTAS LOCAIS' falha.txt
executar_teste 2 -i -o pasta-ausente/relatorio.txt
contem 'Diretório de saída não existe' erros.txt
executar_teste 2 -l misto.log -o ./misto.log
contem 'próprio arquivo de entrada' erros.txt
executar_teste 2 -l futuro.log -o ./futuro.log
test ! -e futuro.log
executar_teste 2 -i -o historico.log
contem 'próprio arquivo de entrada' erros.txt
contem 'FIM DA EXECUÇÃO' historico.log
# Testa falta de permissão quando o usuário não é root.
if test "$(id -u)" -ne 0; then
    chmod 000 vazio.log
    executar_teste 1 -l vazio.log
    contem 'Sem permissão de leitura' erros.txt
    chmod 600 vazio.log
    : > bloqueado.txt; chmod 400 bloqueado.txt
    executar_teste 2 -i -o bloqueado.txt
    contem 'Arquivo não pode ser escrito' erros.txt
    chmod 600 bloqueado.txt
fi
printf 'OK: %s cenários passaram (saídas de rede simuladas).\n' "$N"
