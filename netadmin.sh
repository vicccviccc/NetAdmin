#!/bin/sh
# Projeto final de Sistemas Operacionais Abertos — NetAdmin.
# O script somente consulta o sistema. Não muda interfaces, rotas ou serviços.
# LC_ALL=C deixa a saída dos comandos previsível para os filtros.
export LC_ALL=C
umask 077
set -f

PASTA=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd) || exit 1
DETALHADO=0
INFO=0
SERVICOS=0
PING_ATIVO=0
LISTA_ATIVA=0
PORTAS_ATIVAS=0
LOG_ATIVO=0
RELATORIO_ATIVO=0
DESTINO=''
LISTA=''
PORTAS=''
LOG=''
RELATORIO=''
HISTORICO=./historico.log

. "$PASTA/modulos/comum.sh" || exit 1
. "$PASTA/modulos/rede.sh" || exit 1
. "$PASTA/modulos/conectividade.sh" || exit 1
. "$PASTA/modulos/portas.sh" || exit 1
. "$PASTA/modulos/logs.sh" || exit 1
. "$PASTA/modulos/relatorio.sh" || exit 1

# Os dois pontos no início permitem tratar os erros do getopts nós mesmos.
# O ':' depois de uma letra indica que ela precisa de um argumento.
while getopts ':ip:P:sc:l:o:vh' opcao; do
    case "$opcao" in
        i) INFO=1 ;;
        s) SERVICOS=1 ;;
        v) DETALHADO=1 ;;
        h) ajuda; exit 0 ;;
        p|P|c|l|o)
            # getopts pode interpretar a opção seguinte como argumento.
            case "$OPTARG" in
                ''|-*) erro "A opção -$opcao exige um argumento válido."; exit 2 ;;
            esac
            case "$opcao" in
                p) PING_ATIVO=1; DESTINO=$OPTARG ;;
                P) LISTA_ATIVA=1; LISTA=$OPTARG ;;
                c) PORTAS_ATIVAS=1; PORTAS=$OPTARG ;;
                l) LOG_ATIVO=1; LOG=$OPTARG ;;
                o) RELATORIO_ATIVO=1; RELATORIO=$OPTARG ;;
            esac ;;
        :) erro "A opção -$OPTARG exige um argumento."; ajuda >&2; exit 2 ;;
        \?) erro "Opção inválida: -$OPTARG"; ajuda >&2; exit 2 ;;
    esac
done
# Retira as opções já interpretadas. Não aceitamos argumentos soltos.
shift "$((OPTIND - 1))"
if test "$#" -gt 0; then
    erro "Argumento inesperado: $1"; ajuda >&2; exit 2
fi
if test "$((INFO + SERVICOS + PING_ATIVO + LISTA_ATIVA + PORTAS_ATIVAS + LOG_ATIVO))" -eq 0; then
    if test "$RELATORIO_ATIVO" -eq 1; then
        # -o sozinho gera um diagnóstico local básico.
        INFO=1; SERVICOS=1
    else
        ajuda; exit 2
    fi
fi

# Valida os caminhos antes de começar, sem sobrescrever entradas.
if test "$RELATORIO_ATIVO" -eq 1; then
    preparar_relatorio "$RELATORIO" || exit 2
fi
for comando in mktemp rm cat date hostname; do
    exigir_comando "$comando" || exit 1
done
TEMP=$(mktemp -d) || { erro 'Não foi possível criar arquivos temporários.'; exit 1; }
trap 'rm -rf -- "$TEMP"' 0
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP
SAIDA=$TEMP/saida
ERROS=$TEMP/erros
: > "$SAIDA"
: > "$ERROS"
STATUS=0

# Cada módulo é executado mesmo que um anterior tenha encontrado uma falha.
{
    printf '=== NETADMIN — DIAGNÓSTICO E AUDITORIA ===\n'
    printf 'Servidor: %s\nData e horário: %s\n' "$(hostname)" "$(date '+%d/%m/%Y %H:%M:%S %z')"
    if test "$DETALHADO" -eq 1; then echo 'Modo: detalhado'; else echo 'Modo: normal'; fi
    if test "$INFO" -eq 1; then executar 'Servidor e rede' diagnosticar_rede; fi
    if test "$PING_ATIVO" -eq 1; then executar 'Conectividade' testar_destino "$DESTINO"; fi
    if test "$LISTA_ATIVA" -eq 1; then executar 'Lista de destinos' testar_lista "$LISTA"; fi
    if test "$SERVICOS" -eq 1; then executar 'Serviços locais' listar_servicos; fi
    if test "$PORTAS_ATIVAS" -eq 1; then executar 'Portas específicas' verificar_portas "$PORTAS"; fi
    if test "$LOG_ATIVO" -eq 1; then executar 'Análise de log' analisar_log "$LOG"; fi
    printf '\n=== FIM DA EXECUÇÃO ===\n'
    if test "$STATUS" -eq 0; then echo 'Verificações concluídas sem falhas sinalizadas.'; else echo 'Atenção: houve falhas ou verificações incompletas.'; fi
} > "$SAIDA"

# O arquivo temporário permite mostrar e gravar a mesma saída, preservando o status.
cat "$SAIDA"
if test -s "$ERROS"; then
    printf '\n=== MENSAGENS DE ERRO ===\n' >> "$SAIDA"
    cat "$ERROS" >> "$SAIDA"
fi
if test "$RELATORIO_ATIVO" -eq 1; then
    if salvar_relatorio "$RELATORIO"; then printf '\nRelatório salvo em: %s\n' "$RELATORIO"; else STATUS=1; fi
fi
if registrar_historico; then
    printf 'Histórico registrado em: %s\n' "$HISTORICO"
else
    STATUS=1
fi
exit "$STATUS"
