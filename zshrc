# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:$HOME/.local/bin:/usr/local/bin:$PATH

# Path to your Oh My Zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# Adiciona o diretório local de binários do usuário ao PATH
# Isso permite que scripts instalados via pip/pipx sejam encontrados
export PATH="$HOME/.local/bin:$PATH"

export GOPATH="$HOME/10-19_dev/13_infra/13.02_go"
export PATH="$GOPATH/bin:$PATH"

# fzf com paleta Stratus (11.06_visual-identity/design-system.md)
export FZF_DEFAULT_OPTS="\
  --border=rounded --pointer='▌' --marker='+' --prompt='> ' --info=inline-right \
  --color=fg:#7A90A8,bg:-1,hl:#6BA3E8 \
  --color=fg+:#C8D4E3,bg+:#1B2637,hl+:#6BA3E8,gutter:-1 \
  --color=info:#4A5A70,prompt:#6BA3E8,pointer:#45C4C4,marker:#7ABF8A \
  --color=spinner:#45C4C4,header:#8B6FBE,border:#293849,query:#C8D4E3"

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time Oh My Zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
ZSH_THEME="powerlevel10k/powerlevel10k"

# Set list of themes to pick from when loading at random
# Setting this variable when ZSH_THEME=random will cause zsh to load
# a theme from this variable instead of looking in $ZSH/themes/
# If set to an empty array, this variable will have no effect.
# ZSH_THEME_RANDOM_CANDIDATES=( "robbyrussell" "agnoster" )

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
# HYPHEN_INSENSITIVE="true"

# Uncomment one of the following lines to change the auto-update behavior
# zstyle ':omz:update' mode disabled  # disable automatic updates
# zstyle ':omz:update' mode auto      # update automatically without asking
# zstyle ':omz:update' mode reminder  # just remind me to update when it's time

# Uncomment the following line to change how often to auto-update (in days).
# zstyle ':omz:update' frequency 13

# Uncomment the following line if pasting URLs and other text is messed up.
# DISABLE_MAGIC_FUNCTIONS="true"

# Uncomment the following line to disable colors in ls.
# DISABLE_LS_COLORS="true"

# Uncomment the following line to disable auto-setting terminal title.
# DISABLE_AUTO_TITLE="true"

# Uncomment the following line to enable command auto-correction.
# ENABLE_CORRECTION="true"

# Uncomment the following line to display red dots whilst waiting for completion.
# You can also set it to another string to have that shown instead of the default red dots.
# e.g. COMPLETION_WAITING_DOTS="%F{yellow}waiting...%f"
# Caution: this setting can cause issues with multiline prompts in zsh < 5.7.1 (see #5765)
# COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
# DISABLE_UNTRACKED_FILES_DIRTY="true"

# Uncomment the following line if you want to change the command execution time
# stamp shown in the history command output.
# You can set one of the optional three formats:
# "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
# or set a custom format using the strftime function format specifications,
# see 'man strftime' for details.
# HIST_STAMPS="mm/dd/yyyy"

# Would you like to use another custom folder than $ZSH/custom?
# ZSH_CUSTOM=/path/to/new-custom-folder

# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
plugins=(git vi-mode zsh-autosuggestions zsh-syntax-highlighting)

# vi-mode: o plugin copia cada delete/yank para o clipboard do sistema, o que
# apagaria o que foi copiado no navegador; desligado. Esc vira normal mode em 100 ms.
VI_MODE_DISABLE_CLIPBOARD=true
KEYTIMEOUT=10
# Cursor em barra no insert e em bloco no normal e no visual, como no vim
VI_MODE_SET_CURSOR=true
VI_MODE_CURSOR_VISUAL=2

source $ZSH/oh-my-zsh.sh

# fzf (Ctrl+R histórico, Ctrl+T arquivos, Alt+C diretórios) e zoxide (z, zi).
# Depois do oh-my-zsh para o fzf sobrescrever o Ctrl+R do vi-mode; ambos só ativam se instalados.
command -v fzf >/dev/null && source <(fzf --zsh)
command -v zoxide >/dev/null && eval "$(zoxide init zsh)"

