# Arvelix OS

Sistema baseado em Debian 13 com KDE Plasma 6, pensado para quem vem do Windows: instalar e usar.

## Gerar a ISO

Numa VM **Debian 13** com 4 GB de RAM ou mais, 40 GB de disco e internet, dentro do disco dela (não em pasta compartilhada):

    tar xzf arvelix-os.tar.gz && cd arvelix-os
    sudo ./construir.sh --verificar    # confere os nomes dos pacotes, rápido
    sudo ./construir.sh                # gera arvelixos-1.0-DATA-HORA.iso

Se parar com erro, o motivo está no fim do `build.log`.

## Testar

- VirtualBox ou VMware: 4 GB de RAM, 30 GB de disco, 128 MB de vídeo. Teste uma vez com EFI ligado e uma com EFI desligado.
- Pendrive: grave com balenaEtcher ou Rufus (modo DD). O usuário do pendrive é `visitante`, senha `live`.

## Onde mudar cada coisa

| Quero mudar | Arquivo |
|---|---|
| Nome, versão, site | `distro.conf` |
| Programas incluídos | `config/package-lists/*.list.chroot` |
| Logotipo e papéis de parede | `marca/` (`gerar-arte.py` recria tudo) |
| Fotos reais nos papéis de parede | `marca/fotos/lista.conf` e `marca/fotos/` (veja o `LEIA-ME.txt`) |
| Barra de tarefas | `modelos/tema/contents/layouts/` |
| Logotipo e tema padrão (cruzeiro ou arara) | `IDENTIDADE` em `distro.conf` |
| Temas e cores | `marca/temas.conf` e as funções `tema_*` em `marca/gerar-arte.py` |
| Favoritos do menu iniciar | `sistema/etc/xdg/kicker-extra-favoritesrc` |
| Central Arvelix (app de boas-vindas) | `sistema/usr/bin/distro-bem-vindo` |
| Vitrine de programas | `sistema/usr/share/distro/programas.conf` |
| Ajuda: testes e relatório | `sistema/usr/bin/distro-ajuda` |
| Trazer do Windows | `sistema/usr/bin/distro-windows` |
| Sites como apps | `sistema/usr/share/distro/sites.conf` e `sistema/usr/bin/distro-site` |
| Instalador | `sistema/etc/calamares/` e `sistema/usr/lib/distro/instalador` |
| Comandos rodados na construção | `config/hooks/normal/0500-distro.hook.chroot` |
| Um `.deb` seu | coloque em `config/packages.chroot/` |

O que está em `sistema/` vai para a raiz do sistema final, dentro dos pacotes abaixo.

## Pacotes e atualizações

| Pacote | Conteúdo |
|---|---|
| `arvelix-base` | nome do sistema, padrões do Plasma, inicialização, pontos de restauração |
| `arvelix-temas` | temas, desenhos, cores e logotipo |
| `arvelix-fotos` | fotos do Brasil (Wikimedia Commons), com versão própria |
| `arvelix-bem-vindo` | Central Arvelix: programas, aparência, manutenção e empresa |
| `arvelix-grub-btrfs` | pontos de restauração no menu do GRUB |

O instalador e os ajustes do pendrive não são pacotes: existem só na ISO.

A cada mudança na `main`, o GitHub Actions monta os pacotes, instala num Debian 13 para conferir,
assina e publica em `REPOSITORIO` (ver `distro.conf`). Quem usa o sistema recebe pelo Discover.

### Ligar a publicação (uma vez só)

1. Num Linux de confiança (o Debian do WSL serve), crie a chave:

       export GNUPGHOME="$HOME/chave-arvelix"; mkdir -m700 "$GNUPGHOME"
       gpg --batch --passphrase '' --quick-gen-key 'Arvelix OS <arvelixsilva-lab@users.noreply.github.com>' ed25519 sign never
       gpg --armor --export > pacotes/arvelix.asc          # pública: vai para o projeto
       gpg --armor --export-secret-keys > ~/arvelix-PRIVADA.asc

2. No GitHub, em Settings > Secrets and variables > Actions, crie o secret `ARVELIX_GPG_KEY` com o
   conteúdo de `~/arvelix-PRIVADA.asc`.
3. Em Settings > Pages, escolha **GitHub Actions** em Source.
4. Envie `pacotes/arvelix.asc` para a `main` e gere a ISO **depois disso**: é ela que leva a chave.

Guarde a chave privada num pendrive fora do computador e apague o arquivo solto. Quem tiver a chave
publica atualizações em nome do Arvelix. Se ela for perdida, os sistemas instalados deixam de receber
atualizações até a pessoa instalar uma chave nova à mão.

## Btrfs e pontos de restauração

O instalador usa Btrfs com `@`, `@home` e `@log`. Antes de mexer em pacotes, o sistema cria um ponto de
restauração (no máximo um a cada 6 horas) e guarda os 5 mais novos. O Timeshift cria mais um por semana.
Para voltar:

1. Sistema ligando: Central Arvelix > Drivers e segurança > Pontos de restauração.
2. Sistema não liga: aperte F4 várias vezes ao iniciar, escolha "Pontos de restauração", entre e use o Timeshift para tornar a volta definitiva.

Os arquivos em `/home` não voltam no tempo. Ponto de restauração não substitui backup.

## Antes de distribuir

- Confira se o nome está livre no INPI. Não use o nome ou o logotipo do Debian como marca do produto.
- Troque `SITE` em `distro.conf`.
- O GRUB fica na pasta `EFI/debian` de propósito: é onde o carregador assinado para Secure Boot procura.
- Programas GPL exigem oferecer o código-fonte; os do Debian estão nos repositórios dele. O grub-btrfs 4.14 (GPL-3) vai incluído.

## Conectar à empresa

Em **Central Arvelix > Conectar à empresa** (auxiliar em `sistema/usr/lib/distro/empresa`):

- **Domínio** Active Directory ou Samba, com `adcli` e `sssd`, baixados só na hora de usar. A senha passa pela
  entrada padrão: não aparece na lista de processos nem é gravada. Se algo falha no meio, tudo é desfeito.
- **Pastas da rede** na lateral do Dolphin, para todos os usuários (`/etc/distro/pastas-da-rede`).
- **GLPI**: agente oficial, com versão e SHA-256 fixos no auxiliar. Para atualizar, mude `GLPI_VERSAO` e `GLPI_SHA256`.

### Vários computadores

**Criar arquivo** gera um `arvelix-empresa.json` com domínio, pastas, GLPI, programas, sites e tema, sem senhas. Em cada máquina,
**Usar arquivo da empresa** mostra o resumo, pede a senha do domínio e aplica tudo. Pelo terminal, com o pedido em JSON
(`{"config": {...}, "computador": "...", "usuario": "...", "senha": "..."}`) na entrada padrão: `sudo /usr/lib/distro/empresa serie`.

## Fotos e licenças

As fotos vêm do Wikimedia Commons, com licenças CC BY e CC BY-SA, e são conferidas pelo SHA-1 na construção.
Os créditos vão em `/usr/share/doc/arvelix-fotos/CREDITOS.txt` e têm de acompanhar qualquer cópia do sistema.

## Publicar a ISO

`./publicar-iso.sh USUARIO PROJETO` envia a ISO mais nova e o SHA-256 dela para o SourceForge
(o GitHub não aceita arquivos de 2 GiB ou mais). Depois do primeiro envio, preencha `BAIXAR` em `distro.conf`
com `https://sourceforge.net/projects/PROJETO/files/latest/download` para o botão aparecer na página.
