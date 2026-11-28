# --- 由 .chezmoitemplates/json-merge.py 生成；参数 . 是 repo 管理部分的 JSON ---
# 规则：对象递归合并；数组取并集（只追加缺的）；其他值以 repo 为准。
# 软件自己写进去的键原样保留；语义没变化时原样输出，避免键顺序导致的反复 diff。
import base64, json, sys

MANAGED = json.loads(base64.b64decode("{{ . | b64enc }}").decode())

def merge(dst, src):
    for k, v in src.items():
        d = dst.get(k)
        if isinstance(v, dict) and isinstance(d, dict):
            merge(d, v)
        elif isinstance(v, list) and isinstance(d, list):
            d.extend(x for x in v if x not in d)
        else:
            dst[k] = v

raw = sys.stdin.read()
cur = json.loads(raw) if raw.strip() else {}
before = json.dumps(cur, sort_keys=True)
merge(cur, MANAGED)
if raw.strip() and json.dumps(cur, sort_keys=True) == before:
    sys.stdout.write(raw)
else:
    sys.stdout.write(json.dumps(cur, indent=2, ensure_ascii=False) + "\n")
