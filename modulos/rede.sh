# Módulo 1: interpreta as flags, endereços e rotas da máquina local.
# Os parênteses isolam as variáveis deste módulo das dos outros módulos.
diagnosticar_rede() (
    titulo 'DIAGNÓSTICO DE REDE'
    exigir_comando ip && exigir_comando grep || return 1
    if test "$DETALHADO" -eq 1; then
        exigir_comando uname && exigir_comando uptime || return 1
        printf 'Sistema operacional: %s\nKernel: %s\nTempo ligado: %s\n' "$(uname -s)" "$(uname -r)" "$(uptime)"
    fi
    # -o coloca cada interface em uma linha, facilitando o read.
    interfaces=$(ip -o link show) || { erro 'Não foi possível listar interfaces.'; return 1; }
    rotas=$(ip route show) || { erro 'Não foi possível listar rotas.'; return 1; }
    total=0; ativas=0; desativadas=0; sem_ipv4=0; avisos=0; falha=0
    printf '\nINTERFACES DE REDE\n'
    while IFS= read -r linha; do
        test -n "$linha" || continue
        # set -- divide a saída em argumentos posicionais; glob está desativado.
        set -- $linha
        nome=${2%:}
        nome=${nome%%@*}
        test "$nome" = lo && continue
        test -n "$nome" || continue
        total=$((total + 1))
        flags=${linha#*<}; flags=${flags%%>*}
        # Procura a flag UP inteira, não confunde com LOWER_UP.
        case ",$flags," in
            *,UP,*) estado=ATIVA; ativas=$((ativas + 1)) ;;
            *) estado=DESATIVADA; desativadas=$((desativadas + 1)) ;;
        esac
        printf '\n%s\n  Estado: %s\n' "$nome" "$estado"
        if enderecos=$(ip -o -4 address show dev "$nome"); then
            ipv4=$(printf '%s\n' "$enderecos" | while read -r indice iface tipo endereco resto; do
                test "$tipo" = inet && printf '%s\n' "$endereco"
            done)
            if test -n "$ipv4"; then
                printf '%s\n' "$ipv4" | while IFS= read -r endereco; do printf '  Endereço IPv4: %s\n' "$endereco"; done
            else
                sem_ipv4=$((sem_ipv4 + 1))
                echo '  Endereço IPv4: NÃO CONFIGURADO'
                echo '  ATENÇÃO: Interface sem endereço IPv4.'
                avisos=$((avisos + 1))
            fi
        else
            erro "Não foi possível consultar IPv4 de $nome."
            echo '  Endereço IPv4: NÃO VERIFICADO'
            falha=1
        fi
        if test "$estado" = DESATIVADA; then
            echo '  ATENÇÃO: Interface desativada.'; avisos=$((avisos + 1))
        fi
        if test "$DETALHADO" -eq 1; then
            # A expansão retira tudo antes de mtu/link e o resto depois do valor.
            mtu=${linha#* mtu }; mtu=${mtu%% *}
            mac='NÃO DISPONÍVEL'
            case "$linha" in
                *' link/ether '*) mac=${linha#* link/ether }; mac=${mac%% *} ;;
            esac
            printf '  Endereço MAC: %s\n  MTU: %s\n' "$mac" "$mtu"
            if enderecos6=$(ip -o -6 address show dev "$nome"); then
                ipv6=$(printf '%s\n' "$enderecos6" | while read -r indice iface tipo endereco resto; do
                    test "$tipo" = inet6 && printf '%s\n' "$endereco"
                done)
                if test -n "$ipv6"; then
                    printf '%s\n' "$ipv6" | while IFS= read -r endereco; do printf '  IPv6: %s\n' "$endereco"; done
                else echo '  IPv6: NÃO CONFIGURADO'; fi
            else erro "Não foi possível consultar IPv6 de $nome."; falha=1; fi
        fi
    done <<DADOS
$interfaces
DADOS
    printf '\nROTAS DE REDE\n'
    padrao=$(printf '%s\n' "$rotas" | grep '^default\([[:space:]]\|$\)')
    if test -n "$padrao"; then
        printf 'Rota padrão: CONFIGURADA\n%s\n' "$padrao"
        situacao=CONFIGURADA
    else
        situacao='NÃO CONFIGURADA'
        echo 'Rota padrão: NÃO CONFIGURADA'
        echo 'ATENÇÃO: O servidor pode não conseguir acessar redes externas.'
        avisos=$((avisos + 1))
    fi
    if test "$DETALHADO" -eq 1; then
        printf 'Tabela de rotas IPv4:\n%s\n' "${rotas:-Nenhuma rota}"
        printf '\nCOMANDOS UTILIZADOS\n  hostname\n  date\n  uname -s\n  uname -r\n  uptime\n  ip -o link show\n  ip -o -4 address show dev INTERFACE\n  ip -o -6 address show dev INTERFACE\n  ip route show\n'
    fi
    printf '\n=== RESUMO DO DIAGNÓSTICO ===\nInterfaces encontradas: %s\nInterfaces ativas: %s\nInterfaces desativadas: %s\nInterfaces sem endereço IPv4: %s\nRota padrão: %s\nSituações que merecem atenção: %s\n' "$total" "$ativas" "$desativadas" "$sem_ipv4" "$situacao" "$avisos"
    # Avisos são achados do diagnóstico, não erros de execução.
    return "$falha"
)
