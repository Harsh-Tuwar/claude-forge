#!/bin/bash
# Claude Code status line, calm by default:
#   Opus 5.5 medium · claude-forge (main) · ━━━━────── 145k 36% · 5h 7% · 7d 34%
# Default text color for what you read, gray for the rest, color only for warnings
# (>=50% amber, >=70% red). Mode badges show only when not the default.
# bash builtins only (no jq/sed/awk), bash 3.2 safe. stdin = session JSON.
CFG="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
IN=""; [ -t 0 ] || IFS= read -r -d '' -t 1 IN
S='[[:space:]]*'
G=$'\033[38;5;243m'; A=$'\033[38;5;130m'; R=$'\033[38;5;124m'; X=$'\033[0m'  # gray 4.5:1 on white; amber; red
num() { [[ $2 =~ \"$1\"$S:$S([0-9]+) ]] && REPLY=${BASH_REMATCH[1]} || REPLY=-1; }
str() { [[ $2 =~ \"$1\"$S:$S\"([^\"]*)\" ]] && REPLY=${BASH_REMATCH[1]} || REPLY=""; }
# value inside object $1 (one level of nesting allowed), key $2, numeric
in_num() { [[ $IN =~ \"$1\"$S:$S\{([^{}]*\{[^{}]*\})*[^{}]*\"$2\"$S:$S([0-9]+) ]] && REPLY=${BASH_REMATCH[2]} || REPLY=-1; }
lvl() { if [ $1 -ge 70 ]; then REPLY=$R; elif [ $1 -ge 50 ]; then REPLY=$A; else REPLY=$G; fi; }
OUT=""; add() { OUT="$OUT${OUT:+ ${G}·${X} }$1"; }

# model + effort (+ fast)
str display_name "$IN"; M=$REPLY
[[ $IN =~ \"effort\"$S:$S\{[^}]*\"level\"$S:$S\"([a-z]+)\" ]] && E=${BASH_REMATCH[1]} || E=""
[[ $IN =~ \"fast_mode\"$S:${S}true ]] && E="${E:+$E }fast"
[ -n "$M" ] && add "$M${E:+ ${G}${E}${X}}"

# folder (branch): read .git/HEAD directly, walking up; worktrees have a .git file
str current_dir "$IN"; D=${REPLY:-$PWD}
if [ -n "$D" ]; then
  B=""; d=$D
  while [ -n "$d" ]; do
    if [ -d "$d/.git" ]; then h="$d/.git/HEAD"; break
    elif [ -f "$d/.git" ]; then IFS= read -r l < "$d/.git"; h="${l#gitdir: }"; [[ $h == /* ]] || h="$d/$h"; h="$h/HEAD"; break; fi
    d=${d%/*}
  done
  if [ -n "$d" ] && [ -f "$h" ]; then
    IFS= read -r l < "$h"
    if [[ $l == "ref: refs/heads/"* ]]; then B=${l#ref: refs/heads/}; else B=${l:0:7}; fi
  fi
  add "${D##*/}${B:+ ${G}(${B})${X}}"
fi

# context: thin 10-cell bar + tokens + %
if [[ $IN == *'"context_window"'* ]]; then
  in_num context_window used_percentage; P=$REPLY
  U=0; for k in input_tokens cache_creation_input_tokens cache_read_input_tokens; do in_num current_usage $k; [ $REPLY -gt 0 ] && U=$((U + REPLY)); done
  if [ $P -lt 0 ]; then num context_window_size "$IN"; [ $REPLY -gt 0 ] && P=$((U * 100 / REPLY)); fi
  if [ $P -ge 0 ]; then
    lvl $P; c=$REPLY; n=$(((P + 5) / 10)); [ $n -gt 10 ] && n=10
    on=""; off=""; i=0; while [ $i -lt 10 ]; do if [ $i -lt $n ]; then on="${on}━"; else off="${off}─"; fi; i=$((i + 1)); done
    t=""; if [ $U -ge 1000000 ]; then t="$((U / 1000000)).$((U % 1000000 / 100000))M "; elif [ $U -ge 1000 ]; then t="$((U / 1000))k "; fi
    add "${c}${on}${G}${off}${X} ${G}${t}${X}${c}${P}%${X}"
  fi
fi

# plan usage limits; red/amber when high
for w in five_hour:5h seven_day:7d; do
  in_num ${w%%:*} used_percentage; [ $REPLY -lt 0 ] && continue
  v=$REPLY; lvl $v; add "${G}${w#*:}${X} ${REPLY}${v}%${X}"
done

# mode badges, only when not the default
shopt -s nocasematch
flag() { REPLY=""; [ -f "$1" ] && [ ! -L "$1" ] || return 1; local l; IFS= read -r l < "$1"; l=${l//[^A-Za-z0-9-]/}; REPLY=${l:0:64}; }
SID=""; [[ $IN =~ \"session_id\"$S:$S\"([A-Za-z0-9_-]{1,128})\" ]] && SID=${BASH_REMATCH[1]}
F="$CFG/.caveman-active"; [ -n "$SID" ] && [ -f "$CFG/.caveman-sessions/$SID.mode" ] && F="$CFG/.caveman-sessions/$SID.mode"
if flag "$F"; then
  case "$REPLY" in
    ultracave|ultra) add "${G}ultracave$X" ;;
    megacave|wenyan|wenyan-lite|wenyan-full|wenyan-ultra) add "${G}megacave$X" ;;
    commit|review|compress) add "${G}caveman:$REPLY$X" ;;
  esac
else add "${G}caveman off$X"; fi
if flag "$CFG/.ponytail-active"; then
  case "$REPLY" in ultra) add "${G}ponytail ultra$X" ;; lite) add "${G}ponytail lite$X" ;; esac
fi

printf '%s' "$OUT"
