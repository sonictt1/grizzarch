#
# ~/.bash_profile
#

[[ -f ~/.bashrc ]] && . ~/.bashrc

# Auto-start Sway on TTY1
if [[ -z $WAYLAND_DISPLAY && $(tty) = /dev/tty1 ]]; then
    exec sway
fi
