"""Arte da Fase 2 e 3: Edson com roupas novas (colete e terno), cidade dos anos 60
e campus em obras. Reaproveita as funções de arte.py.
Uso: python3 gerar_arte_fases.py ../assets"""
import os, sys, random
sys.argv = [sys.argv[0], sys.argv[1]]
import importlib.util
spec = importlib.util.spec_from_file_location("arte", os.path.join(os.path.dirname(os.path.abspath(__file__)), "gerar_arte.py"))
arte = importlib.util.module_from_spec(spec)
spec.loader.exec_module(arte)
salvar, s, INK, PELE, BOCHECHA, braco, OMBRO_E, OMBRO_D, MAOS = (arte.salvar, arte.s, arte.INK, arte.PELE, arte.BOCHECHA, arte.braco, arte.OMBRO_E, arte.OMBRO_D, arte.MAOS)

A = sys.argv[1]
random.seed(4)

# ======================= EDSON =======================
CABELO_EDSON = "#3A2418"


def cabeca_edson(feliz, chapeu):
    r = ""
    r += f'<circle cx="98" cy="162" r="18" {s(fill=PELE, sw=7)}/><circle cx="254" cy="162" r="18" {s(fill=PELE, sw=7)}/>'
    r += f'<circle cx="176" cy="158" r="78" {s(fill=PELE)}/>'
    # costeletas escuras aparecendo sob o chapéu
    r += f'<path d="M100 146 Q100 118 112 108 L122 108 Q116 126 117 142 Z" {s(fill=CABELO_EDSON, sw=6)}/>'
    r += f'<path d="M252 146 Q252 118 240 108 L230 108 Q236 126 235 142 Z" {s(fill=CABELO_EDSON, sw=6)}/>'
    for ex in (150, 202):
        if feliz:
            r += f'<path d="M{ex-12} 154 Q{ex} 140 {ex+12} 154" fill="none" stroke="{INK}" stroke-width="7" stroke-linecap="round"/>'
        else:
            r += f'<ellipse cx="{ex}" cy="150" rx="7.5" ry="10" fill="{INK}"/><circle cx="{ex+2}" cy="146" r="2.6" fill="#fff"/>'
        r += f'<path d="M{ex-13} 130 Q{ex} 121 {ex+13} 129" fill="none" stroke="{INK}" stroke-width="7" stroke-linecap="round"/>'
    r += f'<ellipse cx="176" cy="170" rx="13" ry="10" {s(fill=PELE, sw=6)}/>'
    r += f'<ellipse cx="128" cy="180" rx="15" ry="10" fill="{BOCHECHA}" opacity="0.7"/><ellipse cx="224" cy="180" rx="15" ry="10" fill="{BOCHECHA}" opacity="0.7"/>'
    if feliz:
        r += f'<path d="M148 194 Q176 236 204 194 Z" {s(fill="#C2302A", sw=6)}/><path d="M162 214 Q176 222 190 214" fill="none" stroke="#E87A6A" stroke-width="6"/>'
    else:
        r += f'<path d="M152 196 Q176 216 200 196" fill="none" stroke="{INK}" stroke-width="7" stroke-linecap="round"/>'
    # chapéu (aba larga + copa + faixa)
    copa, faixa, aba = chapeu
    r += f'<ellipse cx="176" cy="94" rx="114" ry="20" {s(fill=aba)}/>'
    r += f'<path d="M112 92 Q110 20 176 18 Q242 20 240 92 Z" {s(fill=copa)}/>'
    r += f'<rect x="111" y="64" width="130" height="24" {s(fill=faixa, sw=6)}/>'
    r += '<path d="M138 38 Q160 26 196 30" fill="none" stroke="#FFFFFF" stroke-width="6" opacity="0.45" stroke-linecap="round"/>'
    return r


