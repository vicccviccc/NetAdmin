# Módulo 3: consulta somente os sockets locais, sem escanear outros hosts.
# Formato intermediário: protocolo endereço porta (um socket por linha).
coletar_sockets() (
    exigir_comando ss && exigir_comando grep || return 1
    dados=$(ss -tuln) || { erro 'Não foi possível consultar os sockets.'; return 1; }
    while read -r protocolo estado recv send local peer resto; do
        case "$protocolo" in tcp|udp) ;; *) continue ;; esac
        # A porta está após o último ':', inclusive em endereços IPv6.
        porta=${local##*:}; endereco=${local%:*}
        case "$porta" in ''|*[!0-9]*) continue ;; esac
        printf '%s %s %s\n' "$protocolo" "$endereco" "$porta"
    done <<DADOS
$dados
DADOS
)

mostrar_sockets() (
    printf '%-10s %-42s %s\n' PROTOCOLO 'ENDEREÇO LOCAL' PORTA
    while read -r protocolo endereco porta; do
        test -n "$protocolo" || continue
        printf '%-10s %-42s %s\n' "$protocolo" "$endereco" "$porta"
    done
)

listar_servicos() (
    titulo 'SERVIÇOS E PORTAS LOCAIS'
    sockets=$(coletar_sockets) || return 1
    tcp=$(printf '%s\n' "$sockets" | grep -c '^tcp ')
    udp=$(printf '%s\n' "$sockets" | grep -c '^udp ')
    if test "$DETALHADO" -eq 1; then
        echo 'SOCKETS TCP'
        printf '%s\n' "$sockets" | grep '^tcp ' | mostrar_sockets
        echo 'SOCKETS UDP'
        printf '%s\n' "$sockets" | grep '^udp ' | mostrar_sockets
        echo 'DETALHAMENTO'
        while read -r protocolo endereco porta; do
            test -n "$protocolo" || continue
            case "$endereco" in
                0.0.0.0) escopo='Escuta em todas as interfaces IPv4.' ;;
                '[::]'|::) escopo='Escuta em todas as interfaces IPv6.' ;;
                127.*|'[::1]'|::1) escopo='Disponível somente localmente.' ;;
                '*') escopo='Endereço curinga (interfaces disponíveis).' ;;
                *) escopo='Escuta no endereço indicado.' ;;
            esac
            printf '  %s:%s (%s) - %s\n' "$endereco" "$porta" "$protocolo" "$escopo"
        done <<DADOS
$sockets
DADOS
        printf 'Sockets TCP: %s\nSockets UDP: %s\nComando utilizado: ss -tuln\n' "$tcp" "$udp"
    else
        printf '%s\n' "$sockets" | mostrar_sockets
    fi
    printf 'Total de sockets encontrados: %s\n' "$((tcp + udp))"
)

# Valida números antes de compará-los. Zeros à esquerda não viram octal.
normalizar_porta() (
    porta=$1
    case "$porta" in ''|*[!0-9]*) return 1 ;; esac
    while test "${porta#0}" != "$porta"; do porta=${porta#0}; done
    test -n "$porta" && test "${#porta}" -le 5 || return 1
    test "$porta" -ge 1 && test "$porta" -le 65535 || return 1
    printf '%s\n' "$porta"
)

verificar_portas() (
    titulo 'VERIFICAÇÃO DE PORTAS'
    case "$1" in ''|,*|*,|*,,*) erro 'Lista de portas inválida. Use números separados por vírgula.'; return 1 ;; esac
    # IFS define a vírgula como separador somente para esta expansão.
    antigo_ifs=$IFS; IFS=,; set -- $1; IFS=$antigo_ifs
    sockets=$(coletar_sockets) || return 1
    encontradas=0; ausentes=0; invalidas=0
    for valor in "$@"; do
        if ! porta=$(normalizar_porta "$valor"); then
            erro "Porta inválida: $valor (use 1 a 65535)."
            invalidas=$((invalidas + 1)); continue
        fi
        tcp=0; udp=0
        while read -r protocolo endereco numero; do
            # Igualdade exata: 80 não pode coincidir com 8080.
            test "$numero" = "$porta" || continue
            case "$protocolo" in tcp) tcp=1 ;; udp) udp=1 ;; esac
        done <<DADOS
$sockets
DADOS
        case "$tcp$udp" in
            11) estado='ABERTA (TCP e UDP)' ;;
            10) estado='ABERTA (TCP)' ;;
            01) estado='ABERTA (UDP)' ;;
            *) estado='NÃO ENCONTRADA' ;;
        esac
        printf 'Porta %s: %s\n' "$porta" "$estado"
        if test "$tcp$udp" = 00; then ausentes=$((ausentes + 1)); else encontradas=$((encontradas + 1)); fi
        if test "$DETALHADO" -eq 1 && test "$tcp$udp" != 00; then
            while read -r protocolo endereco numero; do
                test "$numero" = "$porta" && printf '  %s %s:%s\n' "$protocolo" "$endereco" "$numero"
            done <<DADOS
$sockets
DADOS
        fi
    done
    printf 'Resumo: %s encontradas; %s não encontradas; %s inválidas.\n' "$encontradas" "$ausentes" "$invalidas"
    echo 'Nota: escuta local não garante acesso externo (firewall e endereço de escuta).'
    test "$invalidas" -eq 0 && test "$ausentes" -eq 0
)
