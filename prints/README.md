# Prints dos testes

Galado, coloquei essa pasta aqui pra gente guardar os prints do NetAdmin rodando na máquina virtual Linux. Faz esses testes aí e tira print dos resultados pra eu colocar no GitHub depois.

## Primeiro, baixa o projeto

Se estiver usando Ubuntu ou Debian, abre o terminal e roda:

```bash
sudo apt update
sudo apt install git iproute2 iputils-ping -y
git clone https://github.com/vicccviccc/NetAdmin.git
cd NetAdmin
chmod +x netadmin.sh
```

Se já tiver baixado o projeto, só entra na pasta NetAdmin e roda `git pull`.

## O que testar

Roda um comando de cada vez e tira print do terminal mostrando o comando e o resultado. Se não couber tudo na tela, tira mais de um print.

| Print | Comando | O que vai mostrar |
| --- | --- | --- |
| 01 | `./netadmin.sh -h` | Ajuda e opções do programa |
| 02 | `./netadmin.sh -i -v` | Informações da máquina e da rede |
| 03 | `./netadmin.sh -p 127.0.0.1` | Conectividade local |
| 04 | `./netadmin.sh -p google.com` | Conectividade externa |
| 05 | `./netadmin.sh -P exemplos/destinos.txt` | Teste de vários destinos |
| 06 | `./netadmin.sh -s` | Portas e serviços locais |
| 07 | `./netadmin.sh -c 22,80,443` | Verificação de portas específicas |
| 08 | `./netadmin.sh -l exemplos/acessos_basico.log` | Análise de log |
| 09 | `./netadmin.sh -i -s -v -o auditoria.txt` | Geração do relatório |
| 10 | `cat historico.log` | Histórico dos testes |
| 11 | `sh testes/testar.sh` | Testes automatizados |

No teste 09, depois de gerar o relatório, roda também:

```bash
cat auditoria.txt
```

Não precisa usar sudo pra executar o NetAdmin. Se algum destino não responder ou alguma porta estiver fechada, tira print mesmo assim, faz parte do teste. Se der algum erro diferente, me manda também.

Maximiza o terminal antes de tirar os prints e confere se não aparece nenhuma informação pessoal ou sensível. Se conseguir, manda os prints na ordem dos testes pra facilitar na hora de colocar aqui.

Valeu, galado.
