# Módulo 4: análise de logs no formato Apache/Nginx comum ou combinado.
# Usamos os campos da requisição, sem procurar o código HTTP na linha inteira.
ranking() (
    # sort aproxima valores iguais; uniq -c conta; sort -nr ordena por frequência.
    sort | uniq -c | sort -nr | while read -r contagem valor; do
        printf '  %s: %s\n' "$valor" "$contagem"
    done
)

analisar_log() (
    arquivo=$1
    titulo 'ANÁLISE DE LOG'
    validar_entrada "$arquivo" || return 1
    for cmd in grep cut sort uniq wc head tail; do exigir_comando "$cmd" || return 1; done
    printf 'Arquivo: %s\n' "$arquivo"
    if ! test -s "$arquivo"; then echo 'ATENÇÃO: arquivo vazio, não há registros.'; return 0; fi
    registros=$TEMP/log-valido
    : > "$registros"
    total=0; invalidas=0
    # read divide os primeiros campos por espaços e preserva o restante.
    # A condição extra também processa a última linha sem quebra de linha.
    while IFS= read -r linha || test -n "$linha"; do
        total=$((total + 1))
        read -r ip ident usuario data zona metodo recurso versao codigo bytes resto <<DADOS
$linha
DADOS
        valido=1
        case "$ip" in ''|*[!0-9a-fA-F:.]* ) valido=0 ;; *.*|*:*) ;; *) valido=0 ;; esac
        case "$data" in \[*:*:*:*) ;; *) valido=0 ;; esac
        case "$zona" in *\]) ;; *) valido=0 ;; esac
        case "$metodo" in \"[A-Z]*) ;; *) valido=0 ;; esac
        case "$versao" in HTTP/*\") ;; *) valido=0 ;; esac
        case "$codigo" in [1-5][0-9][0-9]) ;; *) valido=0 ;; esac
        case "$bytes" in -) ;; ''|*[!0-9]*) valido=0 ;; esac
        test -n "$recurso" || valido=0
        if test "$valido" -eq 1; then
            metodo=${metodo#\"}
            hora=${data#*:}
            # Guarda somente os campos úteis, separados por tabulação.
            printf '%s\t%s\t%s\t%s\t%s\n' "$codigo" "$ip" "$metodo" "$recurso" "$hora" >> "$registros"
        else
            invalidas=$((invalidas + 1))
        fi
    done < "$arquivo"
    validas=$(wc -l < "$registros")
    validas=$((validas + 0))
    printf 'Total de linhas: %s\nRegistros processados: %s\nLinhas inválidas: %s\n' "$total" "$validas" "$invalidas"
    if test "$invalidas" -gt 0; then echo 'ATENÇÃO: linhas fora do formato esperado foram ignoradas.'; fi
    if test "$validas" -eq 0; then echo 'ATENÇÃO: nenhum registro válido.'; return 0; fi
    printf '\nRESPOSTAS HTTP\n'
    for codigo in 200 404 500; do
        qtd=$(cut -f 1 "$registros" | grep -cx "$codigo")
        printf '  %s: %s\n' "$codigo" "$qtd"
    done
    printf '\nENDEREÇOS COM MAIS ACESSOS\n'
    cut -f 2 "$registros" | ranking | head -n 3
    printf '\nENDEREÇOS QUE MAIS GERARAM ERROS\n'
    grep '^[45][0-9][0-9]' "$registros" | cut -f 2 | ranking | head -n 3
    if ! grep -q '^[45][0-9][0-9]' "$registros"; then echo '  Nenhum erro HTTP.'; fi
    if test "$DETALHADO" -eq 1; then
        printf '\nRESPOSTAS HTTP POR CÓDIGO\n'; cut -f 1 "$registros" | ranking
        printf '\nCLASSIFICAÇÃO\n'
        # Percentual inteiro, calculado sobre registros válidos (nunca divide por zero).
        for classe in 1 2 3 4 5; do
            qtd=$(cut -f 1 "$registros" | grep -c "^$classe[0-9][0-9]$")
            printf '  %sxx: %s (%s%%)\n' "$classe" "$qtd" "$((qtd * 100 / validas))"
        done
        printf '\nREQUISIÇÕES POR IP\n'; cut -f 2 "$registros" | ranking
        printf '\nREQUISIÇÕES POR RECURSO\n'; cut -f 4 "$registros" | ranking
        printf '\nREQUISIÇÕES POR MÉTODO\n'; cut -f 3 "$registros" | ranking
        printf '\nERROS POR IP\n'; grep '^[45][0-9][0-9]' "$registros" | cut -f 2 | ranking
        erros4=$(cut -f 1 "$registros" | grep -c '^4[0-9][0-9]$')
        erros5=$(cut -f 1 "$registros" | grep -c '^5[0-9][0-9]$')
        printf '\nERROS HTTP\nRespostas 4xx: %s\nRespostas 5xx: %s\nTotal: %s\n' "$erros4" "$erros5" "$((erros4 + erros5))"
        printf '\nHORÁRIO\nPrimeira requisição: %s\nÚltima requisição: %s\n' "$(head -n 1 "$registros" | cut -f 5)" "$(tail -n 1 "$registros" | cut -f 5)"
    fi
)
