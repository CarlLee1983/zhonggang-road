# 遊戲字型

遊戲使用 Noto Sans TC 的 800 字重子集，涵蓋遊戲腳本中的字元與可列印的 ASCII 字元。原始字型來自 [Google Fonts](https://github.com/google/fonts/tree/3be1884c48c3e45b52ecc725676a08f87776373e/ofl/notosanstc)，依 [SIL Open Font License 1.1](OFL.txt) 散布。

新增遊戲文字後，可用 FontTools 4.60.2 在專案根目錄重建字型並驗證。

```sh
font_workdir=$(mktemp -d)
curl -fsSL 'https://raw.githubusercontent.com/google/fonts/3be1884c48c3e45b52ecc725676a08f87776373e/ofl/notosanstc/NotoSansTC%5Bwght%5D.ttf' \
  -o "$font_workdir/upstream.ttf"

python3 - <<'PY' > "$font_workdir/characters.txt"
from pathlib import Path

sources = [*Path('.').glob('*.gd'), *Path('tests').glob('*.gd')]
characters = {
    char
    for source in sources
    for char in source.read_text(encoding='utf-8')
    if ord(char) >= 127
}
print(''.join(sorted(characters)), end='')
PY

python3 -m fontTools.subset "$font_workdir/upstream.ttf" \
  --text-file="$font_workdir/characters.txt" --unicodes=U+0020-007E \
  --no-ignore-missing-unicodes --name-IDs+=13,14 --no-recalc-timestamp \
  --output-file="$font_workdir/variable-subset.ttf"
python3 -m fontTools.varLib.instancer "$font_workdir/variable-subset.ttf" wght=800 \
  --update-name-table --no-recalc-timestamp --output assets/fonts/noto-sans-tc-800-subset.ttf

godot --headless --import
godot --headless --script tests/font_test.gd
```
