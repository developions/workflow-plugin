#!/usr/bin/env bash
# system-monitor.sh를 $HOME/.claude/scripts/에 설치한다.
#
# 사용법: install.sh [--alias] [--update-only]
#   --alias        ~/.bashrc에 `sysmon` alias를 추가한다 (이미 있으면 그대로 둔다)
#   --update-only  설치본이 이미 있을 때만 갱신하고 아무것도 출력하지 않는다 (SessionStart hook용)
#
# 종료 코드: 0 성공·변경 없음, 1 실패

set -u

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/system-monitor.sh"
DEST_DIR="$HOME/.claude/scripts"
DEST="$DEST_DIR/system-monitor.sh"
BASHRC="$HOME/.bashrc"
ALIAS_LINE="alias sysmon='\"\$HOME/.claude/scripts/system-monitor.sh\"'"

add_alias=0
update_only=0
for arg in "$@"; do
    case "$arg" in
        --alias) add_alias=1 ;;
        --update-only) update_only=1 ;;
        *) printf '알 수 없는 옵션: %s\n' "$arg" >&2; exit 1 ;;
    esac
done

if [[ ! -f "$SRC" ]]; then
    [[ $update_only -eq 1 ]] && exit 0
    printf '원본 스크립트가 없습니다: %s\n' "$SRC" >&2
    exit 1
fi

# hook: 설치한 적이 없으면 건드리지 않고, 같으면 그대로 둔다. 실패해도 세션을 막지 않는다.
if [[ $update_only -eq 1 ]]; then
    if [[ -f "$DEST" ]] && ! cmp -s "$SRC" "$DEST"; then
        cp "$SRC" "$DEST" 2>/dev/null && chmod +x "$DEST" 2>/dev/null
    fi
    exit 0
fi

mkdir -p "$DEST_DIR" || exit 1

if [[ -f "$DEST" ]] && cmp -s "$SRC" "$DEST"; then
    printf '설치본이 이미 최신입니다: %s\n' "$DEST"
else
    if [[ -f "$DEST" ]]; then
        cp "$DEST" "$DEST.bak" || exit 1
        printf '기존 파일을 백업했습니다: %s.bak\n' "$DEST"
    fi
    cp "$SRC" "$DEST" || exit 1
    printf '설치했습니다: %s\n' "$DEST"
fi
chmod +x "$DEST"

if [[ $add_alias -eq 1 ]]; then
    if [[ -f "$BASHRC" ]] && grep -qE '^[[:space:]]*alias[[:space:]]+sysmon=' "$BASHRC"; then
        printf '~/.bashrc에 sysmon alias가 이미 있어 그대로 둡니다.\n'
    else
        # 파일 끝에 줄바꿈이 없으면 붙여 쓰지 않도록 먼저 넣는다
        if [[ -s "$BASHRC" ]] && [[ -n "$(tail -c1 "$BASHRC")" ]]; then
            printf '\n' >> "$BASHRC"
        fi
        printf '%s\n' "$ALIAS_LINE" >> "$BASHRC" || exit 1
        printf '~/.bashrc에 alias를 추가했습니다: %s\n' "$ALIAS_LINE"
    fi
fi

exit 0
