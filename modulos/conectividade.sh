# Módulo 2: testa o destino e interpreta a saída do ping.
# O código de saída é guardado imediatamente após o comando.
testar_destino() (
    destino=$1
    titulo 'TESTE DE CONECTIVIDADE'
    case "$destino" in
        ''|-*|*[!a-zA-Z0-9._:%-]*) erro "Destino inválido: $destino"; return 1 ;;
    esac
    for cmd in ping grep cut head; do exigir_comando "$cmd" || return 1; done
    printf 'Destino: %s\n' "$destino"
    resposta=$(ping -c 4 -W 2 -- "$destino" 2>&1)
    codigo=$?
    # O campo de perda pode mudar de posição quando há erros de rede.
    estat=$(printf '%s\n' "$resposta" | grep 'packets transmitted' | head -n 1)
    enviados='NÃO DISPONÍVEL'; recebidos='NÃO DISPONÍVEL'; perda='NÃO DISPONÍVEL'
    if test -n "$estat"; then
        enviados=$(printf '%s\n' "$estat" | cut -d ' ' -f 1)
        recebidos=$(printf '%s\n' "$estat" | cut -d ',' -f 2 | grep -oE '[0-9]+' | head -n 1)
        perda=$(printf '%s\n' "$estat" | grep -oE '[0-9]+([.][0-9]+)?% packet loss' | cut -d ' ' -f 1)
    fi
    tempos=$(printf '%s\n' "$resposta" | grep -E '^(rtt|round-trip) ' | head -n 1)
    tempos=${tempos#* = }; tempos=${tempos%% *}
    media='NÃO DISPONÍVEL'; minimo=$media; maximo=$media
    if test -n "$tempos"; then
        minimo=$(printf '%s' "$tempos" | cut -d / -f 1)' ms'
        media=$(printf '%s' "$tempos" | cut -d / -f 2)' ms'
        maximo=$(printf '%s' "$tempos" | cut -d / -f 3)' ms'
    fi
    if test "$DETALHADO" -eq 1; then
        cabecalho=$(printf '%s\n' "$resposta" | grep '^PING ' | head -n 1)
        case "$cabecalho" in
            *'('*')'*) resolvido=${cabecalho#*(}; resolvido=${resolvido%%)*} ;;
            *) resolvido='NÃO DISPONÍVEL' ;;
        esac
        printf 'Endereço IP resolvido: %s\n' "$resolvido"
        if test -n "$estat"; then
            echo 'EXECUÇÃO DO TESTE'
            for tentativa in 1 2 3 4; do
                linha=$(printf '%s\n' "$resposta" | grep -E "icmp_seq=$tentativa([[:space:]]|$)" | grep -E 'time[=<]' | head -n 1)
                if test -n "$linha"; then
                    tempo=${linha##*time}; tempo=${tempo#=}
                    printf '  Tentativa %s: RESPOSTA - %s\n' "$tentativa" "$tempo"
                else
                    printf '  Tentativa %s: SEM RESPOSTA\n' "$tentativa"
                fi
            done
        fi
    fi
    case "$codigo" in
        0) if test "$perda" = 0%; then resultado=SUCESSO; else resultado='SUCESSO COM AVISO DE PERDA'; fi ;;
        1) resultado='FALHA: sem resposta' ;;
        *) case "$resposta" in
            *'Name or service not known'*|*'Temporary failure in name resolution'*|*'Name does not resolve'*) resultado='FALHA: nome não resolvido' ;;
            *'Network is unreachable'*) resultado='FALHA: rede inacessível' ;;
            *'Operation not permitted'*|*'Permission denied'*) resultado='FALHA: sem permissão para executar o ping' ;;
            *) resultado='FALHA: erro na execução do ping' ;;
        esac ;;
    esac
    printf 'Resultado: %s\nPacotes enviados: %s\nPacotes recebidos: %s\nPerda: %s\nTempo médio: %s\n' "$resultado" "$enviados" "$recebidos" "$perda" "$media"
    if test "$DETALHADO" -eq 1; then
        if test -n "$estat" && test -n "$recebidos"; then printf 'Pacotes perdidos: %s\n' "$((enviados - recebidos))"; fi
        printf 'Tempo mínimo: %s\nTempo máximo: %s\nComando: ping -c 4 -W 2 -- %s\n' "$minimo" "$maximo" "$destino"
    fi
    if test "$codigo" -ne 0; then
        erro "$destino: $resultado"
        if test "$codigo" -ne 1; then printf '%s\n' "$resposta" >&2; fi
        return 1
    fi
    return 0
)

testar_lista() (
    arquivo=$1
    titulo 'TESTE DE DESTINOS DO ARQUIVO'
    validar_entrada "$arquivo" || return 1
    exigir_comando ping || return 1
    total=0; sucesso=0; falhas=0
    # read sem IFS= remove espaços nas pontas. Aceita arquivos CRLF do Windows.
    cr=$(printf '\r')
    while read -r destino || test -n "$destino"; do
        destino=${destino%"$cr"}
        case "$destino" in ''|\#*) continue ;; esac
        total=$((total + 1))
        if testar_destino "$destino"; then sucesso=$((sucesso + 1)); else falhas=$((falhas + 1)); fi
        echo
    done < "$arquivo"
    printf 'Resumo: %s destinos; %s com resposta; %s falhas.\n' "$total" "$sucesso" "$falhas"
    if test "$total" -eq 0; then echo 'ATENÇÃO: nenhum destino informado no arquivo.'; fi
    test "$falhas" -eq 0
)
