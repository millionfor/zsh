#!/usr/bin/env zsh
# =======================================================
# FZF 与 FZF-Tab 下拉列表与智能补全配置
# =======================================================

# 动态探测 bat / batcat 预览工具
if command -v bat &>/dev/null; then
  _BAT_CMD="bat -p --color=always {}"
elif command -v batcat &>/dev/null; then
  _BAT_CMD="batcat -p --color=always {}"
else
  _BAT_CMD="cat {}"
fi

# 动态探测 fd / fdfind 搜索工具
if command -v fd &>/dev/null; then
  _FD_CMD="fd"
elif command -v fdfind &>/dev/null; then
  _FD_CMD="fdfind"
else
  _FD_CMD="find"
fi

alias fzf="fzf --preview \"$_BAT_CMD | head -100\" --height 40%"

# 下拉列表核心参数：--layout=reverse 使列表向下展开形成下拉菜单形式
export FZF_DEFAULT_OPTS="--height 50% --layout=reverse --history=${ZSH_CACHE_DIR:-$OMZ/cache}/fzfhistory"

if [[ "$_FD_CMD" != "find" ]]; then
  export FZF_DEFAULT_COMMAND="$_FD_CMD --hidden --exclude={.git,.idea,.vscode,.sass-cache,node_modules,dist,vendor,cache} --type f"
else
  export FZF_DEFAULT_COMMAND="find . -type f"
fi

export FZF_PREVIEW_COMMAND="bash ${ZSH:-$HOME/.config/zsh}/lib/file_preview.sh {}"

# ----------------- fzf-tab 补全样式定制 (下拉菜单形式) -----------------
zstyle ':completion:complete:*:options' sort false
# `vim ` 或 `vim /目录/` 使用同一个文件选择器，其他情况保留原补全。
_vim_file_tab() {
  emulate -L zsh
  local dir=. editor=${LBUFFER%%[[:blank:]]*}
  local -a tokens=("${(@z)LBUFFER}")
  if [[ -z $RBUFFER && $LBUFFER =~ '^(vim|nvim)[[:blank:]]+$' ]]; then
    : # 默认列出当前目录
  elif [[ -z $RBUFFER && ( $editor == vim || $editor == nvim ) && $#tokens == 2 && $LBUFFER != *[[:blank:]] ]]; then
    dir=${(Q)tokens[2]}
    if [[ $dir != /* || ! -d $dir ]]; then
      zle fzf-tab-complete
      return
    fi
  else
    zle fzf-tab-complete
    return
  fi
  local -a files=("$dir"/*(N-.:t))
  local file
  if (( ! $#files )); then
    zle -M '该目录没有可选文件'
    return
  fi
  if file=$(builtin cd -q -- "$dir" || exit 1
    printf '%s\0' "${files[@]}" | FZF_DEFAULT_OPTS= FZF_DEFAULT_OPTS_FILE= command fzf \
      --read0 --print0 --height=50% --layout=reverse --no-multi \
      --preview='bash "${ZSH:-$HOME/.config/zsh}/lib/file_preview.sh" ./{} --pane' \
      --preview-window=right:50%:wrap:hidden \
      --bind='focus:transform(bash "${ZSH:-$HOME/.config/zsh}/lib/file_preview.sh" ./{} --action),zero:hide-preview' \
      --bind='up:up,down:down,tab:accept'); then
    file=${file%$'\0'}
    [[ $dir != . ]] && file=${dir%/}/$file
    [[ $file == -* || $file == +* ]] && file=./$file
    LBUFFER="$editor ${(q)file}"
    zle .accept-line
  else
    zle reset-prompt
  fi
}
if [[ -o interactive ]]; then
  zle -N _vim_file_tab
  bindkey '^I' _vim_file_tab
fi
zstyle ':fzf-tab:complete:_zlua:*' query-string input
zstyle ':completion:*:*:*:*:processes' command "ps -u $USER -o pid,user,comm -w -w"
zstyle ':fzf-tab:complete:(kill|ps):argument-rest' fzf-preview 'ps --pid=$word -o cmd --no-headers -w -w'
zstyle ':fzf-tab:complete:(kill|ps):argument-rest' fzf-flags --preview-window=down:3:wrap
zstyle ':fzf-tab:complete:systemctl-*:*' fzf-preview 'SYSTEMD_COLORS=1 systemctl status $word'
zstyle ':fzf-tab:complete:(\\|)run-help:*' fzf-preview 'run-help $word'
zstyle ':fzf-tab:complete:(\\|*/|)man:*' fzf-preview 'man $word'
zstyle ':fzf-tab:complete:git-(add|diff|restore):*' fzf-preview 'git diff --color=always $word'
zstyle ':fzf-tab:complete:git-log:*' fzf-preview 'git log --color=always $word'
zstyle ':fzf-tab:complete:git-show:*' fzf-preview 'git show --color=always $word'
zstyle ':fzf-tab:complete:git-checkout:*' fzf-preview '[ -f "$realpath" ] && git diff --color=always $word || git log --color=always $word'

# 通用文件与目录预览 (调用优化后的 file_preview.sh，兼容 macOS 与 Linux)
zstyle ':fzf-tab:complete:*:*' fzf-preview 'bash ${ZSH:-$HOME/.config/zsh}/lib/file_preview.sh ${(Q)realpath}'

export LESSOPEN="| bash ${ZSH:-$HOME/.config/zsh}/lib/file_preview.sh %s"
