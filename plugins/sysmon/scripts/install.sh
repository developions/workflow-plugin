#!/usr/bin/env bash
# system-monitor.sh(CPU·메모리), service-monitor.sh(세션별 서비스 포트), agentmon.sh(세션 상태·창 이동),
# worklog.sh(세션 작업 이력)를 $HOME/.claude/scripts/에 설치한다.
# (agentmon·worklog의 기록 hook은 플러그인 폴더에서 바로 실행되어 설치하지 않는다)
#
# 사용법: install.sh [--alias] [--psmux] [--update-only]
#   --alias        ~/.bashrc에 `sysmon`·`svcmon`·`agentmon`·`worklog` alias를 추가한다 (이미 있으면 그대로 둔다)
#   --psmux        ~/.psmux.conf를 플러그인의 config/psmux.conf로 설정한다
#                  (기존 파일이 다르면 ~/.psmux.conf.bak으로 백업한 뒤 바꾼다)
#   --update-only  설치본이 이미 있는 스크립트만 갱신하고 아무것도 출력하지 않는다 (SessionStart hook용)
#                  ~/.psmux.conf는 건드리지 않는다
#
# 설치본은 임시 파일에 쓴 뒤 이름을 바꿔 교체한다. bash는 실행 중인 스크립트를 조금씩 읽으므로,
# 그 자리에서 덮어쓰면 돌고 있는 모니터가 깨진다. 이름을 바꾸면 실행 중인 모니터는 예전 파일을 계속 읽는다.
#
# 종료 코드: 0 성공·변경 없음, 1 실패

set -u

PLUGIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PSMUX_SRC="$PLUGIN_DIR/config/psmux.conf"
PSMUX_DEST="$HOME/.psmux.conf"
DEST_DIR="$HOME/.claude/scripts"
BASHRC="$HOME/.bashrc"

# 설치할 스크립트와 alias 이름
SCRIPTS="system-monitor.sh service-monitor.sh agentmon.sh worklog.sh"
alias_name() {
    case "$1" in
        system-monitor.sh) printf 'sysmon' ;;
        service-monitor.sh) printf 'svcmon' ;;
        agentmon.sh) printf 'agentmon' ;;
        worklog.sh) printf 'worklog' ;;
    esac
}

add_alias=0
set_psmux=0
update_only=0
for arg in "$@"; do
    case "$arg" in
        --alias) add_alias=1 ;;
        --psmux) set_psmux=1 ;;
        --update-only) update_only=1 ;;
        *) printf '알 수 없는 옵션: %s\n' "$arg" >&2; exit 1 ;;
    esac
done

# $1 원본을 $2로 바꿔 넣는다 (같은 폴더의 임시 파일 → 이름 바꾸기)
replace_file() {
    local tmp="$2.new.$$"
    cp "$1" "$tmp" 2>/dev/null && chmod +x "$tmp" 2>/dev/null && mv -f "$tmp" "$2" 2>/dev/null && return 0
    rm -f "$tmp" 2>/dev/null
    return 1
}

# hook: 설치한 적이 없는 스크립트는 건드리지 않고, 같으면 그대로 둔다. 실패해도 세션을 막지 않는다.
if [[ $update_only -eq 1 ]]; then
    for name in $SCRIPTS; do
        src="$PLUGIN_DIR/scripts/$name"
        dest="$DEST_DIR/$name"
        if [[ -f "$src" && -f "$dest" ]] && ! cmp -s "$src" "$dest"; then
            replace_file "$src" "$dest"
        fi
    done
    exit 0
fi

mkdir -p "$DEST_DIR" || exit 1