def corpo_edson(roupa, pose):
    me, md = ((98, 318), (330, 212)) if pose == "aponta" else MAOS[pose]
    r = ""
    r += f'<rect x="124" y="318" width="48" height="112" rx="9" {s(fill=roupa["calca"])}/><rect x="180" y="318" width="48" height="112" rx="9" {s(fill=roupa["calca"])}/>'
    r += f'<ellipse cx="146" cy="434" rx="36" ry="17" fill="{INK}"/><ellipse cx="206" cy="434" rx="36" ry="17" fill="{INK}"/>'
    r += braco(OMBRO_E, me, roupa["manga"]) + braco(OMBRO_D, md, roupa["manga"])
    r += f'<rect x="114" y="212" width="124" height="128" rx="24" {s(fill=roupa["tronco"])}/>'
    if roupa["tipo"] == "colete":
        # camisa clara aparecendo, colete por cima, gravata
        r += f'<path d="M150 214 L176 254 L202 214 Z" {s(fill="#FFF3D6", sw=6)}/>'
        r += f'<path d="M168 226 L184 226 L187 280 L176 292 L165 280 Z" {s(fill=roupa["gravata"], sw=5)}/>'
        r += f'<path d="M140 214 L176 266 L212 214" fill="none" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/>'
        for y in (282, 304, 326):
            r += f'<circle cx="176" cy="{y}" r="5" fill="{INK}"/>'
        r += f'<rect x="196" y="258" width="26" height="8" rx="3" fill="#F7B731" stroke="{INK}" stroke-width="3"/>'
    else:  # terno
        r += f'<path d="M150 214 L176 268 L202 214 Z" {s(fill="#FFFFFF", sw=6)}/>'
        r += f'<path d="M168 226 L184 226 L188 290 L176 304 L164 290 Z" {s(fill=roupa["gravata"], sw=5)}/>'
        r += f'<path d="M140 214 L170 282 M212 214 L182 282" fill="none" stroke="{INK}" stroke-width="5" stroke-linecap="round"/>'
        r += f'<circle cx="176" cy="320" r="5" fill="{INK}"/>'
        r += f'<path d="M200 250 L222 250 L218 262 L204 262 Z" fill="#FFFFFF" stroke="{INK}" stroke-width="3"/>'
    return r


ROUPAS = {
    "colete": {"tipo": "colete", "tronco": "#7A4A21", "manga": "#FFF3D6", "calca": "#A0602E", "gravata": "#C2302A",
               "chapeu": ("#E8D29A", "#4A2E1E", "#E8D29A")},
    "terno": {"tipo": "terno", "tronco": "#3D3A4A", "manga": "#3D3A4A", "calca": "#2E2C38", "gravata": "#C2302A",
              "chapeu": ("#6B5B4E", "#2A1A12", "#6B5B4E")},
}
for nome, roupa in ROUPAS.items():
    pasta = os.path.join(A, "personagens", f"edson_{nome}")
    for pose in ("neutro", "aponta", "acena", "comemora"):
        feliz = pose in ("acena", "comemora")
        svg = corpo_edson(roupa, pose) + cabeca_edson(feliz, roupa["chapeu"])
        salvar(svg, os.path.join(pasta, f"edson_{nome}_{pose}.png"), 352, 460)
    for ret, feliz in (("neutro", False), ("feliz", True), ("aponta", False)):
        inner = corpo_edson(roupa, "neutro") + cabeca_edson(feliz, roupa["chapeu"])
        svg = (f'<defs><clipPath id="c"><circle cx="96" cy="96" r="88"/></clipPath></defs>'
               f'<circle cx="96" cy="96" r="88" fill="#FFC93C"/>'
               f'<g clip-path="url(#c)"><g transform="translate(96 104) scale(0.66) translate(-176 -168)">{inner}</g></g>'
               f'<circle cx="96" cy="96" r="88" fill="none" stroke="{INK}" stroke-width="8"/>')
        salvar(svg, os.path.join(pasta, f"edson_{nome}_retrato_{ret}.png"), 192, 192)

# ======================= CIDADE DOS ANOS 60 (FASE 2) =======================
F2 = os.path.join(A, "cenarios", "fortaleza_anos60")
W, H = 1280, 720


