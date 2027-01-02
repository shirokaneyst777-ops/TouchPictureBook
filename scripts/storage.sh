#!/bin/bash
# TouchPictureBook の容量確認と、検証用ビルド生成物の整理。
#   scripts/storage.sh check [想定追加GiB]   空き容量と使用量を表示(削除しない)
#   scripts/storage.sh clean                 検証用DerivedDataだけを削除
# ルール: PROJECT_RULES.md の16章
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
# 削除対象はこの1か所だけ。引数や環境変数では変えられない。
VERIFY_DD="/private/tmp/TouchPictureBook-dd"
XCODE_DD="$HOME/Library/Developer/Xcode/DerivedData"

free_kb() { df -k "$ROOT" | awk 'NR==2 {print $4}'; }
gib() { awk -v k="$1" 'BEGIN {printf "%.1f", k/1048576}'; }

check() {
  local add="${1:-0}" free after level
  [[ "$add" =~ ^[0-9]+$ ]] || { echo "想定追加GiBは整数で指定する" >&2; exit 2; }
  free="$(free_kb)"
  after=$((free - add * 1048576))
  if   [ "$after" -ge $((30 * 1048576)) ]; then level="通常運用"
  elif [ "$after" -ge $((20 * 1048576)) ]; then level="容量に注意して通常運用"
  elif [ "$after" -ge $((15 * 1048576)) ]; then level="一時ファイルを整理し、使用量を監視"
  elif [ "$after" -ge $((10 * 1048576)) ]; then level="大容量作業の必要性と使用量を再評価"
  else level="大容量作業を停止し、整理か軽量作業へ切り替え"
  fi
  echo "空き容量: $(gib "$free") GiB / 作業後の想定: $(gib "$after") GiB"
  echo "判定: $level"
  echo "使用量:"
  du -sh "$ROOT/TouchPictureBook" "$ROOT/.git" 2>/dev/null
  [ -e "$VERIFY_DD" ] && du -sh "$VERIFY_DD"
  local d
  for d in "$XCODE_DD"/TouchPictureBook-*/; do
    [ "$(plutil -extract WorkspacePath raw "$d/info.plist" 2>/dev/null)" = "$ROOT/TouchPictureBook.xcodeproj" ] && du -sh "$d"
  done
  [ "$after" -ge $((10 * 1048576)) ]
}

clean() {
  if [ -L "$VERIFY_DD" ]; then echo "シンボリックリンクのため削除しない: $VERIFY_DD" >&2; exit 1; fi
  if [ ! -e "$VERIFY_DD" ]; then echo "整理対象なし"; return 0; fi
  if [ ! -d "$VERIFY_DD" ] || [ ! -O "$VERIFY_DD" ]; then echo "所有者か種類が想定と違うため削除しない" >&2; exit 1; fi
  if [ "$(plutil -extract WorkspacePath raw "$VERIFY_DD/info.plist" 2>/dev/null)" != "$ROOT/TouchPictureBook.xcodeproj" ]; then
    echo "このプロジェクトの生成物と確認できないため削除しない: $VERIFY_DD" >&2; exit 1
  fi
  if pgrep -f "TouchPictureBook-dd" >/dev/null || lsof 2>/dev/null | grep -qF "$VERIFY_DD"; then
    echo "使用中のため削除しない: $VERIFY_DD" >&2; exit 1
  fi
  local before; before="$(free_kb)"
  rm -rf -- "$VERIFY_DD" || exit 1
  echo "削除: $VERIFY_DD (空き $(gib "$before") → $(gib "$(free_kb)") GiB)"
}

case "${1:-check}" in
  check) check "${2:-0}" ;;
  clean) clean ;;
  *) echo "使い方: scripts/storage.sh [check [想定追加GiB] | clean]" >&2; exit 2 ;;
esac
