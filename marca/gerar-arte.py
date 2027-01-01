#!/usr/bin/env python3
"""Identidade do Arvelix OS: gera os logotipos e os papéis de parede. Requer rsvg-convert.

Cada tema é uma função que recebe noite=True/False e devolve um SVG de 3840x2160.
Para criar um tema: escreva a função, registre em TEMAS e inclua a linha em temas.conf.
"""
import math, pathlib, random, subprocess
AQUI = pathlib.Path(__file__).resolve().parent
FORMAS = [
    ("M40,150 C40,72 96,28 158,28 C206,28 232,62 232,104 L150,104 L150,150Z", "#1467e6"),
    ("M40,150 L150,150 L150,232 C88,232 40,204 40,150Z", "#0a3fa8"),
    ("M150,104 L232,104 C236,146 212,176 186,190 C190,160 178,150 150,150Z", "#17213a"),
    ("M118,150 C118,122 134,104 158,104 L158,150 L150,190 C130,184 118,170 118,150Z", "#ffc61a"),
]

def arara():
    # O contorno branco mantém o desenho visível na barra escura e na tela preta de inicialização.
    c = "".join(f'<path d="{d}"/>' for d, _ in FORMAS)
    f = "".join(f'<path d="{d}" fill="{cor}"/>' for d, cor in FORMAS)
    return (f'<g transform="translate(-8,-2)"><g fill="#fff" stroke="#fff" stroke-width="16" stroke-linejoin="round">{c}</g>{f}'
            '<circle cx="160" cy="74" r="19" fill="#ffc61a"/><circle cx="160" cy="74" r="9" fill="#0b1530"/></g>')

def cruzeiro():
    # Cinco estrelas do Cruzeiro do Sul como pontos de uma rede, no losango da bandeira.
    p = [(128, 52, 25), (211, 121, 22), (128, 207, 31), (45, 129, 24), (155, 150, 13)]
    b = ('<defs><linearGradient id="f" x2="1" y2="1"><stop stop-color="#1b5fb8"/><stop offset="1" stop-color="#0a2352"/></linearGradient></defs>'
         '<rect x="6" y="6" width="244" height="244" rx="62" fill="url(#f)"/>'
         '<path d="M128,52L211,121L128,207L45,129Z" fill="none" stroke="#2fd3c6" stroke-width="15" stroke-linejoin="round"/>')
    return b + "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{"#ffc931" if i == 2 else "#fff"}"/>' for i, (x, y, r) in enumerate(p))

def svg(w, h, corpo):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{corpo}</svg>'

def tema_arara(noite):
    rnd = random.Random(9); w, h, s = 3840, 2160, 240
    if noite:
        base, tons, vivas = "#071531", ["#071531", "#0a1d44", "#0d2759", "#123472", "#060f26"], ["#ffc61a", "#e0a000", "#128a69"]
    else:
        base, tons, vivas = "#0a3fa8", ["#0a3fa8", "#0d4dc4", "#1467e6", "#2b86f5", "#083489"], ["#ffc61a", "#ffb000", "#1bb58a"]
    b = [f'<rect width="{w}" height="{h}" fill="{base}"/>']
    for j in range(10):
        for i in range(17):
            x, y = i*s, j*s
            t = i/17 + (1 - j/10)*.4
            cor = tons[min(4, max(0, int(t*3.1 + rnd.uniform(-.7, .7))))]
            if t > 1.0 and rnd.random() < .34:
                cor = rnd.choice(vivas)
            d = [f"M{x},{y}h{s}a{s},{s} 0 0 1 -{s},{s}z", f"M{x+s},{y}v{s}a{s},{s} 0 0 1 -{s},-{s}z",
                 f"M{x+s},{y+s}h-{s}a{s},{s} 0 0 1 {s},-{s}z", f"M{x},{y+s}v-{s}a{s},{s} 0 0 1 {s},{s}z"][rnd.randrange(4)]
            b.append(f'<path d="{d}" fill="{cor}"/>')
    return svg(w, h, "".join(b))

def png(origem, destino, largura):
    subprocess.run(["rsvg-convert", "-w", str(largura), str(origem), "-o", str(destino)], check=True)


W, H = 3840, 2160

def degrade(ident, cores, extra='x2="0" y2="1"'):
    p = "".join(f'<stop offset="{i/(len(cores)-1):.2f}" stop-color="{c}"/>' for i, c in enumerate(cores))
    return f'<linearGradient id="{ident}" x1="0" y1="0" {extra}>{p}</linearGradient>'

def ceu(cores):
    return f'<defs>{degrade("ceu", cores)}</defs><rect width="{W}" height="{H}" fill="url(#ceu)"/>'

def astro(x, y, r, cor, brilho):
    return (f'<defs><radialGradient id="halo"><stop offset="0" stop-color="{cor}" stop-opacity="{brilho}"/><stop offset="1" stop-color="{cor}" stop-opacity="0"/></radialGradient></defs>'
            f'<circle cx="{x}" cy="{y}" r="{r*6}" fill="url(#halo)"/><circle cx="{x}" cy="{y}" r="{r}" fill="{cor}"/>')

def estrelas(rnd, n, ate):
    return "".join(f'<circle cx="{rnd.randrange(W)}" cy="{rnd.randrange(ate)}" r="{rnd.uniform(1.4,4):.1f}" fill="#fff" opacity="{rnd.uniform(.25,.9):.2f}"/>' for _ in range(n))

def relevo(rnd, base, amp, cor, ondas=3):
    f = [(rnd.uniform(.6, 2.4), rnd.uniform(0, 6.3), rnd.uniform(.4, 1)) for _ in range(ondas)]
    pts = " L".join(f"{x},{base - amp*sum(k*math.sin(x/W*6.28*q+s) for q, s, k in f)/2:.0f}" for x in range(0, W+41, 40))
    return f'<path d="M0,{H} L{pts} L{W},{H}Z" fill="{cor}"/>'

def coqueiro(x, y, alt, inclina, cor, rnd):
    tx, ty = x + inclina, y - alt
    b = [f'<path d="M{x-16},{y} Q{x+inclina*.15:.0f},{y-alt*.55:.0f} {tx-6},{ty} L{tx+8},{ty} Q{x+inclina*.15+26:.0f},{y-alt*.5:.0f} {x+22},{y}Z" fill="{cor}"/>']
    for g in range(-200, 21, 27):
        a = math.radians(g + rnd.uniform(-7, 7)); c = alt*rnd.uniform(.36, .46)
        px, py = tx + math.cos(a)*c, ty + math.sin(a)*c*.75 + c*.28
        mx, my = tx + math.cos(a)*c*.55, ty + math.sin(a)*c*.75 - c*.16
        b.append(f'<path d="M{tx},{ty} Q{mx:.0f},{my:.0f} {px:.0f},{py:.0f} Q{mx:.0f},{my+c*.2:.0f} {tx},{ty+9}Z" fill="{cor}"/>')
    return "".join(b)

def tema_litoral(noite):
    rnd = random.Random(4)
    if noite:
        c, luz, br = ["#0a1130", "#27306b", "#7a4a86"], "#fdf1d6", .3
        longe, medio, pedra, sombra, mar, brilho, frente = "#3a3a78", "#2a2d62", "#1c2150", "#151a42", ["#2c2f66", "#0c1234"], "#f6d9b0", "#070a20"
    else:
        c, luz, br = ["#3fa9e0", "#a9dcee", "#ffe9c4"], "#fffbe6", .6
        longe, medio, pedra, sombra, mar, brilho, frente = "#8cc3cf", "#5fa3ad", "#2f7d78", "#22655f", ["#4fc0cf", "#0f6f98"], "#ffffff", "#0d4a45"
    b = [ceu(c)]
    if noite: b.append(estrelas(rnd, 240, 1000))
    b.append(astro(1120, 860, 120, luz, br))
    b.append(relevo(rnd, 1330, 150, longe))
    b.append(relevo(rnd, 1400, 90, medio))
    # morros arredondados de granito à beira da baía
    b.append(f'<path d="M1980,1500 C2060,1400 2110,1300 2200,1290 C2310,1280 2360,1390 2440,1500Z" fill="{pedra}"/>')
    b.append(f'<path d="M2330,1500 C2420,1400 2440,1150 2490,960 C2530,800 2620,730 2710,735 C2830,745 2890,860 2930,1020 C2980,1210 3060,1390 3230,1500Z" fill="{pedra}"/>')
    b.append(f'<path d="M2710,735 C2830,745 2890,860 2930,1020 C2980,1210 3060,1390 3230,1500 L2860,1500 C2800,1300 2820,1000 2710,735Z" fill="{sombra}"/>')
    b.append(f'<defs>{degrade("mar", mar)}</defs><rect y="1490" width="{W}" height="{H-1490}" fill="url(#mar)"/>')
    for _ in range(90):
        y = 1505 + abs(rnd.gauss(0, 230)); k = (y-1490)/600
        x = 1120 + rnd.gauss(0, 130 + 330*k); l = rnd.uniform(40, 150)*(1+k)
        b.append(f'<rect x="{x-l/2:.0f}" y="{y:.0f}" width="{l:.0f}" height="{5+7*k:.0f}" rx="5" fill="{brilho}" opacity="{rnd.uniform(.12,.5):.2f}"/>')
    b.append(f'<path d="M2350,{H} C2700,1990 3150,1900 {W},1850 V{H}Z" fill="{frente}"/>')
    b += [coqueiro(3250, 1920, 760, -190, frente, rnd), coqueiro(3480, 1890, 980, 130, frente, rnd), coqueiro(3000, 1980, 520, -90, frente, rnd)]
    return svg(W, H, "".join(b))

def tema_chapada(noite):
    rnd = random.Random(12)
    if noite:
        c, luz, br = ["#120b2b", "#3c1f55", "#a5475a"], "#ffe3bd", .3
        m = ["#5b2f58", "#44234c", "#2f183d", "#1c0f2a"]; faixa, frente = "#7a3f5e", "#0e0719"
    else:
        c, luz, br = ["#f08a4b", "#fbbd6c", "#fff0cf"], "#fffbe8", .7
        m = ["#e7a071", "#d0764e", "#a9503a", "#7a352c"]; faixa, frente = "#efb184", "#43201c"
    b = [ceu(c)]
    if noite: b.append(estrelas(rnd, 260, 1100))
    b.append(astro(1250, 1010, 150, luz, br))
    def mesa(x, larg, topo, base, cor, listra):
        r = 46; e = larg*.16; pts = [(x, base), (x+e*.55, topo+(base-topo)*.45), (x+e*.7, topo+18), (x+e*.9, topo)]
        n = max(3, int(larg/170))
        for i in range(1, n): pts.append((x+e+(larg-2*e)*i/n, topo + rnd.uniform(-12, 14)))
        pts += [(x+larg-e*.9, topo), (x+larg-e*.7, topo+20), (x+larg-e*.55, topo+(base-topo)*.42), (x+larg, base)]
        d = " L".join(f"{a:.0f},{q:.0f}" for a, q in pts)
        s = f'<path d="M{d}Z" fill="{cor}"/>'
        for k in (.16, .27):
            y = topo + (base-topo)*k
            s += f'<path d="M{x+e*.72:.0f},{y:.0f} H{x+larg-e*.72:.0f}" stroke="{listra}" stroke-width="9" opacity=".45"/>'
        return s
    b += [mesa(-300, 1500, 1190, 1560, m[0], faixa), mesa(2050, 2200, 1120, 1560, m[0], faixa), relevo(rnd, 1520, 50, m[0])]
    b += [mesa(2480, 1700, 940, 1720, m[1], faixa), mesa(300, 760, 1330, 1700, m[1], faixa), relevo(rnd, 1680, 60, m[1])]
    b += [relevo(rnd, 1800, 80, m[2]), relevo(rnd, 1930, 70, m[3])]
    def buriti(x, y, alt):
        s = f'<rect x="{x-9}" y="{y-alt}" width="18" height="{alt+40}" fill="{frente}"/>'
        for g in range(-190, 11, 25):
            a = math.radians(g); cx, cy = x+math.cos(a)*alt*.2, y-alt+math.sin(a)*alt*.17
            f = "".join(f'<path d="M{x},{y-alt} L{cx+math.cos(a+t)*alt*.17:.0f},{cy+math.sin(a+t)*alt*.17:.0f}" stroke="{frente}" stroke-width="9" stroke-linecap="round"/>' for t in (-.5, -.25, 0, .25, .5))
            s += f
        return s
    b.append(relevo(rnd, 2050, 50, frente))
    b += [buriti(2560, 2020, 560), buriti(2750, 2040, 400), buriti(760, 2060, 460), buriti(3420, 2030, 480)]
    return svg(W, H, "".join(b))

def tema_amazonia(noite):
    rnd = random.Random(8)
    if noite:
        c, luz, br = ["#04121c", "#0b2f3a", "#1f5f5c"], "#e9f7df", .3
        m = ["#1d5550", "#154541", "#0e3633", "#082724", "#041816"]; rio = ["#6fb7a8", "#1c5a5e"]
    else:
        c, luz, br = ["#8fd3d9", "#cdeedd", "#fdf6d8"], "#fffdf0", .7
        m = ["#9ed0b4", "#6fb58f", "#3f946b", "#1f704d", "#0f4a34"]; rio = ["#f3fbf0", "#5fb9c4"]
    b = [ceu(c)]
    if noite: b.append(estrelas(rnd, 220, 850))
    b.append(astro(2550, 700, 130, luz, br))
    def copa(base, amp, r, cor):
        s = [relevo(rnd, base, amp, cor)]
        f = rnd.uniform(0, 6)
        for x in range(-60, W+80, int(r*.8)):
            y = base - amp*.25*math.sin(x/W*9+f)
            s.append(f'<circle cx="{x+rnd.uniform(-20,20):.0f}" cy="{y+rnd.uniform(-r*.25,r*.3):.0f}" r="{r*rnd.uniform(.7,1.15):.0f}" fill="{cor}"/>')
        s.append(f'<rect y="{base+r*.1:.0f}" width="{W}" height="{H}" fill="{cor}"/>')
        return "".join(s)
    b += [copa(1080, 110, 52, m[0]), copa(1200, 90, 70, m[1]), copa(1330, 60, 92, m[2])]
    b.append(f'<defs>{degrade("rio", rio)}</defs>'
             f'<path d="M2380,1335 C2100,1370 1750,1385 1780,1440 C1820,1510 2560,1500 2600,1600 C2650,1730 1300,1720 1130,1900 C1040,2000 1060,2080 1120,{H} L2620,{H} C2380,2010 2500,1930 2850,1830 C3230,1720 3240,1570 2800,1480 C2560,1430 2250,1430 2420,1335Z" fill="url(#rio)"/>')
    def margem(pts, r, cor):
        return "".join(f'<circle cx="{x+rnd.uniform(-22,22):.0f}" cy="{y+rnd.uniform(-20,20):.0f}" r="{r*rnd.uniform(.7,1.2):.0f}" fill="{cor}"/>' for x, y in pts)
    esq = [(x, 1960 + 130*math.sin(x/420) + max(0, (x-600)*.28)) for x in range(-60, 1120, 74)]
    dir_ = [(x, 2130 - (x-2560)*.2 + 45*math.sin(x/300)) for x in range(2580, W+80, 74)]
    for dy, r, cor in ((-60, 150, m[3]), (120, 170, m[4])):
        b.append(margem([(x, y+dy) for x, y in esq], r, cor)); b.append(margem([(x, y+dy) for x, y in dir_], r, cor))
    b.append(f'<path d="M0,2080 H700 V{H} H0Z M3000,2140 H{W} V{H} H3000Z" fill="{m[4]}"/>')
    for x, y, e in ((1500, 760, 1), (1640, 700, .8), (1760, 780, .7), (1390, 690, .6)):   # garças
        b.append(f'<path transform="translate({x},{y}) scale({e})" d="M-70,-26 Q-32,-44 0,0 Q32,-44 70,-26 Q34,-24 0,20 Q-34,-24 -70,-26Z" fill="#ffffff" opacity=".92"/>')
    return svg(W, H, "".join(b))

def tema_cruzeiro(noite):
    rnd = random.Random(5)
    if noite: c, lin, pt, l, n, d = ["#050b1e", "#0b2450", "#0f4a66"], "#4fb3d9", "#cfeaff", "#2fd3c6", "#ffffff", "#ffc931"
    else:     c, lin, pt, l, n, d = ["#e9f3fb", "#cfe4f4", "#b5dfe2"], "#3f86b5", "#2a6f9f", "#1a9c98", "#0b2f63", "#f0a800"
    b = [ceu(c)]
    pts = [(rnd.uniform(0, W), rnd.uniform(0, H)) for _ in range(170)]
    for i, (x, y) in enumerate(pts):
        for X, Y in pts[i+1:]:
            if math.hypot(X-x, Y-y) < 245 and not (1950 < x < 3400 and 520 < y < 1750):
                b.append(f'<path d="M{x:.0f},{y:.0f}L{X:.0f},{Y:.0f}" stroke="{lin}" stroke-opacity=".28" stroke-width="3"/>')
        b.append(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{rnd.uniform(2.5,7):.1f}" fill="{pt}" opacity="{rnd.uniform(.35,.9):.2f}"/>')
    e = [(2670, 560, 62), (3210, 1010, 52), (2670, 1580, 84), (2120, 1060, 60), (2840, 1230, 32)]
    b.append(f'<path d="M2670,560 L3210,1010 L2670,1580 L2120,1060Z" fill="none" stroke="{l}" stroke-width="14" stroke-linejoin="round"/>')
    b += [f'<circle cx="{x}" cy="{y}" r="{r}" fill="{d if i == 2 else n}"/>' for i, (x, y, r) in enumerate(e)]
    return svg(W, H, "".join(b))

def tema_calcadao(noite):
    if noite: base, t, v, a = "#10171f", ["#1b2631", "#223140", "#1b2631"], "#00b37a", "#ffce3a"
    else:     base, t, v, a = "#f6f3ea", ["#e8e3d5", "#dcd6c5", "#e8e3d5"], "#00a06c", "#f5b700"
    b = [f'<rect width="{W}" height="{H}" fill="{base}"/>']
    for i in range(-1, 13):
        amp, y, e = 52 + i*9, 120 + i*184, 92
        f = lambda x: amp*math.sin(x/1240*2*math.pi)
        up = " ".join(f"{x},{y+f(x):.0f}" for x in range(0, W+1, 20)); dn = " ".join(f"{x},{y+e+f(x):.0f}" for x in range(W, -1, -20))
        b.append(f'<path d="M{up} L{dn}Z" fill="{v if i == 7 else a if i == 9 else t[i % 3]}"/>')
    return svg(W, H, "".join(b))

def tema_circuito(noite):
    rnd = random.Random(21)
    if noite: c, tr, tr2, no, acc = ["#04141a", "#06242b", "#083238"], "#0f5a5e", "#1b8f8b", "#7fe3d6", "#ffc931"
    else:     c, tr, tr2, no, acc = ["#eef6f5", "#dfeeec", "#cfe5e2"], "#a9cfcb", "#4f9f9b", "#0b6b6b", "#e39a00"
    b = [ceu(c)]
    passo, livre = 60, set()
    for k in range(150):
        x, y = rnd.randrange(0, W//passo+1), rnd.randrange(0, H//passo+1)
        dx, dy = rnd.choice([(1, 0), (-1, 0), (0, 1), (0, -1)])
        pts = [(x, y)]
        for _ in range(rnd.randrange(3, 7)):
            n = rnd.randrange(2, 9)
            for _ in range(n):
                x, y = x+dx, y+dy
                if (x, y) in livre: break
                livre.add((x, y)); pts.append((x, y))
            else:
                if dx and dy: dx, dy = rnd.choice([(dx, 0), (0, dy)])      # trilha em 45 graus e de volta à reta
                elif dx: dy = rnd.choice([-1, 1])
                else: dx = rnd.choice([-1, 1])
                continue
            break
        if len(pts) < 5: continue
        cor, lg = (tr2, 9) if k % 5 == 0 else (tr, 7)
        b.append(f'<path d="M{" L".join(f"{px*passo},{py*passo}" for px, py in pts)}" fill="none" stroke="{cor}" stroke-width="{lg}" stroke-linejoin="round" stroke-linecap="round"/>')
        for px, py in (pts[0], pts[-1]):
            b.append(f'<circle cx="{px*passo}" cy="{py*passo}" r="17" fill="{c[1]}" stroke="{acc if k % 16 == 0 else no if k % 5 == 0 else tr2}" stroke-width="8"/>')
    return svg(W, H, "".join(b))

def tema_aurora(noite):
    if noite: base, m = ["#0b0a24", "#171040", "#0c1a3a"], [("#5b2fd0", .75), ("#0fa3a3", .6), ("#c2368f", .55), ("#1c49d8", .7)]
    else:     base, m = ["#f3efff", "#e7ecff", "#fdf0f4"], [("#b49bff", .8), ("#8fe3dc", .8), ("#ffb3d1", .8), ("#9dbdff", .85)]
    pos = [(700, 500, 1500), (3000, 350, 1300), (3250, 1850, 1500), (1150, 1900, 1400)]
    d = "".join(f'<radialGradient id="m{i}"><stop offset="0" stop-color="{c}" stop-opacity="{o}"/><stop offset=".55" stop-color="{c}" stop-opacity="{o*.35:.2f}"/><stop offset="1" stop-color="{c}" stop-opacity="0"/></radialGradient>' for i, (c, o) in enumerate(m))
    b = [ceu(base), f"<defs>{d}</defs>"] + [f'<circle cx="{x}" cy="{y}" r="{r}" fill="url(#m{i})"/>' for i, (x, y, r) in enumerate(pos)]
    brilho = "#ffffff"
    for i in range(7):
        y = 760 + i*120; a = 190 - i*16
        pts = " ".join(f"{x},{y + a*math.sin(x/W*6.28*1.1 + i*.34) + a*.4*math.sin(x/W*6.28*2.3 + i*.5):.0f}" for x in range(-40, W+41, 40))
        b.append(f'<polyline points="{pts}" fill="none" stroke="{brilho}" stroke-width="5" opacity="{(.34 if noite else .75) - i*.035:.2f}"/>')
    return svg(W, H, "".join(b))

def tema_grafite(noite):
    if noite: c, f = ["#15181d", "#1e232a", "#14171c"], ["#262c35", "#2d343f", "#343d4a"]
    else:     c, f = ["#eceff3", "#e2e6ec", "#d8dde5"], ["#d5dbe4", "#c9d1dc", "#bcc6d4"]
    b = [ceu(c)]
    for i, (desl, cor) in enumerate(((1500, f[0]), (2150, f[1]), (2800, f[2]))):
        b.append(f'<path d="M{desl},{H} L{desl+1250},0 L{W},0 L{W},{H}Z" fill="{cor}"/>')
    return svg(W, H, "".join(b))

TEMAS = {"arara": tema_arara, "litoral": tema_litoral, "chapada": tema_chapada,
         "amazonia": tema_amazonia, "cruzeiro": tema_cruzeiro, "calcadao": tema_calcadao,
         "circuito": tema_circuito, "aurora": tema_aurora, "grafite": tema_grafite}

if __name__ == "__main__":
    (AQUI/"logos").mkdir(exist_ok=True)
    for nome, desenho in (("arara", arara), ("cruzeiro", cruzeiro)):
        t = AQUI/"logos"/f"{nome}.svg"
        t.write_text(svg(256, 256, desenho())); png(t, t.with_suffix(".png"), 512)
    (AQUI/"fundos").mkdir(exist_ok=True)
    for tema, desenhar in TEMAS.items():
        for modo in ("claro", "escuro"):
            t = AQUI/"fundos"/f"{tema}-{modo}.svg"
            t.write_text(desenhar(modo == "escuro")); png(t, t.with_suffix(".png"), W); t.unlink()
