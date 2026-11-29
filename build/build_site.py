"""Build the read-only site page from the dashboard source plus the edits saved in the Claude page.
Usage: python3 build_site.py <dashboard.html> <texts.json> <notes.json> <out.html> [export.json]
texts.json  = the texts/main document; notes.json = {itemId: project document}; export.json = exports/latest (optional)."""
import sys, json
src, texts, notes, out = sys.argv[1:5]
export = sys.argv[5] if len(sys.argv) > 5 else None
t = open(src, encoding="utf-8").read()
js = lambda o: json.dumps(o, ensure_ascii=False).replace("</", "<\\/")
def rep(a, b):
    global t
    assert t.count(a) == 1, a
    t = t.replace(a, b)
rep("let TEXTS = structuredClone(DEFAULT_TEXTS);", "const SNAP_TEXTS = " + js(json.load(open(texts, encoding="utf-8"))) + ";\nlet TEXTS = Object.assign(structuredClone(DEFAULT_TEXTS), SNAP_TEXTS);")
notes_obj = {k: {kk: vv for kk, vv in v.items() if kk != "itemId"} for k, v in json.load(open(notes, encoding="utf-8")).items()}
rep("let NOTES = {};", "let NOTES = " + js(notes_obj) + ";")
if export:
    e = json.load(open(export, encoding="utf-8"))
    files = json.loads(e["files"]) if e.get("files") else [{"name": e.get("name", ""), "sheets": json.loads(e["payload"])}]
    s = t.index("const EMBEDDED = {"); end = t.index("\n", s)
    t = t[:s] + "const EMBEDDED = " + js({"date": e["date"][:10], "name": e.get("name", ""), "files": files}) + ";" + t[end:]
open(out, "w", encoding="utf-8").write(t)
