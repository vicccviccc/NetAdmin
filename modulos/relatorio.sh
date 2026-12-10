# Módulo 5: salva o diagnóstico e acrescenta as execuções ao histórico.
# Os relatórios são locais e podem conter IPs; não devem ser publicados.
# Compara arquivos existentes pelo inode e caminhos ainda não criados pelo diretório.
mesmo_arquivo() (
    if test "$1" = "$2" || test "$1" -ef "$2"; then return 0; fi
    pasta1=$(CDPATH= cd -- "$(dirname -- "$1")" 2>/dev/null && pwd -P) || return 1
    pasta2=$(CDPATH= cd -- "$(dirname -- "$2")" 2>/dev/null && pwd -P) || return 1
    test "$pasta1/$(basename -- "$1")" = "$pasta2/$(basename -- "$2")"
)

preparar_relatorio() (
    arquivo=$1
    diretorio=$(dirname -- "$arquivo")
    if ! test -d "$diretorio"; then erro "Diretório de saída não existe: $diretorio"; return 1; fi
    if test -e "$arquivo" && ! test -f "$arquivo"; then erro "Saída não é arquivo regular: $arquivo"; return 1; fi
    # Evita apagar a lista de destinos, o log de entrada ou o histórico.
    for entrada in "$LISTA" "$LOG" "$HISTORICO"; do
        test -n "$entrada" || continue
        if mesmo_arquivo "$arquivo" "$entrada"; then
            erro 'O relatório não pode ser o próprio arquivo de entrada ou histórico.'; return 1
        fi
    done
    if test -e "$arquivo"; then
        test -w "$arquivo" || { erro "Arquivo não pode ser escrito: $arquivo"; return 1; }
    else
        test -w "$diretorio" || { erro "Sem permissão de escrita: $diretorio"; return 1; }
    fi
    # Abrir em modo append verifica a permissão sem apagar um relatório anterior.
    if ! ( : >> "$arquivo" ); then erro "Não foi possível abrir o relatório: $arquivo"; return 1; fi
)

salvar_relatorio() (
    # tee escreve a mesma saída que foi exibida, sem repetir o texto no terminal.
    exigir_comando tee || return 1
    if ! tee -- "$1" < "$SAIDA" >/dev/null; then erro "Falha ao salvar relatório: $1"; return 1; fi
)

registrar_historico() (
    # Nunca substituir o conteúdo anterior; cada execução é acrescentada.
    if test -e "$HISTORICO" && ! test -f "$HISTORICO"; then erro 'Histórico não é um arquivo regular.'; return 1; fi
    for entrada in "$LISTA" "$LOG" "$RELATORIO"; do
        test -n "$entrada" || continue
        if mesmo_arquivo "$HISTORICO" "$entrada"; then
            erro 'O histórico não pode ser o mesmo arquivo de entrada ou relatório.'; return 1
        fi
    done
    if ! { printf '\n========================================\n' && cat "$SAIDA"; } >> "$HISTORICO"; then
        erro 'Não foi possível gravar o histórico.'; return 1
    fi
)
