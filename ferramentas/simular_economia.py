"""Simulador da economia do Campus Rush (espelha game_state.gd).
Jogador guloso: a cada segundo compra o que tiver melhor retorno.
Negócios sem gerente rodam com `UPTIME_MANUAL` (o jogador clicando)."""
import math, sys, json

R = 1.15
MARCOS = [25, 50, 100, 200, 300, 400]
UPTIME_MANUAL = 0.25

N = json.load(open(sys.argv[1]))
NEG, MELH, CAMPUS = N["negocios"], N["melhorias"], N["campus"]

st = {n["id"]: {"aberto": n["desbloqueio"] <= 0, "qtd": 1 if n["desbloqueio"] <= 0 else 0, "ger": False} for n in NEG}
comp_m = set(); campus = set(); prof = 0
saldo = 0.0; t = 0; fase = 1
log = []

def neg(i): return next(n for n in NEG if n["id"] == i)
def mult(i):
    q = st[i]["qtd"]; m = 1.0
    for k in MARCOS:
        if q >= k: m *= 2
    for u in MELH:
        if u["id"] in comp_m and u["alvo"] in (i, "todos"): m *= u["mult"]
    return m
def renda(i):
    s = st[i]
    if not s["aberto"]: return 0
    n = neg(i)
    r = n["receita"] * s["qtd"] * mult(i) / n["ciclo"]
    return r if s["ger"] else r * (UPTIME_MANUAL if n["ciclo"] <= 6 or i == "botijoes" else 0.15)
def total(): return sum(renda(n["id"]) for n in NEG)
def custo1(i): return neg(i)["custo_base"] * R ** max(st[i]["qtd"] - 1, 0)

def opcoes():
    o = []
    for n in NEG:
        i = n["id"]; s = st[i]
        req = n.get("requer")
        if not s["aberto"]:
            if req and not st[req]["aberto"]: continue
            o.append((n["desbloqueio"], "abrir", i))
            continue
        o.append((custo1(i), "comprar", i))
        if not s["ger"]: o.append((n["gerente"], "gerente", i))
    for u in MELH:
        if u["id"] in comp_m or fase < u["fase"] or (u["pai"] and u["pai"] not in comp_m): continue
        o.append((u["custo"], "melh", u["id"]))
    return o

def ganho(op):
    tipo, i = op[1], op[2]
    antes = total()
    if tipo == "abrir": st[i]["aberto"] = True; st[i]["qtd"] = 1; d = total() - antes; st[i]["aberto"] = False; st[i]["qtd"] = 0
    elif tipo == "comprar": st[i]["qtd"] += 1; d = total() - antes; st[i]["qtd"] -= 1
    elif tipo == "gerente": st[i]["ger"] = True; d = total() - antes; st[i]["ger"] = False
    else: comp_m.add(i); d = total() - antes; comp_m.discard(i)
    return d

def aplicar(op):
    global saldo, fase
    c, tipo, i = op; saldo -= c
    if tipo == "abrir":
        st[i]["aberto"] = True; st[i]["qtd"] = 1
        if neg(i).get("fase", 1) > fase:
            fase = neg(i)["fase"]; log.append((t, f"FASE {fase} ({i})"))
        log.append((t, f"abre {i}"))
    elif tipo == "comprar": st[i]["qtd"] += 1
    elif tipo == "gerente": st[i]["ger"] = True; log.append((t, f"gerente {i}"))
    else: comp_m.add(i); log.append((t, f"melhoria {i}"))

ORDEM = ["fund", "terr", "sala", "lab", "bib", "adm", "prof", "aut", "inau"]
def proximo_campus():
    for k in ORDEM:
        if k in campus: continue
        n = CAMPUS[k]
        if any(d not in campus for d in n["deps"]): continue
        if n.get("requer_negocio") and not st[n["requer_negocio"]]["aberto"]: continue
        return k
    return None
def custo_campus(k):
    n = CAMPUS[k]
    return n["custo"] * (1.15 ** prof) if n["tipo"] == "qtd" else n["custo"]

DT = 1
while t < 6 * 3600:
    saldo += total() * DT; t += DT
    # campus: quando está liberado, guarda dinheiro para ele se o retorno do resto é fraco
    k = proximo_campus()
    reserva = 0
    if k:
        c = custo_campus(k)
        if saldo >= c:
            saldo -= c
            if CAMPUS[k]["tipo"] == "qtd":
                prof += 1
                if prof >= CAMPUS[k]["meta"]: campus.add(k); log.append((t, f"campus {k}"))
            else:
                campus.add(k); log.append((t, f"campus {k}"))
                if k == "fund": fase = 3; log.append((t, "FASE 3"))
            if k == "inau" and "inau" in campus: break
            continue
        # se o requisito sai em menos de 3 min juntando, junta
        if c / max(total(), 1e-9) < 180: reserva = c
    for _ in range(200):
        melhor = None
        for op in opcoes():
            if op[0] > saldo - reserva: continue
            g = ganho(op)
            if g <= 0: continue
            pb = op[0] / g
            if melhor is None or pb < melhor[0]: melhor = (pb, op)
        if not melhor or melhor[0] > 600: break
        aplicar(melhor[1])

def mm(s): return f"{int(s//60):3d}:{int(s%60):02d}"
for tt, e in log:
    if not e.startswith("comprar"): print(mm(tt), e)
print("FIM", mm(t), "qtds", {i: st[i]["qtd"] for i in st}, "renda/s %.3g" % total())
