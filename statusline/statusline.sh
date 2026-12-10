#!/bin/bash
# Claude Code status line: [CAVEMAN] [PONYTAIL] badges left, context tokens + % right,
# colored by usage (green <50%, yellow <80%, red >=80%). stdin = session JSON.
# Zero forks on the normal path: bash builtins only (no jq/sed/awk/subshells). bash 3.2 safe.
CFG="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
IN=""; [ -t 0 ] || IFS= read -r -d '' -t 1 IN
S='[[:space:]]*'
num() { [[ $2 =~ \"$1\"$S:$S([0-9]+) ]] && REPLY=${BASH_REMATCH[1]} || REPLY=0; }

shopt -s nocasematch  # flag values match case-insensitively (bash 3.2 has no ${x,,})
# first line of a regular (non-symlink) file, only [A-Za-z0-9-], max 64 chars
flag() {
  REPLY=""; [ -f "$1" ] && [ ! -L "$1" ] || return 1
  local l; IFS= read -r l < "$1"; l=${l//[^A-Za-z0-9-]/}; REPLY=${l:0:64}
}

LEFT=""; LEN=0
add() { local b; printf -v b '\033[38;5;%sm[%s]\033[0m' "$1" "$2"; LEFT="$LEFT${LEFT:+ }$b"; LEN=$((LEN + ${#2} + 2 + (LEN > 0))); }

# caveman: per-session mode file, else the machine-wide flag
SID=""; [[ $IN =~ \"session_id\"$S:$S\"([A-Za-z0-9_-]{1,128})\" ]] && SID=${BASH_REMATCH[1]}
F="$CFG/.caveman-active"; [ -n "$SID" ] && [ -f "$CFG/.caveman-sessions/$SID.mode" ] && F="$CFG/.caveman-sessions/$SID.mode"
if flag "$F"; then
  case "$REPLY" in
    caveman|lite|full) add 172 CAVEMAN ;;
    ultracave|ultra) add 172 ULTRACAVE ;;
    megacave|wenyan|wenyan-lite|wenyan-full|wenyan-ultra) add 172 MEGACAVE ;;
    commit) add 172 CAVEMAN:COMMIT ;; review) add 172 CAVEMAN:REVIEW ;; compress) add 172 CAVEMAN:COMPRESS ;;
  esac
fi
# ponytail
if flag "$CFG/.ponytail-active"; then
  case "$REPLY" in ''|full) add 108 PONYTAIL ;; ultra) add 173 PONYTAIL:ULTRA ;; lite) add 108 PONYTAIL:LITE ;; esac
fi

# context window
num context_window_size "$IN"; SIZE=$REPLY
CU=${IN#*\"current_usage\"}; USED=0
if [ "$CU" != "$IN" ]; then
  for k in input_tokens cache_creation_input_tokens cache_read_input_tokens; do num $k "$CU"; USED=$((USED + REPLY)); done
fi
PCT=-1
if [[ $IN =~ \"used_percentage\"$S:$S([0-9]+) ]]; then PCT=${BASH_REMATCH[1]}
elif [ "$SIZE" -gt 0 ]; then PCT=$((USED * 100 / SIZE)); fi

h() { if [ $1 -ge 1000000 ]; then local d=$(($1 % 1000000 / 100000)); REPLY="$(($1 / 1000000))"; [ $d -gt 0 ] && REPLY="$REPLY.$d"; REPLY="${REPLY}M"
      elif [ $1 -ge 1000 ]; then REPLY="$(($1 / 1000))k"; else REPLY=$1; fi; }
RIGHT=""; RLEN=0
if [ $PCT -ge 0 ]; then
  if [ $PCT -ge 80 ]; then C=196; elif [ $PCT -ge 50 ]; then C=214; else C=114; fi
  P="($PCT%)"; printf -v RIGHT '\033[38;5;%sm%s\033[0m' $C "$P"; RLEN=${#P}
  if [ $USED -gt 0 ] && [ $SIZE -gt 0 ]; then
    h $USED; T=$REPLY; h $SIZE; T="$T/$REPLY"
    printf -v RIGHT '\033[1;38;5;%sm%s\033[0m %s' $C "$T" "$RIGHT"; RLEN=$((${#T} + 1 + RLEN))
  fi
fi

COLS=${COLUMNS:-0}
if [ -n "$RIGHT" ] && [ $COLS -gt 0 ]; then
  PAD=$((COLS - LEN - RLEN - 4)) # ponytail: 4-col margin for Claude Code's own padding; tune if it wraps
  [ $PAD -lt 1 ] && PAD=1
  printf '%s%*s%s' "$LEFT" $PAD "" "$RIGHT"
else
  printf '%s%s%s' "$LEFT" "${LEFT:+${RIGHT:+ }}" "$RIGHT"
fi
