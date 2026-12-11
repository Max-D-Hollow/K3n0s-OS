#!/usr/bin/env bash
# UI de terminal sin dependencias. ANSI puro, pensada para funcionar en una ISO live.

R=$'\033[0m'; B=$'\033[1m'; DIM=$'\033[2m'
CY=$'\033[36m'; GR=$'\033[32m'; YE=$'\033[33m'; RE=$'\033[31m'; MA=$'\033[35m'
CLR=$'\033[2J\033[H'

ui_hr() { printf '%s\n' "${DIM}────────────────────────────────────────────────────────────${R}"; }

ui_banner() {
  printf '%s' "$CLR"
  printf '%s' "$CY"
  cat <<'EOF'
   ██╗  ██╗██████╗ ███╗   ██╗ ██████╗ ███████╗
   ██║ ██╔╝╚════██╗████╗  ██║██╔═████╗██╔════╝
   █████╔╝  █████╔╝██╔██╗ ██║██║██╔██║███████╗
   ██╔═██╗  ╚═══██╗██║╚██╗██║████╔╝██║╚════██║
   ██║  ██╗██████╔╝██║ ╚████║╚██████╔╝███████║
   ╚═╝  ╚═╝╚═════╝ ╚═╝  ╚═══╝ ╚═════╝ ╚══════╝
EOF
  printf '%s' "$R"
  printf '   %sinstalador de entorno Arch · aarch64 · v%s%s\n\n' "$DIM" "${K3N_VERSION:-0.1.0}" "$R"
}

ui_say()  { printf '%s\n' "$*"; }
ui_info() { printf '%s·%s %s\n' "$CY" "$R" "$*"; }
ui_ok()   { printf '%s✓%s %s\n' "$GR" "$R" "$*"; }
ui_warn() { printf '%s!%s %s\n' "$YE" "$R" "$*"; }
ui_err()  { printf '%s✗%s %s\n' "$RE" "$R" "$*" >&2; }
ui_step() { printf '\n%s▸ %s%s\n' "$MA" "$*" "$R"; }
ui_die()  { ui_err "$*"; exit 1; }

ui_ask() { # $1 prompt, $2 default -> REPLY
  local prompt=$1 def=${2:-}
  if [ -n "$def" ]; then
    printf '%s [%s]: ' "$prompt" "$def"
  else
    printf '%s: ' "$prompt"
  fi
  IFS= read -r REPLY || true
  [ -z "$REPLY" ] && REPLY=$def
}

ui_secret() { # $1 prompt -> REPLY
  local prompt=$1
  printf '%s: ' "$prompt"
  IFS= read -rs REPLY || true
  printf '\n'
}

ui_confirm() { # $1 prompt, $2 default(y/n)
  local prompt=$1 def=${2:-n} ans
  while :; do
    printf '%s [%s]: ' "$prompt" "$def"
    IFS= read -r ans || true
    ans=${ans:-$def}
    case $ans in
      y|Y|s|S|si|sí|Sí|SI) return 0 ;;
      n|N|no|No|NO) return 1 ;;
    esac
  done
}

ui_menu() { # $1 prompt, resto opciones -> REPLY índice
  local prompt=$1; shift
  local -a opts=("$@") key rest
  local cur=0 i
  while :; do
    printf '%s' "$CLR"
    printf '%s%s%s\n\n' "$B" "$prompt" "$R"
    for i in "${!opts[@]}"; do
      if (( i == cur )); then
        printf '   %s▸ %s%s\n' "$CY" "${opts[i]}" "$R"
      else
        printf '     %s\n' "${opts[i]}"
      fi
    done
    printf '\n%s  ↑/↓ mover · Enter elegir%s\n' "$DIM" "$R"
    IFS= read -rsn1 key || key=""
    case $key in
      $'\x1b')
        IFS= read -rsn2 -t 0.05 rest || rest=""
        case $rest in
          '[A') (( cur-- )) ;;
          '[B') (( cur++ )) ;;
        esac
        ;;
      '') REPLY=$cur; return 0 ;;
    esac
    (( cur < 0 )) && cur=$(( ${#opts[@]} - 1 ))
    (( cur >= ${#opts[@]} )) && cur=0
  done
}

ui_checklist() { # $1 prompt, resto items -> CHECKED (1/0 por índice)
  local prompt=$1; shift
  local -a items=("$@") key rest
  local cur=0 i
  CHECKED=()
  for i in "${items[@]}"; do CHECKED+=("${UI_CHECKLIST_DEFAULT:-1}"); done
  while :; do
    printf '%s' "$CLR"
    printf '%s%s%s\n\n' "$B" "$prompt" "$R"
    for i in "${!items[@]}"; do
      local mark=" "; [ "${CHECKED[i]}" = 1 ] && mark="${GR}x${R}"
      if (( i == cur )); then
        printf '   %s▸ %s[%s] %s%s\n' "$CY" "" "$mark" "${items[i]}" "$R"
      else
        printf '      [%s] %s\n' "$mark" "${items[i]}"
      fi
    done
    printf '\n%s  ↑/↓ mover · Espacio marcar · Enter confirmar%s\n' "$DIM" "$R"
    IFS= read -rsn1 key || key=""
    case $key in
      $'\x1b')
        IFS= read -rsn2 -t 0.05 rest || rest=""
        case $rest in
          '[A') (( cur-- )) ;;
          '[B') (( cur++ )) ;;
        esac
        ;;
      ' ')
        [ "${CHECKED[cur]}" = 1 ] && CHECKED[cur]=0 || CHECKED[cur]=1
        ;;
      '') return 0 ;;
    esac
    (( cur < 0 )) && cur=$(( ${#items[@]} - 1 ))
    (( cur >= ${#items[@]} )) && cur=0
  done
}

ui_require_tty() {
  [ -t 0 ] && [ -t 1 ] || ui_die "Necesita un terminal interactivo (no uses pipes)."
}
