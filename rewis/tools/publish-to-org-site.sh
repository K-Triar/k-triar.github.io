#!/usr/bin/env bash
# rewis の main を、Org の K-Triar/k-triar.github.io リポジトリの rewis/ フォルダへ写して push する。
# これで https://k-triar.github.io/rewis/ が更新される（Org 側の GitHub Pages が配信する）。
#
# 使い方（rewis で main を commit したあと）:
#   bash tools/publish-to-org-site.sh
#
# - Org 側のクローンは ../k-triar.github.io にある前提（SITE_DIR で変更可）。
# - 写すのは git 管理下のファイルだけ（git archive）。rewis/ は毎回丸ごと入れ替えるので、削除も反映される。
# - 写したあと、両リポジトリのファイルのハッシュが一致することを確かめてから push する。
set -euo pipefail

REWIS_DIR=$(cd "$(dirname "$0")/.." && pwd)
SITE_DIR=${SITE_DIR:-"$REWIS_DIR/../k-triar.github.io"}

cd "$REWIS_DIR"
if [ "$(git rev-parse --abbrev-ref HEAD)" != "main" ]; then
  echo "rewis が main ブランチではありません。" >&2; exit 1
fi
if [ -n "$(git status --porcelain)" ]; then
  echo "rewis に未コミットの変更があります。commit してから実行してください。" >&2; exit 1
fi
sha=$(git rev-parse HEAD)

cd "$SITE_DIR"
if [ "$(git rev-parse --abbrev-ref HEAD)" != "main" ] || [ -n "$(git status --porcelain)" ]; then
  echo "$SITE_DIR が main でないか、未コミットの変更があります。" >&2; exit 1
fi
git pull --ff-only -q

rm -rf rewis
mkdir rewis
# 改行コードの自動変換を止め、rewis のファイルをバイト単位でそのまま写す。
git -C "$REWIS_DIR" -c core.autocrlf=false archive --format=tar "$sha" | tar -x -C rewis
# rewis の .gitignore が rewis/ 内の管理対象ファイルを除外しないよう -f で追加する
git -c core.autocrlf=false -c core.safecrlf=false add -f -A rewis

# 両リポジトリのファイル一覧とハッシュが完全に一致するか確かめる
expected=$(git -C "$REWIS_DIR" ls-tree -r "$sha" | awk '{print $1, $3, $4}')
actual=$(git ls-files -s rewis | awk '{sub(/^rewis\//, "", $4); print $1, $2, $4}')
if [ "$expected" != "$actual" ]; then
  echo "写した内容が rewis@${sha:0:7} と一致しません。中止します（$SITE_DIR は未 commit のまま）。" >&2
  diff <(echo "$expected") <(echo "$actual") | head -20 >&2
  exit 1
fi

if git diff --cached --quiet; then
  echo "変更はありません（rewis@${sha:0:7} は公開済み）。"
  exit 0
fi
git commit -q -m "rewisを更新（K-Triar-Luli/rewis@${sha:0:7}）"
git push -q origin main
echo "rewis@${sha:0:7} を https://k-triar.github.io/rewis/ へ公開しました（反映まで1〜2分）。"
