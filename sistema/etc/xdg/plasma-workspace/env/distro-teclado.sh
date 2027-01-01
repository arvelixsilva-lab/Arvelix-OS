# Sem isto o Wayland começaria com teclado americano. Usa o que foi escolhido na instalação.
if [ -r /etc/default/keyboard ]; then
    . /etc/default/keyboard
    [ -z "$XKBLAYOUT" ] || export XKB_DEFAULT_LAYOUT="$XKBLAYOUT"
    [ -z "$XKBVARIANT" ] || export XKB_DEFAULT_VARIANT="$XKBVARIANT"
    [ -z "$XKBMODEL" ] || export XKB_DEFAULT_MODEL="$XKBMODEL"
    [ -z "$XKBOPTIONS" ] || export XKB_DEFAULT_OPTIONS="$XKBOPTIONS"
fi
