set -gx MAKEFLAGS -j(nproc)
set -gx C_INCLUDE_PATH ~/code/c/lib

if status is-interactive
    # Light mode: switch this foot window to its light colours
    if command -q dconf; and test "$(dconf read /org/gnome/desktop/interface/color-scheme 2>/dev/null)" = "'prefer-light'"
        set -l term (ps -o ppid= -p $fish_pid | string trim)
        test "$(ps -o comm= -p $term)" = foot; and kill -USR2 $term
    end

    function fish_greeting
        echo -n ''
        set_color --reverse --bold
        echo -n ' welcome ~ '
        set_color normal
        echo -n ''
        set_color 555
        echo '  '(date '+%a %d/%m  %H:%M')
        set_color normal
        echo
    end

    fish_vi_key_bindings
    fzf --fish | source   # after the vi bindings, which reset them; Ctrl+R stays history-pager
    bind -M insert ctrl-r history-pager

    # Helix-style normal mode: w/b/e select, d/c/y act on the selection (or the character)
    function __hx_word -a key
        set -l b (commandline | string collect)
        set -l c (commandline -C)
        set -l n (string length -- "$b")
        set -g __fish_vi_count
        set -g __hx_anchor $c
        set -g __hx_head $c
        test $n -gt 0; or return
        set -l run '(?:\w+|[^\w\s]+)'
        string match -qr '[WBE]' -- $key; and set run '(?:\S+)'
        # two characters that don't belong to the same word
        set -l edge "^(?!$run\\z)(?s:..)\\z"
        switch $key
            case w W e E
                set -l two (string sub -s (math $c + 1) -l 2 -- "$b" | string collect)
                set -l skip '\S\z'
                string match -q e -- (string lower $key); and set skip '^\S'
                string match -qr -- $edge "$two"; and string match -qr -- $skip "$two"; and set c (math $c + 1)
                set -l re "^$run?\\s*"
                string match -q e -- (string lower $key); and set re "^\\s*$run?"
                set -l m (string match -r -- $re (string sub -s (math $c + 1) -- "$b" | string collect) | string collect)
                set -g __hx_anchor $c
                set -g __hx_head (math "max($c, $c + "(string length -- "$m")" - 1)")
            case b B
                test $c -gt 0; or return
                set -l two (string sub -s $c -l 2 -- "$b" | string collect)
                string match -qr -- $edge "$two"; and string match -qr '\S\z' -- "$two"; and set c (math $c - 1)
                set -l m (string match -r -- "$run?\\s*\\z" (string sub -l (math $c + 1) -- "$b" | string collect) | string collect)
                set -g __hx_anchor $c
                set -g __hx_head (math "max(0, $c + 1 - "(string length -- "$m")")")
        end
    end
    function __hx_select # nothing selected: take the character under the cursor
        test -n "$(commandline -s)"; or commandline -f begin-selection
    end
    function __hx_unselect
        test -z "$(commandline -s)"; or commandline -f end-selection
    end
    function __hx_edge -a side # go to the start (-B) or end (-E) of the selection
        test -n "$(commandline -s)"; and commandline -C (commandline $side)
    end
    # vim's d…/c…/y… sequences would make those keys wait for more
    for seq in (bind --preset -M default | string match -rg '^bind --preset (?:-m \w+ )?([dcy],\S+) ')
        bind --preset -e -- (string unescape -- $seq)
    end
    # every other movement or edit drops the selection first
    for key in left right home end h l 0 \$ ^ f t F T p P u I A o O escape
        bind --preset -M default $key 2>/dev/null | string match -r '^bind --preset (?!-M).*' | string replace -r '^bind --preset ((?:-m \w+ )?\S+) ' 'bind $1 end-selection ' | source
    end
    # an unconditional end-selection would end the history search: k/up only reached one entry
    for key in up down j k
        bind --preset -M default $key 2>/dev/null | string match -r '^bind --preset (?!-M).*' | string replace -r '^bind --preset ((?:-m \w+ )?\S+) ' 'bind $1 __hx_unselect ' | source
    end
    for key in w W b B e E
        bind $key end-selection "__hx_word $key; commandline -C \$__hx_anchor" begin-selection 'commandline -C $__hx_head'
        bind -M visual $key "__hx_word $key; commandline -C \$__hx_head"
    end
    for mode in default visual
        bind -M $mode -m default d __hx_select kill-selection end-selection repaint-mode
        bind -M $mode -m insert c 'set fish_cursor_end_mode exclusive' __hx_select kill-selection end-selection repaint-mode
        bind -M $mode -m default y __hx_select 'set -g __hx_head (math (commandline -E) - 1)' fish_vi_yank_selection end-selection 'commandline -C $__hx_head' repaint-mode
        bind -M $mode x beginning-of-line begin-selection end-of-line
    end
    bind -m visual v __hx_select repaint-mode
    bind -m insert i '__hx_edge -B' end-selection repaint-mode
    bind -m insert a 'set fish_cursor_end_mode exclusive' 'test -n "$(commandline -s)"; and __hx_edge -E; or commandline -f forward-single-char' end-selection repaint-mode
    bind ';' end-selection
    bind U end-selection redo
    bind g,h end-selection beginning-of-line
    bind g,l end-selection end-of-line

    set -g fish_cursor_default block
    set -g fish_cursor_insert line
    set -g fish_cursor_replace_one underscore
    set -g fish_cursor_visual block
    function fish_mode_prompt
    end # starship shows the mode

    # Aliases live in ~/.bashrc only
    for line in (string match -r '^alias \S+=.*' < ~/.bashrc)
        eval $line
    end

    function f
        set -l tmp (mktemp -t yazi-cwd.XXXXXX)
        yazi $argv --cwd-file="$tmp"
        if read -z cwd <$tmp; and test -n "$cwd"; and test "$cwd" != "$PWD"
            cd -- $cwd
        end
        rm -f -- $tmp
    end

    function cc # same as in ~/.bashrc
        set -l src
        for a in $argv
            switch $a
                case -o '-o*' -c -S -E
                    set src
                    break
                case '*.c'
                    test -z "$src"; and set src $a
            end
        end
        if test -n "$src"
            command cc -Wall -Wextra $argv -o (string replace -r '\.c$' '' -- $src)
        else
            command cc -Wall -Wextra $argv
        end
    end

    test -f ~/.cache/noctalia/starship.toml; and set -gx STARSHIP_CONFIG ~/.cache/noctalia/starship.toml   # rendered by Noctalia from noctalia/templates/starship.toml
    starship init fish | source
end
