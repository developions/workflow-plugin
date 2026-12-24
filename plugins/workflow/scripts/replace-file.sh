# replace-file.sh — plan-mark.sh·plan-progress.sh가 source하는 함수. (직접 실행하지 않는다)
#
# replace_file <새 내용 파일> <대상 파일>: 대상의 내용을 통째로 바꾼다. 실패하면 대상은 그대로 두고 1을 돌려준다.
#   같은 폴더에 사본을 다 쓴 뒤 이름을 바꾸므로, 디스크가 차거나 중간에 끊겨도 앞부분만 남은 파일이 생기지 않는다.
#   권한은 대상의 것을 따르고, 심볼릭 링크면 링크는 두고 가리키는 파일을 바꾼다. (readlink -f는 macOS에 없어 쓰지 않는다)
replace_file() {
  local src=$1 dst=$2 link new n=0
  while [ -L "$dst" ] && [ "$n" -lt 20 ]; do
    link=$(readlink "$dst") || return 1
    case $link in /*) dst=$link ;; *) dst="$(dirname "$dst")/$link" ;; esac
    n=$((n + 1))
  done
  [ -w "$dst" ] || return 1
  new=$(mktemp "$dst.XXXXXX" 2> /dev/null) || return 1
  if cp -p "$dst" "$new" 2> /dev/null && cat "$src" 2> /dev/null > "$new" && cmp -s "$src" "$new" && mv -f "$new" "$dst" 2> /dev/null; then return 0; fi
  rm -f "$new"
  return 1
}