def predio(x, base, w, h, cor, andares, telhado="plano", toldo=None, janelas="#4A3226"):
    r = f'<rect x="{x}" y="{base - h}" width="{w}" height="{h}" {s(fill=cor, sw=6)}/>'
    if telhado == "plano":
        r += f'<rect x="{x - 6}" y="{base - h - 12}" width="{w + 12}" height="14" {s(fill="#8A8F99", sw=6)}/>'
    elif telhado == "duas":
        r += f'<path d="M{x - 8} {base - h} L{x + w / 2} {base - h - 34} L{x + w + 8} {base - h} Z" {s(fill="#C0392B", sw=6)}/>'
    cols = max(1, int((w - 20) // 38))
    passo_x = (w - 20) / cols
    passo_y = (h - 60) / max(andares, 1)
    for a in range(andares):
        for c in range(cols):
            jx = x + 10 + c * passo_x + passo_x / 2 - 11
            jy = base - h + 16 + a * passo_y
            r += f'<rect x="{jx}" y="{jy}" width="22" height="{min(28, passo_y - 10)}" rx="3" fill="{janelas}" stroke="{INK}" stroke-width="4"/>'
    porta_x = x + w / 2 - 15
    r += f'<path d="M{porta_x} {base} L{porta_x} {base - 40} Q{porta_x + 15} {base - 52} {porta_x + 30} {base - 40} L{porta_x + 30} {base} Z" fill="#2B80C2" stroke="{INK}" stroke-width="5"/>'
    if toldo:
        ty = base - 58
        r += f'<path d="M{x + 4} {ty} L{x + w - 4} {ty} L{x + w + 6} {ty + 22} L{x - 6} {ty + 22} Z" fill="#FFFFFF" stroke="{INK}" stroke-width="5"/>'
        n = 6
        for i in range(n):
            if i % 2 == 0:
                x0 = x + 4 + (w - 8) * i / n; x1 = x + 4 + (w - 8) * (i + 1) / n
                r += f'<path d="M{x0} {ty} L{x1} {ty} L{x1 + (6 if i == n - 1 else 0)} {ty + 22} L{x0 - (6 if i == 0 else 0)} {ty + 22} Z" fill="{toldo}"/>'
        r += f'<path d="M{x + 4} {ty} L{x + w - 4} {ty} L{x + w + 6} {ty + 22} L{x - 6} {ty + 22} Z" fill="none" stroke="{INK}" stroke-width="5"/>'
    return r


# fundo: silhuetas de prédios ao longe + caixa d'água
fundo = ""
x = -20
while x < W:
    w = random.randint(60, 120); h = random.randint(70, 150)
    fundo += f'<rect x="{x}" y="{430 - h}" width="{w}" height="{h}" fill="#A9C9DE" stroke="#7E9DB3" stroke-width="4"/>'
    for jy in range(430 - h + 14, 420, 22):
        for jx in range(x + 10, x + w - 14, 20):
            fundo += f'<rect x="{jx}" y="{jy}" width="8" height="10" fill="#C9E0EE"/>'
    x += w + random.randint(-10, 14)
# caixa d'água (Indaiá)
fundo += (f'<rect x="300" y="250" width="12" height="160" {s(fill="#8A8F99", sw=5)}/><rect x="368" y="250" width="12" height="160" {s(fill="#8A8F99", sw=5)}/>'
          f'<path d="M306 300 L374 360 M374 300 L306 360" stroke="{INK}" stroke-width="5"/>'
          f'<rect x="282" y="190" width="116" height="70" rx="20" {s(fill="#4FA8E8")}/><path d="M282 206 Q340 180 398 206" fill="none" stroke="#FFFFFF" stroke-width="6"/>')
salvar(fundo, os.path.join(F2, "01_fundo.png"), W, H)

# fábrica (Esmaltec) à direita, com chaminé — a fumaça é animada no Godot
fab = (f'<rect x="860" y="380" width="380" height="210" {s(fill="#D7C9B5")}/>'
       + "".join(f'<path d="M{x} 380 L{x} 330 L{x + 76} 380 Z" {s(fill="#9AA3AE", sw=6)}/>' for x in range(860, 1240, 76))
       + "".join(f'<rect x="{x}" y="420" width="44" height="40" rx="4" fill="#BFE3F7" stroke="{INK}" stroke-width="5"/>' for x in range(884, 1220, 66))
       + f'<rect x="1150" y="220" width="40" height="170" {s(fill="#B9533C")}/><rect x="1144" y="210" width="52" height="18" {s(fill="#8B3A2A", sw=6)}/>'
       + "".join(f'<line x1="1150" y1="{y}" x2="1190" y2="{y}" stroke="#8B3A2A" stroke-width="4"/>' for y in range(250, 380, 26))
       + f'<rect x="940" y="490" width="120" height="100" {s(fill="#6B7A8A", sw=6)}/>'
       + "".join(f'<line x1="940" y1="{y}" x2="1060" y2="{y}" stroke="{INK}" stroke-width="3"/>' for y in range(505, 590, 15)))
salvar(fab, os.path.join(F2, "02_fabrica.png"), W, H)

# prédios da frente (2 a 4 andares, lojas com toldo)
fr = ""
cores = ["#F6D06A", "#9FD3F5", "#F4A8A0", "#BDE3A8", "#FFF1CF", "#F7C29A", "#C8B6E2"]
specs = [(-10, 150, 230, 3, "plano", "#E74C3C"), (150, 130, 170, 2, "duas", None), (290, 160, 260, 4, "plano", "#2E86DE"),
         (460, 150, 200, 3, "plano", "#26A65B"), (620, 120, 160, 2, "duas", "#F5792A"), (750, 150, 210, 3, "plano", None),
         (1220, 120, 200, 3, "plano", "#E74C3C")]
for i, (x, w, h, a, t, toldo) in enumerate(specs):
    fr += predio(x, 590, w, h, cores[i % len(cores)], a, t, toldo)
salvar(fr, os.path.join(F2, "03_predios.png"), W, H)

# rua asfaltada com calçada, faixa amarela e postes com fios
rua = (f'<rect x="0" y="584" width="1280" height="22" fill="#D9D3C7" stroke="{INK}" stroke-width="6"/>'
       f'<rect x="0" y="606" width="1280" height="120" fill="#6E6A66"/>'
       + "".join(f'<rect x="{x}" y="656" width="60" height="8" rx="4" fill="#F7D04A"/>' for x in range(20, 1280, 110)))
postes = [130, 560, 1010]
for px in postes:
    rua += (f'<rect x="{px - 6}" y="330" width="12" height="260" {s(fill="#7A7F88", sw=5)}/>'
            f'<path d="M{px} 340 Q{px + 30} 320 {px + 46} 336" fill="none" stroke="{INK}" stroke-width="8" stroke-linecap="round"/>'
            f'<path d="M{px} 340 Q{px + 30} 320 {px + 46} 336" fill="none" stroke="#7A7F88" stroke-width="4" stroke-linecap="round"/>'
            f'<ellipse cx="{px + 48}" cy="342" rx="12" ry="8" {s(fill="#FFE27A", sw=4)}/>'
            f'<rect x="{px - 22}" y="352" width="44" height="8" {s(fill="#7A7F88", sw=4)}/>')
for a, b in zip([-60] + postes, postes + [1340]):
    rua += f'<path d="M{a} 356 Q{(a + b) / 2} 384 {b} 356" fill="none" stroke="{INK}" stroke-width="3"/>'
salvar(rua, os.path.join(F2, "04_rua.png"), W, H)

# fusquinha (carro que passa)
carro = (f'<path d="M20 110 Q20 70 60 64 L90 30 Q110 14 150 14 L190 14 Q224 16 240 50 L262 64 Q290 70 290 110 Z" {s(fill="#2E86DE")}/>'
         f'<path d="M104 36 Q118 24 148 24 L148 62 L82 62 Z" {s(fill="#BFE3F7", sw=5)}/><path d="M160 24 L188 24 Q214 26 226 58 L226 62 L160 62 Z" {s(fill="#BFE3F7", sw=5)}/>'
         f'<circle cx="80" cy="112" r="24" {s(fill="#3A3A3A")}/><circle cx="80" cy="112" r="9" fill="#BDBDBD"/>'
         f'<circle cx="232" cy="112" r="24" {s(fill="#3A3A3A")}/><circle cx="232" cy="112" r="9" fill="#BDBDBD"/>'
         f'<circle cx="276" cy="86" r="8" {s(fill="#FFE27A", sw=4)}/>')
salvar(carro, os.path.join(F2, "carro.png"), 310, 146)

# nuvem de fumaça
salvar(f'<circle cx="40" cy="44" r="26" fill="#ECECEC" stroke="#9A9A9A" stroke-width="4"/><circle cx="66" cy="36" r="22" fill="#ECECEC" stroke="#9A9A9A" stroke-width="4"/><circle cx="54" cy="56" r="22" fill="#ECECEC"/>',
       os.path.join(F2, "fumaca.png"), 100, 90)

# ======================= CAMPUS EM OBRAS (FASE 3) =======================
F3 = os.path.join(A, "cenarios", "campus_obras")
morros = (f'<path d="M-20 440 Q160 300 360 400 Q520 300 720 390 Q900 290 1080 380 Q1200 330 1300 360 L1300 470 L-20 470 Z" fill="#9CCB7A" stroke="#6E9E52" stroke-width="5"/>'
          f'<path d="M-20 460 Q240 380 520 440 Q800 370 1300 430 L1300 480 L-20 480 Z" fill="#86BD62" stroke="#6E9E52" stroke-width="5"/>')
salvar(morros, os.path.join(F3, "01_morros.png"), W, H)
campo = (f'<rect x="0" y="470" width="1280" height="260" fill="#7FCB62" stroke="{INK}" stroke-width="6"/>'
         f'<path d="M520 720 Q600 600 640 480 Q680 600 760 720 Z" fill="#E3C79A" stroke="{INK}" stroke-width="5"/>'
         + "".join(f'<path d="M{x} {y} q6 -14 12 0 M{x + 8} {y} q6 -12 12 0" fill="none" stroke="#5FA84A" stroke-width="4" stroke-linecap="round"/>'
                   for x, y in [(random.randint(0, 1260), random.randint(500, 710)) for _ in range(40)]))
salvar(campo, os.path.join(F3, "02_campo.png"), W, H)


def bloco(w, h, cor, telhado, extra=""):
    r = f'<rect x="10" y="{40}" width="{w}" height="{h}" {s(fill=cor)}/>'
    if telhado == "plano":
        r += f'<rect x="2" y="28" width="{w + 16}" height="18" {s(fill="#8FA4BD", sw=6)}/>'
    cols = int((w - 30) // 44)
    for a in range(int((h - 70) // 52)):
        for c in range(cols):
            r += f'<rect x="{30 + c * 44}" y="{62 + a * 52}" width="26" height="32" rx="3" fill="#4FA8E8" stroke="{INK}" stroke-width="4"/>'
    return r + extra


# prédios do campus (cada um surge quando o requisito é cumprido)
salvar(bloco(300, 170, "#FFF1CF", "plano"), os.path.join(F3, "salas.png"), 330, 230)
lab = bloco(200, 150, "#DDEBF5", "plano", f'<path d="M60 28 Q110 -18 160 28 Z" {s(fill="#9FD3F5")}/><rect x="104" y="0" width="12" height="16" fill="{INK}"/>')
salvar(lab, os.path.join(F3, "laboratorio.png"), 230, 210)
bib = (f'<rect x="10" y="70" width="240" height="140" {s(fill="#FFF8E6")}/><path d="M0 74 L130 14 L260 74 Z" {s(fill="#C68A4E")}/>'
       + "".join(f'<rect x="{x}" y="88" width="20" height="110" {s(fill="#FFFFFF", sw=5)}/>' for x in range(34, 240, 44))
       + f'<rect x="10" y="196" width="240" height="16" {s(fill="#E3D5B8", sw=5)}/>')
salvar(bib, os.path.join(F3, "biblioteca.png"), 262, 220)
adm = bloco(150, 230, "#F7D9A8", "plano", f'<circle cx="85" cy="70" r="22" {s(fill="#FFFFFF", sw=5)}/><path d="M85 70 L85 56 M85 70 L96 76" stroke="{INK}" stroke-width="4"/>')
salvar(adm, os.path.join(F3, "administrativo.png"), 180, 290)

# guindaste: torre e braço separados (o braço gira devagar no Godot); pivô do braço em (60, 20)
torre = (f'<path d="M30 20 L30 520 M90 20 L90 520" stroke="{INK}" stroke-width="14"/><path d="M30 20 L30 520 M90 20 L90 520" stroke="#F7B731" stroke-width="7"/>'
         + "".join(f'<path d="M30 {y} L90 {y + 40} M90 {y} L30 {y + 40}" stroke="#F7B731" stroke-width="5"/>' for y in range(20, 520, 40))
         + f'<rect x="10" y="510" width="100" height="24" {s(fill="#6B6B6B", sw=6)}/>')
salvar(torre, os.path.join(F3, "guindaste_torre.png"), 120, 540)
braco_g = (f'<path d="M40 20 L460 20 M40 44 L420 44 M-0 32 L40 32" stroke="{INK}" stroke-width="14" stroke-linecap="round"/>'
           f'<path d="M40 20 L460 20 M40 44 L420 44" stroke="#F7B731" stroke-width="7" stroke-linecap="round"/>'
           + "".join(f'<path d="M{x} 20 L{x + 30} 44" stroke="#F7B731" stroke-width="5"/>' for x in range(50, 420, 30))
           + f'<rect x="0" y="16" width="44" height="40" {s(fill="#6B6B6B", sw=6)}/>'
           + f'<line x1="400" y1="44" x2="400" y2="200" stroke="{INK}" stroke-width="4"/><rect x="370" y="200" width="60" height="30" {s(fill="#C0392B", sw=5)}/>')
salvar(braco_g, os.path.join(F3, "guindaste_braco.png"), 480, 240)

# andaime (cobre o prédio que está "em obras")
and_ = ("".join(f'<line x1="{x}" y1="10" x2="{x}" y2="230" stroke="#A86A35" stroke-width="8"/>' for x in range(10, 330, 50))
        + "".join(f'<line x1="0" y1="{y}" x2="330" y2="{y}" stroke="#A86A35" stroke-width="8"/>' for y in range(30, 240, 52))
        + "".join(f'<line x1="{x}" y1="30" x2="{x + 50}" y2="82" stroke="#C68A4E" stroke-width="5"/>' for x in range(10, 300, 100)))
salvar(and_, os.path.join(F3, "andaime.png"), 340, 240)

# cerca de obra e placa
cerca = ("".join(f'<rect x="{x}" y="560" width="14" height="70" {s(fill="#C68A4E", sw=5)}/>' for x in range(0, 1290, 80))
         + f'<rect x="0" y="575" width="1280" height="12" {s(fill="#D9A066", sw=5)}/><rect x="0" y="605" width="1280" height="12" {s(fill="#D9A066", sw=5)}/>')
salvar(cerca, os.path.join(F3, "03_cerca.png"), W, H)
placa = (f'<rect x="66" y="80" width="14" height="110" {s(fill="#8B5E3C", sw=5)}/><rect x="10" y="10" width="126" height="84" rx="8" {s(fill="#FFF8E6")}/>'
         f'<path d="M34 70 L34 48 L73 26 L112 48 L112 70 Z" fill="#9FD3F5" stroke="{INK}" stroke-width="5"/>')
salvar(placa, os.path.join(F3, "placa.png"), 146, 196)
print("arte2 ok")
