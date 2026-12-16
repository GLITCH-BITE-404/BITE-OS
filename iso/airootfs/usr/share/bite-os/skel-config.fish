if status is-interactive
    starship init fish | source

    command -v direnv &> /dev/null && direnv hook fish | source
    command -v zoxide &> /dev/null && zoxide init fish --cmd cd | source

    alias ls='eza --icons --group-directories-first -1'
    
    alias ff='bash ~/.config/glitch/bin/glitch-fetch.sh'
    alias fastfetch='bash ~/.config/glitch/bin/glitch-fetch.sh'
    
    abbr lg 'lazygit'
    abbr gd 'git diff'
    abbr ga 'git add .'
    abbr gc 'git commit -am'
    abbr gl 'git log'
    abbr gs 'git status'
    abbr gst 'git stash'
    abbr gsp 'git stash pop'
    abbr gp 'git push'
    abbr gpl 'git pull'
    abbr gsw 'git switch'
    abbr gsm 'git switch main'
    abbr gb 'git branch'
    abbr gbd 'git branch -d'
    abbr gco 'git checkout'
    abbr gsh 'git show'

    abbr l 'ls'
    abbr ll 'ls -l'
    abbr la 'ls -a'
    abbr lla 'ls -la'
    abbr tree 'eza --tree --icons --level=2'

    cat ~/.local/state/caelestia/sequences.txt 2> /dev/null

    function mark_prompt_start --on-event fish_prompt
        echo -en "\e]133;A\e\\"
    end
    
    source ~/.config/caelestia/user-config.fish 2> /dev/null

    set -g __glitch_script "$HOME/.config/glitch/bin/glitch-fetch.sh"

    function __glitch_fetch_run
        env $argv bash $__glitch_script
        set -g __glitch_dirty 0
    end

    function __glitch_mark_dirty --on-event fish_postexec
        if test "$argv[1]" = clear
            set -g __glitch_dirty 0
        else
            set -g __glitch_dirty 1
        end
    end

    if test -f $__glitch_script
        __glitch_fetch_run GLITCH_FRESH_ROLL=1
    else
        echo (set_color red)"[!] Master, glitch-fetch.sh not found in bin."(set_color normal)
    end

    set -g __glitch_resize_seq 0
    set -g __glitch_resize_seqfile "/tmp/glitch-resize-$fish_pid.seq"

    function __glitch_on_resize --on-signal WINCH
        set -g __glitch_resize_seq (math $__glitch_resize_seq + 1)
        set -l seq $__glitch_resize_seq
        echo $seq > $__glitch_resize_seqfile
        sh -c "sleep 0.35; [ \"\$(cat $__glitch_resize_seqfile 2>/dev/null)\" = '$seq' ] && kill -USR1 $fish_pid" &
        disown 2>/dev/null
    end

    function __glitch_do_redraw --on-signal SIGUSR1
        if test "$__glitch_dirty" = 0 -a -f $__glitch_script
            clear
            __glitch_fetch_run
        end
        commandline -f repaint
    end
end
