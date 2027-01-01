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
| Fotos reais nos papéis de parede | `marca/fotos/` (veja o `LEIA-ME.txt`) |
| Barra de tarefas | `modelos/tema/contents/layouts/` |
| Logotipo e tema padrão (cruzeiro ou arara) | `IDENTIDADE` em `distro.conf` |
| Temas e cores | `marca/temas.conf` e as funções `tema_*` em `marca/gerar-arte.py` |
| Favoritos do menu iniciar | `sistema/etc/xdg/kicker-extra-favoritesrc` |
| App de boas-vindas | `sistema/usr/bin/distro-bem-vindo` |
| Instalador | `sistema/etc/calamares/` e `sistema/usr/lib/distro/instalador` |
| Comandos rodados na construção | `config/hooks/normal/0500-distro.hook.chroot` |
| Um `.deb` seu | coloque em `config/packages.chroot/` |

O que está em `sistema/` é copiado para a raiz do sistema final.

## Btrfs e pontos de restauração

O instalador usa Btrfs com `@`, `@home` e `@log`. Antes de mexer em pacotes, o sistema cria um ponto de
restauração (no máximo um a cada 6 horas) e guarda os 5 mais novos. O Timeshift cria mais um por semana.
Para voltar:

1. Sistema ligando: Bem-vindo > Drivers e segurança > Pontos de restauração.
2. Sistema não liga: aperte F4 várias vezes ao iniciar, escolha "Pontos de restauração", entre e use o Timeshift para tornar a volta definitiva.

Os arquivos em `/home` não voltam no tempo. Ponto de restauração não substitui backup.

## Antes de distribuir

- Confira se o nome está livre no INPI. Não use o nome ou o logotipo do Debian como marca do produto.
- Troque `SITE` em `distro.conf`.
- O GRUB fica na pasta `EFI/debian` de propósito: é onde o carregador assinado para Secure Boot procura.
- Programas GPL exigem oferecer o código-fonte; os do Debian estão nos repositórios dele. O grub-btrfs 4.14 (GPL-3) vai incluído.