for name in $SCRIPTS; do
    src="$PLUGIN_DIR/scripts/$name"
    dest="$DEST_DIR/$name"
    if [[ ! -f "$src" ]]; then
        printf '원본 스크립트가 없습니다: %s\n' "$src" >&2
        exit 1
    fi
    if [[ -f "$dest" ]] && cmp -s "$src" "$dest"; then
        printf '설치본이 이미 최신입니다: %s\n' "$dest"
    else
        if [[ -f "$dest" ]]; then
            cp "$dest" "$dest.bak" || exit 1
            printf '기존 파일을 백업했습니다: %s.bak\n' "$dest"
        fi
        replace_file "$src" "$dest" || { printf '설치하지 못했습니다: %s\n' "$dest" >&2; exit 1; }
        printf '설치했습니다: %s\n' "$dest"
    fi
done

if [[ $add_alias -eq 1 ]]; then
    for name in $SCRIPTS; do
        a=$(alias_name "$name")
        line="alias $a='\"\$HOME/.claude/scripts/$name\"'"
        if [[ -f "$BASHRC" ]] && grep -qE "^[[:space:]]*alias[[:space:]]+$a=" "$BASHRC"; then
            printf '~/.bashrc에 %s alias가 이미 있어 그대로 둡니다.\n' "$a"
        else
            # 파일 끝에 줄바꿈이 없으면 붙여 쓰지 않도록 먼저 넣는다
            if [[ -s "$BASHRC" ]] && [[ -n "$(tail -c1 "$BASHRC")" ]]; then
                printf '\n' >> "$BASHRC"
            fi
            printf '%s\n' "$line" >> "$BASHRC" || exit 1
            printf '~/.bashrc에 alias를 추가했습니다: %s\n' "$line"
        fi
    done
fi

if [[ $set_psmux -eq 1 ]]; then
    if [[ ! -f "$PSMUX_SRC" ]]; then
        printf 'psmux 설정 원본이 없습니다: %s\n' "$PSMUX_SRC" >&2
        exit 1
    fi
    # default-shell에 이 PC의 Git Bash 경로를 넣는다 (cygpath -m / → C:/Program Files/Git/)
    git_root="$(cygpath -m / 2>/dev/null)"
    git_root="${git_root%/}"
    [[ -n "$git_root" ]] || git_root="C:/Program Files/Git"
    git_bash="$git_root/bin/bash.exe"
    # agentmon 단축키·상태줄 명령은 psmux가 PowerShell로 실행하고, 상태줄의 #()는 따옴표로 묶은
    # 경로를 실행하지 못한다. 그래서 공백 없는 짧은 경로(C:/PROGRA~1/...)를 쓴다.
    bash_short="$(cygpath -m -s "$git_bash" 2>/dev/null)"
    [[ -n "$bash_short" && "$bash_short" != *" "* ]] || bash_short="bash"
    scripts_dir="$(cygpath -m -s "$DEST_DIR" 2>/dev/null)"
    [[ -n "$scripts_dir" ]] || scripts_dir="$(cygpath -m "$DEST_DIR" 2>/dev/null)"
    [[ -n "$scripts_dir" ]] || scripts_dir="$DEST_DIR"
    tmp="$(mktemp)" || exit 1
    sed -e "s|__GIT_BASH__|${git_bash}|" -e "s|__BASH_SHORT__|${bash_short}|g" -e "s|__SCRIPTS_DIR__|${scripts_dir}|g" \
        "$PSMUX_SRC" > "$tmp" || { rm -f "$tmp"; exit 1; }
    if [[ -f "$PSMUX_DEST" ]] && cmp -s "$tmp" "$PSMUX_DEST"; then
        printf '~/.psmux.conf가 이미 같은 설정입니다.\n'
        rm -f "$tmp"
    else
        if [[ -f "$PSMUX_DEST" ]]; then
            cp "$PSMUX_DEST" "$PSMUX_DEST.bak" || { rm -f "$tmp"; exit 1; }
            printf '기존 ~/.psmux.conf를 백업했습니다: %s.bak\n' "$PSMUX_DEST"
        fi
        cp "$tmp" "$PSMUX_DEST" || { rm -f "$tmp"; exit 1; }
        rm -f "$tmp"
        printf '~/.psmux.conf를 설정했습니다 (default-shell: %s)\n' "$git_bash"
    fi
fi

exit 0
