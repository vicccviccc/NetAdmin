# Funções utilizadas por todos os módulos.

ajuda() {
    cat <<'AJUDA'
Uso: ./netadmin.sh [opções]
  -i          Informações do servidor e diagnóstico da rede
  -p DESTINO  Testar a conectividade com um IP ou domínio
  -P ARQUIVO  Testar os destinos de um arquivo (um por linha)
  -s          Listar serviços e portas locais em escuta
  -c PORTAS   Verificar portas locais separadas por vírgula
  -l ARQUIVO  Analisar arquivo de log HTTP
  -o ARQUIVO  Salvar relatório (sozinho, executa -i -s)
  -v          Exibir informações detalhadas
  -h          Mostrar esta ajuda

Exemplo: ./netadmin.sh -i -p 127.0.0.1 -s -v -o auditoria.txt
AJUDA
}

erro() {
    printf 'ERRO: %s\n' "$*" >&2
}

exigir_comando() {
    if command -v "$1" >/dev/null 2>&1; then return 0; fi
    case "$1" in
        ip|ss) erro "Comando $1 não instalado. Pacote: iproute2." ;;
        ping) erro 'Comando ping não instalado. Pacote: iputils-ping.' ;;
        *) erro "Comando necessário não encontrado: $1" ;;
    esac
    return 1
}

validar_entrada() {
    if ! test -e "$1"; then erro "Arquivo não existe: $1"; return 1; fi
    if ! test -f "$1"; then erro "Não é um arquivo regular: $1"; return 1; fi
    if ! test -r "$1"; then erro "Sem permissão de leitura: $1"; return 1; fi
}

# Guarda a saída de erro de um módulo, registra falhas e continua o restante.
executar() {
    nome_modulo=$1
    shift
    printf '\n--- Verificação: %s ---\n' "$nome_modulo"
    if "$@" 2> "$TEMP/erro-modulo"; then
        echo 'Verificação finalizada.'
    else
        echo 'ATENÇÃO: a verificação sinalizou problema ou não pôde ser concluída.'
        STATUS=1
    fi
    if test -s "$TEMP/erro-modulo"; then
        cat "$TEMP/erro-modulo" >&2
        cat "$TEMP/erro-modulo" >> "$ERROS"
    fi
}

# Inclui a indicação de modo detalhado nos títulos, sem duplicar a saída.
titulo() {
    if test "$DETALHADO" -eq 1; then
        printf '=== %s (MODO DETALHADO) ===\n' "$1"
    else
        printf '=== %s ===\n' "$1"
    fi
}
