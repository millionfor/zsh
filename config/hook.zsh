# auto update the terminal name
_apply_preexec_hook() {
    preexec_hook() { _cmd=($(echo $2)); print -n "\e]2;${(q)_cmd[1]}\a"; }
    add-zsh-hook -Uz preexec preexec_hook
}

# auto to last pwd & notify terminal of cwd
_apply_chpwd_hook() {
    chpwd_hook() {
        echo "$PWD" > "$OMZ/cache/currentdir"
        # 发送 OSC 7 和 OSC 1337 通知 iTerm2 当前命令行的工作目录
        local hostname="${HOST:-$(hostname 2>/dev/null || echo localhost)}"
        printf '\e]7;file://%s%s\a\e]1337;CurrentDir=%s\a' "$hostname" "$PWD" "$PWD"
    }
    add-zsh-hook -Uz chpwd chpwd_hook

    # 仅在初始启动目录为 HOME 时才自动恢复上次工作目录
    # 如果 iTerm2 分屏已经给子进程指定了特定目录（不等于 HOME），则尊重光标所在分屏目录，不强制跳转
    if [[ "$PWD" == "$HOME" ]]; then
        currentdir=$(cat "$OMZ/cache/currentdir" 2>/dev/null)
        [[ -n "$currentdir" && -d "$currentdir" ]] && cd "$currentdir"
    fi

    # 初次进入终端时向 iTerm2 上报一次当前目录
    local hostname="${HOST:-$(hostname 2>/dev/null || echo localhost)}"
    printf '\e]7;file://%s%s\a\e]1337;CurrentDir=%s\a' "$hostname" "$PWD" "$PWD"
}

[ "$_OMZ_APPLY_PREEXEC_HOOK" != "false" ] && _apply_preexec_hook
[ "$_OMZ_APPLY_CHPWD_HOOK" != "false" ] && _apply_chpwd_hook