# Setas desligadas na linha de comando para forçar o vim. O menu do Tab continua
# aceitando setas. Sem o bind a seta viraria Esc + "[A", por isso o aviso.
warn-arrow-key() { zle -M 'setas desligadas: Esc e k/j (ou Ctrl+P/N) no histórico, Ctrl+E aceita a sugestão' }
zle -N warn-arrow-key
ZSH_AUTOSUGGEST_IGNORE_WIDGETS+=(warn-arrow-key)
for keymap in viins vicmd visual; do
  for key in '^[[A' '^[[B' '^[[C' '^[[D' '^[OA' '^[OB' '^[OC' '^[OD' \
             '^[[1;5A' '^[[1;5B' '^[[1;5C' '^[[1;5D'; do
    bindkey -M $keymap $key warn-arrow-key
  done
done
unset keymap key

# User configuration

# export MANPATH="/usr/local/man:$MANPATH"

# You may need to manually set your language environment
# export LANG=en_US.UTF-8

# Preferred editor for local and remote sessions
# if [[ -n $SSH_CONNECTION ]]; then
#   export EDITOR='vim'
# else
#   export EDITOR='nvim'
# fi

# Compilation flags
# export ARCHFLAGS="-arch $(uname -m)"

# Set personal aliases, overriding those provided by Oh My Zsh libs,
# plugins, and themes. Aliases can be placed here, though Oh My Zsh
# users are encouraged to define aliases within a top-level file in
# the $ZSH_CUSTOM folder, with .zsh extension. Examples:
# - $ZSH_CUSTOM/aliases.zsh
# - $ZSH_CUSTOM/macos.zsh
# For a full list of active aliases, run `alias`.
#
# Example aliases
# alias zshconfig="mate ~/.zshrc"
# alias ohmyzsh="mate ~/.oh-my-zsh"

# TERM=xterm-kitty apenas para ranger — habilita Kitty Graphics Protocol sem afetar o TERM global.
alias ranger='TERM=xterm-kitty ranger'

# Zed: inicia o servidor em modo normal antes de chamar o CLI para evitar hang no X11
zed() {
    local socket="$HOME/.local/share/zed/zed-stable.sock"
    if [[ ! -S "$socket" ]]; then
        "$HOME/.local/zed.app/libexec/zed-editor" > /dev/null 2>&1 &
        local i=0
        until [[ -S "$socket" ]] || (( i++ >= 30 )); do sleep 0.5; done
    fi
    "$HOME/.local/bin/zed" "$@"
}

# --- Johnny Decimal ---

# Navega para qualquer diretório JD pelo ID numérico (ex: cj 11.01)
cj() {
    local target
    target=$(find "$HOME" -maxdepth 4 -type d -name "${1}*" 2>/dev/null | head -1)
    [[ -n "$target" ]] && cd "$target" || echo "JD: ID '$1' não encontrado"
}

# Cria um novo projeto no local correto do JD com numeração automática
# Uso: jd-new <categoria> <nome>  ex: jd-new 11 meu-projeto
jd-new() {
    local category="$1"
    local name="$2"

    if [[ -z "$category" || -z "$name" ]]; then
        echo "Uso: jd-new <categoria> <nome>  ex: jd-new 11 meu-projeto"
        return 1
    fi

    local parent
    parent=$(find "$HOME" -maxdepth 2 -type d -name "${category}_*" 2>/dev/null | head -1)

    if [[ -z "$parent" ]]; then
        echo "JD: categoria '${category}' não encontrada"
        return 1
    fi

    local last_id
    last_id=$(find "$parent" -maxdepth 1 -type d -name "${category}.*" 2>/dev/null \
        | sed "s|.*/${category}\\.\\([0-9]*\\).*|\\1|" | sort -n | tail -1)
    local next_id=$(( ${last_id:-0} + 1 ))
    local padded
    printf -v padded "%02d" "$next_id"

    local new_dir="${parent}/${category}.${padded}_${name}"
    mkdir -p "$new_dir" && cd "$new_dir" && echo "✓ Criado: $new_dir"
}

alias jd-dev="cd $HOME/10-19_dev"
alias jd-inbox="cd $HOME/00-09_meta/01_inbox/01.01_inbox"
alias jd-docs="cd $HOME/30-39_conhecimento/32_documentos/32.01_docs"
alias jd-ref="cd $HOME/30-39_conhecimento/33_referencias"
alias jd-acad="cd $HOME/20-29_academico"
alias jd-arquivo="cd $HOME/90-99_arquivo"

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh
