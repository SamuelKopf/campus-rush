"""Arte nova do Campus Rush, no mesmo estilo do Edson (contorno #2A1A12 grosso,
cores chapadas, cabeça grande). Gera SVG e converte em PNG com rsvg-convert.
Uso: python3 gerar_arte.py ../assets"""
import os, sys, subprocess

A = sys.argv[1]
INK = "#2A1A12"
SW = 8
PELE = "#F0B48C"
PELE2 = "#C98C62"
BOCHECHA = "#E8907A"


def salvar(svg, caminho, w, h):
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    tmp = caminho.replace(".png", ".svg")
    open(tmp, "w").write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{svg}</svg>')
    subprocess.run(["rsvg-convert", "-w", str(w), "-h", str(h), "-o", caminho, tmp], check=True)
    os.remove(tmp)


def s(**k):  # estilo padrão com contorno
    fill = k.get("fill", "none")
    return f'fill="{fill}" stroke="{INK}" stroke-width="{k.get("sw", SW)}" stroke-linejoin="round" stroke-linecap="round"'


# ======================= PERSONAGENS =======================
# Coordenadas no mesmo quadro do Edson (352x460), pés em (176, 444).
OMBRO_E, OMBRO_D = (124, 232), (228, 232)
MAOS = {
    "neutro": ((98, 318), (254, 318)),
    "estende": ((34, 206), (254, 318)),     # braço esquerdo (da tela) esticado: aperto de mão
    "acena": ((98, 318), (282, 136)),
    "comemora": ((72, 134), (280, 134)),
}


def braco(o, m, manga, pele=PELE, curta=False):
    x1, y1 = o; x2, y2 = m
    r = ""
    r += f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{INK}" stroke-width="38" stroke-linecap="round"/>'
    if curta:
        mx, my = x1 + (x2 - x1) * 0.45, y1 + (y2 - y1) * 0.45
        r += f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{pele}" stroke-width="24" stroke-linecap="round"/>'
        r += f'<line x1="{x1}" y1="{y1}" x2="{mx}" y2="{my}" stroke="{manga}" stroke-width="24" stroke-linecap="round"/>'
    else:
        r += f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{manga}" stroke-width="24" stroke-linecap="round"/>'
    r += f'<circle cx="{x2}" cy="{y2}" r="17" {s(fill=pele, sw=7)}/>'
    return r


def cabeca(p):
    pele = p.get("pele", PELE)
    r = ""
    # cabelo de trás (rabo/coque) antes da cabeça
    if p.get("cabelo") == "coque":
        r += f'<circle cx="176" cy="72" r="28" {s(fill=p["cor_cabelo"])}/>'
    if p.get("cabelo") == "rabo":
        r += f'<path d="M232 120 Q290 150 268 236 Q250 200 228 170 Z" {s(fill=p["cor_cabelo"])}/>'
    if p.get("cabelo") == "longo":
        r += f'<path d="M98 150 Q96 240 120 262 L232 262 Q256 240 254 150 Z" {s(fill=p["cor_cabelo"])}/>'
    # orelhas e rosto
    r += f'<circle cx="98" cy="162" r="18" {s(fill=pele, sw=7)}/><circle cx="254" cy="162" r="18" {s(fill=pele, sw=7)}/>'
    r += f'<circle cx="176" cy="158" r="78" {s(fill=pele)}/>'
    c = p.get("cabelo")
    ch = p.get("cor_cabelo", INK)
    if c == "careca":
        r += f'<path d="M100 150 Q104 118 120 112 Q112 140 114 170 Z" {s(fill=ch, sw=6)}/>'
        r += f'<path d="M252 150 Q248 118 232 112 Q240 140 238 170 Z" {s(fill=ch, sw=6)}/>'
        r += '<ellipse cx="150" cy="104" rx="22" ry="9" fill="#FFFFFF" opacity="0.45" transform="rotate(-18 150 104)"/>'
    elif c in ("curto", "coque", "rabo", "longo", "penteado"):
        r += f'<path d="M100 150 Q98 82 176 78 Q256 82 252 150 Q238 118 214 112 Q180 132 132 112 Q112 122 100 150 Z" {s(fill=ch)}/>'
        if c == "penteado":
            r += f'<path d="M140 92 Q180 80 226 100" fill="none" stroke="#FFFFFF" stroke-width="5" opacity="0.5" stroke-linecap="round"/>'
    # olhos
    feliz = p.get("feliz", False)
    for ex in (150, 202):
        if feliz:
            r += f'<path d="M{ex-12} 154 Q{ex} 140 {ex+12} 154" fill="none" stroke="{INK}" stroke-width="7" stroke-linecap="round"/>'
        else:
            r += f'<ellipse cx="{ex}" cy="150" rx="7.5" ry="10" fill="{INK}"/><circle cx="{ex+2}" cy="146" r="2.6" fill="#fff"/>'
        r += f'<path d="M{ex-12} 128 Q{ex} 120 {ex+12} 127" fill="none" stroke="{p.get("cor_sobrancelha", INK)}" stroke-width="6" stroke-linecap="round"/>'
    if p.get("oculos"):
        if p["oculos"] == "redondo":
            r += f'<circle cx="150" cy="150" r="20" {s(sw=6)}/><circle cx="202" cy="150" r="20" {s(sw=6)}/>'
        else:
            r += f'<rect x="128" y="136" width="44" height="30" rx="8" {s(sw=6)}/><rect x="180" y="136" width="44" height="30" rx="8" {s(sw=6)}/>'
        r += f'<line x1="170" y1="148" x2="182" y2="148" stroke="{INK}" stroke-width="6"/>'
    # nariz, bochechas, boca
    r += f'<ellipse cx="176" cy="170" rx="12" ry="9" {s(fill=pele, sw=6)}/>'
    r += f'<ellipse cx="128" cy="180" rx="15" ry="10" fill="{BOCHECHA}" opacity="0.7"/><ellipse cx="224" cy="180" rx="15" ry="10" fill="{BOCHECHA}" opacity="0.7"/>'
    if p.get("bigode"):
        r += f'<path d="M148 190 Q162 178 176 186 Q190 178 204 190 Q190 198 176 192 Q162 198 148 190 Z" {s(fill=p.get("cor_bigode", "#5A4A40"), sw=5)}/>'
    if feliz:
        r += f'<path d="M150 196 Q176 232 202 196 Z" {s(fill="#C2302A", sw=6)}/><path d="M162 214 Q176 222 190 214" fill="none" stroke="#E87A6A" stroke-width="6"/>'
    else:
        r += f'<path d="M154 200 Q176 216 198 200" fill="none" stroke="{INK}" stroke-width="7" stroke-linecap="round"/>'
    # capacete / chapéu por cima
    if p.get("chapeu") == "capacete":
        r += f'<path d="M96 132 Q98 62 176 58 Q254 62 256 132 Z" {s(fill="#FFC93C")}/>'
        r += f'<rect x="82" y="124" width="188" height="20" rx="10" {s(fill="#F7B731")}/>'
        r += f'<rect x="166" y="60" width="20" height="66" rx="6" {s(fill="#F7B731", sw=6)}/>'
        r += '<ellipse cx="136" cy="86" rx="18" ry="8" fill="#fff" opacity="0.5" transform="rotate(-25 136 86)"/>'
    if p.get("chapeu") == "boina":
        r += f'<path d="M100 120 Q110 66 186 68 Q262 74 254 122 Q176 104 100 120 Z" {s(fill=p.get("cor_chapeu", "#3D5A80"))}/>'
    return r


def corpo(p, pose):
    roupa = p["roupa"]; calca = p.get("calca", "#4A4A5A"); pele = p.get("pele", PELE)
    me, md = MAOS[pose]
    r = ""
    # sapatos e pernas
    if p.get("saia"):
        r += f'<rect x="134" y="330" width="30" height="100" rx="10" {s(fill=pele)}/><rect x="188" y="330" width="30" height="100" rx="10" {s(fill=pele)}/>'
    else:
        r += f'<rect x="124" y="318" width="48" height="112" rx="9" {s(fill=calca)}/><rect x="180" y="318" width="48" height="112" rx="9" {s(fill=calca)}/>'
    r += f'<ellipse cx="146" cy="434" rx="36" ry="17" fill="{INK}"/><ellipse cx="206" cy="434" rx="36" ry="17" fill="{INK}"/>'
    # braços atrás do tronco
    manga = p.get("manga", roupa)
    curta = p.get("manga_curta", False)
    r_bracos = braco(OMBRO_E, me, manga, pele, curta) + braco(OMBRO_D, md, manga, pele, curta)
    # tronco
    if p.get("saia"):
        tronco = f'<path d="M118 232 Q118 212 140 212 L212 212 Q234 212 234 232 L234 300 L250 372 L102 372 L118 300 Z" {s(fill=roupa)}/>'
        tronco += f'<path d="M118 300 L234 300 L250 372 L102 372 Z" {s(fill=p["saia"])}/>'
    else:
        tronco = f'<rect x="114" y="212" width="124" height="128" rx="24" {s(fill=roupa)}/>'
    det = ""
    tipo = p.get("tipo")
    if tipo == "terno":
        det += f'<path d="M150 214 L176 268 L202 214 Z" {s(fill="#FFFFFF", sw=6)}/>'
        det += f'<path d="M168 226 L184 226 L188 290 L176 304 L164 290 Z" {s(fill=p.get("gravata", "#C2302A"), sw=5)}/>'
        det += f'<path d="M140 214 L170 280 M212 214 L182 280" fill="none" stroke="{INK}" stroke-width="5" stroke-linecap="round"/>'
        det += f'<circle cx="176" cy="318" r="5" fill="{INK}"/>'
        det += f'<rect x="200" y="252" width="22" height="8" rx="3" fill="#FFFFFF" stroke="{INK}" stroke-width="3"/>'
    elif tipo == "operario":
        det += f'<rect x="190" y="240" width="30" height="28" rx="5" {s(fill=p.get("bolso", roupa), sw=5)}/>'
        det += f'<path d="M150 214 L176 240 L202 214" fill="none" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>'
        det += f'<rect x="114" y="304" width="124" height="16" {s(fill="#8B5E3C", sw=5)}/><rect x="166" y="302" width="20" height="20" rx="3" {s(fill="#F7B731", sw=4)}/>'
    elif tipo == "blusa":
        det += f'<path d="M146 214 Q176 246 206 214" fill="none" stroke="{INK}" stroke-width="5"/>'
        det += f'<circle cx="176" cy="252" r="6" fill="#FFF3D6" stroke="{INK}" stroke-width="3"/>'
    elif tipo == "camiseta":
        det += f'<path d="M150 214 Q176 236 202 214" fill="none" stroke="{INK}" stroke-width="5"/>'
        if p.get("estampa"):
            det += f'<circle cx="176" cy="276" r="18" fill="{p["estampa"]}" stroke="{INK}" stroke-width="4"/>'
    # objeto na mão (pose neutra)
    obj = ""
    if pose == "neutro" and p.get("objeto") == "livro":
        obj = f'<rect x="64" y="292" width="54" height="66" rx="5" {s(fill="#2E86DE", sw=6)}/><line x1="76" y1="300" x2="76" y2="350" stroke="{INK}" stroke-width="4"/>'
    if pose == "neutro" and p.get("objeto") == "planta":
        obj = f'<rect x="240" y="250" width="30" height="120" rx="12" {s(fill="#7FB3E8", sw=6)}/><ellipse cx="255" cy="252" rx="15" ry="6" {s(fill="#CFE4F7", sw=5)}/>'
    if pose == "neutro" and p.get("objeto") == "pasta":
        obj = f'<rect x="226" y="326" width="74" height="56" rx="8" {s(fill="#7A4A21", sw=6)}/><path d="M248 326 Q248 312 262 312 Q276 312 276 326" fill="none" stroke="{INK}" stroke-width="6"/>'
    # mãos por cima do objeto
    if obj:
        return r + r_bracos + tronco + det + obj + f'<circle cx="{me[0]}" cy="{me[1]}" r="17" {s(fill=pele, sw=7)}/><circle cx="{md[0]}" cy="{md[1]}" r="17" {s(fill=pele, sw=7)}/>'
    return r + r_bracos + tronco + det


def personagem(p, pose):
    feliz = pose == "comemora"
    q = dict(p, feliz=feliz or p.get("feliz", False))
    return corpo(q, pose) + cabeca(q)


def retrato(p, cor_fundo):
    inner = personagem(p, "neutro")
    return (f'<defs><clipPath id="c"><circle cx="96" cy="96" r="88"/></clipPath></defs>'
            f'<circle cx="96" cy="96" r="88" fill="{cor_fundo}"/>'
            f'<g clip-path="url(#c)"><g transform="translate(96 96) scale(0.72) translate(-176 -178)">{inner}</g></g>'
            f'<circle cx="96" cy="96" r="88" fill="none" stroke="{INK}" stroke-width="8"/>')


PERSONAGENS = {
    "empresario": ({"roupa": "#7A8595", "calca": "#5E6876", "tipo": "terno", "gravata": "#C2302A", "cabelo": "careca",
                    "cor_cabelo": "#9A9A9A", "bigode": True, "cor_bigode": "#6B6B6B", "cor_sobrancelha": "#6B6B6B"}, "#9FD3F5"),
    "engenheiro": ({"roupa": "#4A90D9", "calca": "#2F4D6B", "tipo": "operario", "bolso": "#3B7CC2", "cabelo": "curto",
                    "cor_cabelo": INK, "chapeu": "capacete", "objeto": "planta", "pele": "#D9996E"}, "#FFE29A"),
    "professora": ({"roupa": "#3FA66B", "tipo": "blusa", "saia": "#8B5E3C", "cabelo": "coque", "cor_cabelo": "#6B3E1F",
                    "oculos": "redondo", "objeto": "livro"}, "#F7C6C0"),
    "tabeliao": ({"roupa": "#2F3E5C", "calca": "#253049", "tipo": "terno", "gravata": "#F7B731", "cabelo": "penteado",
                  "cor_cabelo": "#BDBDBD", "cor_sobrancelha": "#8A8A8A", "oculos": "quadrado", "objeto": "pasta"}, "#CDE8C4"),
    "estudante1": ({"roupa": "#E74C3C", "calca": "#2F4D6B", "tipo": "camiseta", "manga_curta": True, "cabelo": "curto",
                    "cor_cabelo": INK, "estampa": "#FFC93C", "pele": "#C98C62"}, "#FFE29A"),
    "estudante2": ({"roupa": "#F7B731", "calca": "#3D5A80", "tipo": "camiseta", "manga_curta": True, "cabelo": "rabo",
                    "cor_cabelo": "#2A1A12", "estampa": "#2E86DE"}, "#BFE3F7"),
}

for nome, (p, fundo) in PERSONAGENS.items():
    pasta = os.path.join(A, "personagens", nome)
    for pose in ("neutro", "estende", "acena", "comemora"):
        salvar(personagem(p, pose), os.path.join(pasta, f"{nome}_{pose}.png"), 352, 460)
    salvar(retrato(p, fundo), os.path.join(pasta, f"{nome}_retrato.png"), 192, 192)

# ======================= OBJETOS =======================
C = os.path.join(A, "cenas", "cutscenes")
# mesa vista de frente
mesa = (f'<rect x="10" y="10" width="580" height="44" rx="12" {s(fill="#C68A4E")}/>'
        f'<rect x="34" y="54" width="532" height="190" rx="8" {s(fill="#A86A35")}/>'
        f'<rect x="64" y="80" width="200" height="66" rx="8" {s(fill="#B9783E", sw=6)}/><rect x="336" y="80" width="200" height="66" rx="8" {s(fill="#B9783E", sw=6)}/>'
        f'<rect x="64" y="164" width="200" height="60" rx="8" {s(fill="#B9783E", sw=6)}/><rect x="336" y="164" width="200" height="60" rx="8" {s(fill="#B9783E", sw=6)}/>'
        + "".join(f'<circle cx="{x}" cy="{y}" r="8" {s(fill="#F7B731", sw=4)}/>' for x in (164, 436) for y in (113, 194))
        + '<rect x="40" y="16" width="200" height="10" rx="5" fill="#fff" opacity="0.3"/>')
salvar(mesa, os.path.join(C, "mesa.png"), 600, 254)

# contrato (papel). O título e o texto são escritos no Godot, com a fonte do jogo.
contrato = (f'<path d="M12 12 L268 12 L320 64 L320 408 L12 408 Z" {s(fill="#FFF8E6")}/>'
            f'<path d="M268 12 L268 64 L320 64" {s(fill="#EADBB8")}/>'
            + "".join(f'<line x1="44" y1="{y}" x2="{288 if i % 3 else 220}" y2="{y}" stroke="#C9B48E" stroke-width="7" stroke-linecap="round"/>'
                      for i, y in enumerate(range(120, 300, 26)))
            + f'<line x1="44" y1="364" x2="200" y2="364" stroke="{INK}" stroke-width="4"/>'
            + f'<circle cx="262" cy="350" r="34" fill="none" stroke="#C9B48E" stroke-width="5" stroke-dasharray="8 7"/>')
salvar(contrato, os.path.join(C, "contrato.png"), 332, 420)

# caneta-tinteiro, ponta em (8, 92) — deitada na diagonal
caneta = (f'<g transform="rotate(-40 60 60)"><rect x="40" y="-10" width="30" height="120" rx="12" {s(fill="#2A2A3A", sw=6)}/>'
          f'<rect x="40" y="18" width="30" height="12" fill="#F7B731" stroke="{INK}" stroke-width="4"/>'
          f'<path d="M42 108 L68 108 L55 140 Z" {s(fill="#F7B731", sw=5)}/></g>')
salvar(caneta, os.path.join(C, "caneta.png"), 140, 140)

# microfone de rádio antigo, no pedestal
mic = (f'<rect x="56" y="150" width="12" height="150" {s(fill="#6B6B6B", sw=5)}/>'
       f'<ellipse cx="62" cy="304" rx="52" ry="14" {s(fill="#4A4A4A")}/>'
       f'<rect x="20" y="20" width="84" height="130" rx="40" {s(fill="#C0C6CC")}/>'
       + "".join(f'<line x1="32" y1="{y}" x2="92" y2="{y}" stroke="#7A8595" stroke-width="5" stroke-linecap="round"/>' for y in range(52, 130, 16))
       + f'<rect x="20" y="78" width="84" height="18" {s(fill="#C2302A", sw=5)}/>')
salvar(mic, os.path.join(C, "microfone.png"), 124, 322)

# planta do campus (papel azul aberto)
planta = (f'<rect x="12" y="12" width="456" height="296" rx="10" {s(fill="#3B7CC2")}/>'
          f'<rect x="12" y="12" width="26" height="296" rx="10" {s(fill="#7FB3E8", sw=6)}/><rect x="442" y="12" width="26" height="296" rx="10" {s(fill="#7FB3E8", sw=6)}/>'
          '<g fill="none" stroke="#EAF4FF" stroke-width="4" stroke-linecap="round">'
          '<rect x="80" y="160" width="320" height="100"/><rect x="200" y="96" width="80" height="64"/>'
          '<path d="M200 96 L240 56 L280 96"/><path d="M120 160 L120 260 M160 160 L160 260 M320 160 L320 260 M360 160 L360 260"/>'
          '<rect x="226" y="210" width="28" height="50"/><path d="M60 280 L420 280" stroke-dasharray="10 8"/>'
          '<circle cx="380" cy="80" r="22"/><path d="M380 58 L380 102 M358 80 L402 80"/></g>')
salvar(planta, os.path.join(C, "planta.png"), 480, 320)

# antena de rádio (treliça vermelha e branca)
ant = [f'<path d="M80 20 L30 392 L130 392 Z" fill="none" stroke="{INK}" stroke-width="16" stroke-linejoin="round"/>']
cores = ["#E74C3C", "#FFFFFF"]
for i in range(8):
    y0 = 20 + i * 46.5; y1 = y0 + 46.5
    def x_at(y, lado): return 80 + lado * (50 * (y - 20) / 372)
    ant.append(f'<path d="M{x_at(y0,-1)} {y0} L{x_at(y0,1)} {y0} L{x_at(y1,1)} {y1} L{x_at(y1,-1)} {y1} Z" fill="{cores[i % 2]}" stroke="{INK}" stroke-width="6"/>')
    ant.append(f'<path d="M{x_at(y0,-1)} {y0} L{x_at(y1,1)} {y1} M{x_at(y0,1)} {y0} L{x_at(y1,-1)} {y1}" stroke="{INK}" stroke-width="4"/>')
ant.append(f'<circle cx="80" cy="16" r="12" {s(fill="#FFC93C", sw=6)}/>')
salvar("".join(ant), os.path.join(C, "antena.png"), 160, 400)

# caminhão de gás (vista lateral, virado para a direita)
cam = (f'<rect x="20" y="40" width="220" height="100" rx="10" {s(fill="#2E86DE")}/>'
       + "".join(f'<rect x="{x}" y="10" width="34" height="54" rx="14" {s(fill="#3F86DC", sw=6)}/><rect x="{x+6}" y="30" width="22" height="10" fill="#FFF3D6"/>' for x in (34, 78, 122, 166))
       + f'<rect x="20" y="62" width="220" height="78" rx="8" {s(fill="#E74C3C")}/>'
       + f'<path d="M240 62 L300 62 L332 100 L332 140 L240 140 Z" {s(fill="#F7B731")}/><path d="M252 74 L294 74 L316 100 L252 100 Z" {s(fill="#BFE3F7", sw=6)}/>'
       + f'<circle cx="80" cy="146" r="24" {s(fill="#3A3A3A")}/><circle cx="80" cy="146" r="9" fill="#BDBDBD"/>'
       + f'<circle cx="280" cy="146" r="24" {s(fill="#3A3A3A")}/><circle cx="280" cy="146" r="9" fill="#BDBDBD"/>'
       + f'<rect x="40" y="86" width="150" height="30" rx="6" fill="#FFF3D6" stroke="{INK}" stroke-width="4"/>')
salvar(cam, os.path.join(C, "caminhao.png"), 344, 180)

