#!/usr/bin/env bash
# 音源适配层协议自检：GitHub Actions 的 verify 作业与本地开发共用。
# 用法：bash tools/verify_sources.sh [halite_script_cli 路径]
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CLI="${1:-$ROOT/native/bin/halite_script}"
B="$ROOT/native"
X="$B/examples"
TMP=$(mktemp -d)
trap '[ -f "$TMP/http.pid" ] && kill "$(cat "$TMP/http.pid")" 2>/dev/null || true; rm -rf "$TMP"' EXIT

[ -x "$CLI" ] || { echo "FAIL: CLI 不存在或不可执行: $CLI"; exit 1; }
run() { "$CLI" --bootstrap-dir="$B" "$@" 2>"$TMP/stderr"; }
expect() { python3 -c '
import json, sys
raw, checks = sys.argv[1], sys.argv[2:]
try: d = json.loads(raw.strip().splitlines()[-1])
except Exception as e: print("FAIL: 非 JSON 输出:", raw[:400]); sys.exit(1)
for c in checks:
    k, v = c.split("=", 1)
    cur = d
    for part in k.split("."):
        cur = cur.get(part) if isinstance(cur, dict) else None
        if cur is None: break
    if v == "@exists":
        ok = cur is not None
    elif v == "@hex32":
        ok = isinstance(cur, str) and len(cur) == 32 and all(ch in "0123456789abcdef" for ch in cur)
    elif v.startswith("@contains:"):
        ok = isinstance(cur, (str, list)) and v[10:] in cur
    elif v.startswith("@has:"):
        ok = isinstance(cur, str) and v[5:] in cur
    else:
        ok = str(cur) == v
    if not ok:
        print(f"FAIL: {k} 期望 {v}，实际 {cur!r}\n完整输出: {raw[:600]}")
        sys.exit(1)
print("  ok:", ", ".join(checks))
' "$1" "${@:2}"; }

echo "== 1/8 MusicFree descriptor =="
out=$(run mf "$X/demo_musicfree.js" descriptor); echo "$out"
expect "$out" kind=musicfree platform=示例音源
python3 -c 'import json,sys;d=json.loads(sys.argv[1]);assert {"search","getMediaSource","getLyric"} <= set(d["capabilities"]),d' "$out"

echo "== 2/8 MusicFree search =="
out=$(run mf "$X/demo_musicfree.js" search '{"keyword":"曹操","page":1,"type":"music"}'); echo "$out"
expect "$out" isEnd=True
python3 -c 'import json,sys;d=json.loads(sys.argv[1]);assert d["data"][0]["title"]=="曹操 (示例结果)",d;assert d["data"][0]["id"]=="mf-001"' "$out"

echo "== 3/8 MusicFree resolve =="
out=$(run mf "$X/demo_musicfree.js" resolve '{"musicItem":{"platform":"示例音源","id":"mf-001"}}'); echo "$out"
expect "$out" url=https://example.invalid/audio/mf-001.mp3

echo "== 4/8 MusicFree lyric =="
out=$(run mf "$X/demo_musicfree.js" lyric '{"musicItem":{"id":"mf-001"}}'); echo "$out"
python3 -c 'import json,sys;d=json.loads(sys.argv[1]);assert "音源适配层已就绪" in d["rawLrc"],d' "$out"

echo "== 5/8 LX descriptor =="
out=$(run lx "$X/demo_lx.js" descriptor); echo "$out"
expect "$out" kind=lxmusic name="SaltPlayerNext 示例洛雪源" version=1.0.0
python3 -c 'import json,sys;d=json.loads(sys.argv[1]);assert "kw" in d["platforms"];assert set(["128k","320k","flac"]) <= set(d["qualitys"]);assert "musicUrl" in d["capabilities"]' "$out"

echo "== 6/8 LX resolve (md5 + 音质透传) =="
out=$(run lx "$X/demo_lx.js" resolve '{"source":"kw","quality":"flac","musicItem":{"id":"123","songmid":"ABC"}}'); echo "$out"
python3 -c 'import json,sys,re;d=json.loads(sys.argv[1]);u=d["url"];assert "q=flac" in u;assert re.fullmatch(r"[0-9a-f]{32}",u.split("sig=")[1]),u' "$out"

echo "== 7/8 LX 协议无 search（应明确报错） =="
out=$(run lx "$X/demo_lx.js" search '{"keyword":"曹操"}'); echo "$out"
python3 -c 'import json,sys;d=json.loads(sys.argv[1]);assert "没有 search 动作" in d["error"],d' "$out"

echo "== 8/8 宿主 HTTP 代理 -> 脚本 fetch -> getMediaSource =="
(cd "$X" && python3 -m http.server 8931 >/dev/null 2>&1 & echo $! > "$TMP/http.pid")
sleep 1
out=$(run mf "$X/selftest_http.js" resolve '{"musicItem":{"id":"mf-001"}}'); echo "$out"
expect "$out" url=https://example.invalid/stream.mp3?id=mf-001

echo
echo "ALL 8 CHECKS PASSED"
