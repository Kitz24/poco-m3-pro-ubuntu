#!/usr/bin/env python3
"""Can the assistant's model repair a Windows program with our notes and skill? Runs as the user on the phone, uses the Google key in Newelle's settings
(never printed). Commands run on the invisible desktop :78 and only looking is allowed. usage: assistant-windows.py "QUESTION" """
import json, os, re, shlex, subprocess, sys, urllib.request, urllib.error, time
H = os.path.expanduser("~"); A = H + "/.var/app/io.github.qwersyk.Newelle/config"
k = open(A + "/glib-2.0/settings/keyfile").read(); m = re.search(r"^llm-settings='(.*)'$", k, re.M); g = json.loads(m.group(1).replace("\\\\", "\\"))["gemini"]
S = "/usr/share/poco/skills"; desc = {}
for d in os.listdir(S): desc[d] = re.search(r'^description: "(.*)"$', open(f"{S}/{d}/SKILL.md").read(), re.M).group(1)
sysm = open(H + "/AGENTS.md").read() + "\n\nSkills (load with load_skill):\n" + "\n".join(f"- {a}: {b}" for a, b in desc.items())
st = {"type": "string"}; fn = lambda n, d, p: {"name": n, "description": d, "parameters": {"type": "object", "properties": {p: st}, "required": [p]}}
tools = [{"functionDeclarations": [fn("load_skill", "Load a skill's instructions", "name"), fn("execute_command", "Run a shell command on the phone", "command")]}]
msgs = [{"role": "user", "parts": [{"text": sys.argv[1]}]}]; t0 = time.time()
for _ in range(9):
    r = urllib.request.Request("https://generativelanguage.googleapis.com/v1beta/" + g["model"] + ":generateContent", json.dumps({"systemInstruction": {"parts": [{"text": sysm}]}, "contents": msgs, "tools": tools}).encode(), {"Content-Type": "application/json", "x-goog-api-key": g.get("apikey") or g.get("api") or g.get("api_key")})
    try: c = json.load(urllib.request.urlopen(r, timeout=40))["candidates"][0]["content"]
    except urllib.error.HTTPError as e: sys.exit(f"Google says {e.code}: " + re.sub(r"AIza[\w-]+", "(key)", e.read().decode())[:200])
    msgs.append(c); out = []
    for p in c.get("parts", []):
        if "text" in p and p["text"].strip() and not p.get("thought"): print("ASSISTANT:", p["text"].strip())
        if "functionCall" in p:
            f = p["functionCall"]; a = f.get("args", {}); print("  ->", f["name"], json.dumps(a, ensure_ascii=False)[:230])
            if f["name"] == "load_skill": res = open(f"{S}/{a['name']}/SKILL.md").read() if a.get("name") in desc else "no such skill"
            else:
                q = a.get("command", ""); m = re.match(r"\s*/usr/lib/poco/show\s+(.*)", q, re.S); w = shlex.split(m.group(1)) if m else []; q = " ".join(w) if m else q
                if all(re.match(r"\s*(/usr/lib/poco/windows (check|status)|ls|find|which|echo|apt-cache (policy|search|show)|apt (search|show|list)|flatpak (search|list|info)|snap (find|info|list)|head|tail|grep|sort|wpctl (status|inspect|get-volume)|journalctl|systemctl --user (status|is-active)|tailscale status|/usr/lib/poco/doctor (sound|desktop|errors))\b", x) and not re.search(r"[;&|<>`$]|-(delete|exec|ok|fprint|fls)", x) for x in re.split(r"\|\||&&|\|", q.replace("2>/dev/null", ""))): res = subprocess.run(["bash", "-c", q], capture_output=True, text=True, timeout=60, env={**os.environ, "DISPLAY": ":78", "POCO_TEST": "1"}).stdout
                else: res = "(test: only looking is possible here, command not run)"
            out.append({"functionResponse": {"name": f["name"], "response": {"result": res[:6000]}, **({"id": f["id"]} if "id" in f else {})}})
    if not out: break
    msgs.append({"role": "user", "parts": out})
print(f"({time.time()-t0:.0f} s, {g['model']})")