# fundo do escritório: parede, rodapé de madeira, piso, janela VAZADA (o cenário de
# Fortaleza aparece atrás), cortinas, quadro e planta.
esc = (f'<rect x="0" y="0" width="1280" height="560" fill="#F3E2C0"/>'
       + "".join(f'<rect x="{x}" y="0" width="40" height="560" fill="#EBD5AA"/>' for x in range(0, 1280, 120))
       + f'<rect x="0" y="420" width="1280" height="140" fill="#B9844F" stroke="{INK}" stroke-width="8"/>'
       + "".join(f'<rect x="{x}" y="440" width="140" height="100" rx="6" fill="#A8743F" stroke="{INK}" stroke-width="5"/>' for x in range(30, 1280, 170))
       + f'<rect x="0" y="560" width="1280" height="160" fill="#8B5E3C" stroke="{INK}" stroke-width="8"/>'
       + "".join(f'<line x1="{x}" y1="560" x2="{x - 120}" y2="720" stroke="#7A4F30" stroke-width="5"/>' for x in range(80, 1500, 110))
       # moldura da janela (o miolo fica transparente via máscara)
       + '<defs><mask id="m"><rect width="1280" height="720" fill="#fff"/><rect x="420" y="96" width="440" height="280" fill="#000"/></mask></defs>'
       + f'<g mask="url(#m)"><rect x="396" y="72" width="488" height="328" rx="10" fill="#FFFFFF" stroke="{INK}" stroke-width="8"/></g>'
       + f'<rect x="420" y="96" width="440" height="280" fill="none" stroke="{INK}" stroke-width="8"/>'
       + f'<line x1="640" y1="96" x2="640" y2="376" stroke="{INK}" stroke-width="10"/><line x1="640" y1="96" x2="640" y2="376" stroke="#FFFFFF" stroke-width="4"/>'
       + f'<rect x="380" y="392" width="520" height="22" rx="6" fill="#FFFFFF" stroke="{INK}" stroke-width="8"/>'
       + f'<path d="M340 52 L430 52 Q410 220 440 420 L340 420 Z" fill="#C2302A" stroke="{INK}" stroke-width="8"/>'
       + f'<path d="M940 52 L850 52 Q870 220 840 420 L940 420 Z" fill="#C2302A" stroke="{INK}" stroke-width="8"/>'
       + f'<rect x="320" y="40" width="640" height="16" rx="8" fill="#8B5E3C" stroke="{INK}" stroke-width="6"/>'
       # quadro com o "sonho" (um prédio) e um relógio
       + f'<rect x="96" y="120" width="170" height="130" rx="6" fill="#C68A4E" stroke="{INK}" stroke-width="8"/><rect x="114" y="138" width="134" height="94" fill="#BFE3F7" stroke="{INK}" stroke-width="5"/>'
       + f'<path d="M146 222 L146 182 L180 160 L214 182 L214 222 Z" fill="#FFF3D6" stroke="{INK}" stroke-width="5"/><rect x="172" y="196" width="16" height="26" fill="#2E86DE"/>'
       + f'<circle cx="1110" cy="170" r="52" fill="#FFF3D6" stroke="{INK}" stroke-width="8"/><path d="M1110 170 L1110 136 M1110 170 L1134 182" stroke="{INK}" stroke-width="7" stroke-linecap="round"/>'
       # vaso de planta
       + f'<path d="M1080 420 L1160 420 L1150 520 L1090 520 Z" fill="#C2302A" stroke="{INK}" stroke-width="8"/>'
       + "".join(f'<ellipse cx="{1120 + dx}" cy="{380 + dy}" rx="18" ry="46" fill="#3FA66B" stroke="{INK}" stroke-width="6" transform="rotate({r} {1120 + dx} {380 + dy})"/>' for dx, dy, r in ((-30, 10, -30), (30, 10, 30), (0, -14, 0)))
       )
salvar(esc, os.path.join(C, "escritorio.png"), 1280, 720)

# brilho de estrela para "acordo fechado" (4 pontas)
estrela = f'<path d="M60 4 L74 46 L116 60 L74 74 L60 116 L46 74 L4 60 L46 46 Z" {s(fill="#FFC93C", sw=6)}/>'
salvar(estrela, os.path.join(C, "estrela.png"), 120, 120)

# fita de inauguração (laço central); as duas pontas viram Line2D no Godot
laco = (f'<path d="M100 60 Q40 0 14 30 Q0 60 14 90 Q40 120 100 60 Z" {s(fill="#E74C3C")}/>'
        f'<path d="M100 60 Q160 0 186 30 Q200 60 186 90 Q160 120 100 60 Z" {s(fill="#E74C3C")}/>'
        f'<circle cx="100" cy="60" r="20" {s(fill="#C2302A")}/>')
salvar(laco, os.path.join(C, "laco.png"), 200, 120)
print("arte ok")

# Vaza a janela do escritório (o cenário de Fortaleza aparece por trás).
from PIL import Image
im = Image.open(os.path.join(C, "escritorio.png")).convert("RGBA")
px = im.load()
for y in range(100, 373):
    for x in range(441, 840):
        if not (634 <= x <= 646):
            px[x, y] = (0, 0, 0, 0)
im.save(os.path.join(C, "escritorio.png"))
print("janela vazada")
