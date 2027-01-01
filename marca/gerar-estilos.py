#!/usr/bin/env python3
"""Estilos do Plasma (barra, menus e avisos) e bordas de janela do Arvelix, desenhados aqui: sem arte de terceiros.

gerar-estilos.py PASTA   escreve PASTA/usr/share/plasma/desktoptheme e PASTA/usr/share/aurorae/themes
"""
import json
import sys
from pathlib import Path

RAIZ = Path(sys.argv[1]) / "usr/share"

# id: nome, curva dos cantos, opacidade, contorno (classe de cor, opacidade), sempre escuro
ESTILOS = {
    "arvelix-vidro": ("Arvelix Vidro", 12, .60, ("Text", .14), False),
    "arvelix-curvas": ("Arvelix Curvas", 20, .92, ("Text", .08), False),
    "arvelix-neon": ("Arvelix Neon", 10, .82, ("Highlight", .95), False),
    "arvelix-solido": ("Arvelix Sólido", 3, 1, ("Text", .20), False),
    "arvelix-noite": ("Arvelix Noite", 12, .86, ("Text", .12), True),
}
CLASSES = {"Text": "#232629", "Background": "#eff0f1", "Highlight": "#3daee9"}


def gradientes(t, r, forca, pre=""):
    """Sombra que nasce na borda do quadro (a r do centro do canto) e some em t."""
    passos = "".join(f'<stop offset="{(r + (t - r) * k) / t:.3f}" stop-color="#000" stop-opacity="{forca * (1 - k) ** 2.4:.4f}"/>' for k in [i / 8 for i in range(9)])
    s = ""
    for nome, x, y in (("se", 0, 0), ("sd", 1, 0), ("ie", 0, 1), ("id", 1, 1)):
        s += f'<radialGradient id="{pre}c{nome}" gradientUnits="userSpaceOnUse" cx="{t * (1 - x)}" cy="{t * (1 - y)}" r="{t}">{passos}</radialGradient>'
    for nome, a in (("cima", (0, t, 0, 0)), ("baixo", (0, 0, 0, t)), ("esq", (t, 0, 0, 0)), ("dir", (0, 0, t, 0))):
        s += f'<linearGradient id="{pre}l{nome}" gradientUnits="userSpaceOnUse" x1="{a[0]}" y1="{a[1]}" x2="{a[2]}" y2="{a[3]}">{passos}</linearGradient>'
    return s


def nove(t, m, caixa, ox, oy):
    """As nove peças de um quadro: devolve (nome, x, y, largura, altura)."""
    xs, ys = ((0, t), (t, m), (t + m, t)), ((0, t), (t, m), (t + m, t))
    nomes = (("topleft", "top", "topright"), ("left", "center", "right"), ("bottomleft", "bottom", "bottomright"))
    for j, (y, h) in enumerate(ys):
        for i, (x, w) in enumerate(xs):
            yield caixa + nomes[j][i], ox + x, oy + y, w, h, i, j


def canto(i, j, r):
    """Quarto de círculo cheio na peça do canto (r x r)."""
    return {(0, 0): f"M{r},0 A{r},{r} 0 0 0 0,{r} H{r} Z", (2, 0): f"M0,0 A{r},{r} 0 0 1 {r},{r} H0 Z",
            (0, 2): f"M0,0 A{r},{r} 0 0 0 {r},{r} V0 Z", (2, 2): f"M{r},0 A{r},{r} 0 0 1 0,{r} V0 Z"}[i, j]


def arco(i, j, r):
    """Contorno de 1 px por dentro do canto. É forma cheia, não traço: o traço passa da peça e deixa riscos nas emendas."""
    k = r - 1
    return {(0, 0): f"M{r},0 A{r},{r} 0 0 0 0,{r} H1 A{k},{k} 0 0 1 {r},1 Z", (2, 0): f"M0,0 A{r},{r} 0 0 1 {r},{r} H{k} A{k},{k} 0 0 0 0,1 Z",
            (0, 2): f"M0,0 A{r},{r} 0 0 0 {r},{r} V{k} A{k},{k} 0 0 1 1,0 Z", (2, 2): f"M{r},0 A{r},{r} 0 0 1 0,{r} V{k} A{k},{k} 0 0 0 {k},0 Z"}[i, j]


def fundo(r, opacidade, contorno, margem, sombra=True):
    """SVG de fundo no formato que o Plasma recorta em nove peças."""
    classe, forca = contorno
    m, p = 32, 14
    css = "".join(f".ColorScheme-{k}{{color:{v};stop-color:{v};}}" for k, v in CLASSES.items())
    s = ""
    lados = {(1, 0): (0, 0, m, 1), (1, 2): (0, r - 1, m, 1), (0, 1): (0, 0, 1, m), (2, 1): (r - 1, 0, 1, m)}
    for nome, x, y, w, h, i, j in nove(r, m, "", 20, 20):
        s += f'<g id="{nome}" transform="translate({x},{y})">'
        forma = f'<path d="{canto(i, j, r)}"' if i != 1 and j != 1 else f'<rect width="{w}" height="{h}"'
        s += forma + f' class="ColorScheme-Background" style="fill:currentColor;fill-opacity:{opacidade}"/>'
        if i != 1 and j != 1:
            s += f'<path d="{arco(i, j, r)}" class="ColorScheme-{classe}" style="fill:currentColor;fill-opacity:{forca}"/>'
        elif (i, j) in lados:
            a = lados[i, j]
            s += f'<rect x="{a[0]}" y="{a[1]}" width="{a[2]}" height="{a[3]}" class="ColorScheme-{classe}" style="fill:currentColor;fill-opacity:{forca}"/>'
        s += "</g>"
    for nome, x, y, w, h, i, j in nove(r, m, "mask-", 140, 20):
        s += f'<path id="{nome}" transform="translate({x},{y})" d="{canto(i, j, r)}"/>' if i != 1 and j != 1 else f'<rect id="{nome}" x="{x}" y="{y}" width="{w}" height="{h}"/>'
    lado = 2 * r + m
    for eixo, x, y in (("top", 30, 20), ("bottom", 30, 20 + lado - margem), ("left", 20, 40), ("right", 20 + lado - margem, 40)):
        w, h = (4, margem) if eixo in ("top", "bottom") else (margem, 4)
        s += f'<rect id="hint-{eixo}-margin" x="{x}" y="{y}" width="{w}" height="{h}" fill="#f0f"/>'
    d = ""
    if sombra:
        t = r + p
        d = gradientes(t, r, .34)
        pinta = {(0, 0): "cse", (2, 0): "csd", (0, 2): "cie", (2, 2): "cid", (1, 0): "lcima", (1, 2): "lbaixo", (0, 1): "lesq", (2, 1): "ldir"}
        for nome, x, y, w, h, i, j in nove(t, m, "shadow-", 20, 160):
            if (i, j) == (1, 1):
                s += f'<rect id="{nome}" x="{x}" y="{y}" width="{w}" height="{h}" style="opacity:0.001"/>'
                continue
            # a sombra não entra por baixo do quadro: ele é translúcido e escureceria
            if i != 1 and j != 1:
                ax, ay = (t if i == 0 else 0), (t if j == 0 else 0)
                furo = f"M0,0 H{t} V{t} H0 Z M{ax},{ay} " + {(0, 0): f"V{p} A{r},{r} 0 0 0 {p},{t} Z", (2, 0): f"V{p} A{r},{r} 0 0 1 {r},{t} Z",
                                                             (0, 2): f"V{r} A{r},{r} 0 0 1 {p},0 Z", (2, 2): f"V{r} A{r},{r} 0 0 0 {r},0 Z"}[i, j]
            elif i == 1:
                furo = f"M0,{0 if j == 0 else r} h{w} v{p} h-{w} Z"
            else:
                furo = f"M{0 if i == 0 else r},0 h{p} v{h} h-{p} Z"
            s += (f'<g id="{nome}" transform="translate({x},{y})"><rect width="{w}" height="{h}" style="opacity:0.001"/>'
                  f'<path d="{furo}" fill-rule="evenodd" fill="url(#{pinta[i, j]})"/></g>')
        fim = 2 * t + m
        for eixo, x, y in (("top", 60, 160), ("bottom", 60, 160 + fim - p), ("left", 20, 200), ("right", 20 + fim - p, 200)):
            w, h = (4, p) if eixo in ("top", "bottom") else (p, 4)
            s += f'<rect id="shadow-hint-{eixo}-margin" x="{x}" y="{y}" width="{w}" height="{h}" fill="#f0f"/><rect id="shadow-hint-{eixo}-inset" x="{x}" y="{y}" width="{w}" height="{h}" fill="#0f0"/>'
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="300" height="300" viewBox="0 0 300 300"><defs>'
            f'<style type="text/css" id="current-color-scheme">{css}</style>{d}</defs>{s}</svg>\n')


def gravar(arq, texto):
    arq.parent.mkdir(parents=True, exist_ok=True)
    arq.write_text(texto)


for ident, (nome, r, op, contorno, noite) in ESTILOS.items():
    P = RAIZ / "plasma/desktoptheme" / ident
    for pasta, o in (("", 1), ("solid", 1), ("translucent", op)):
        for peca, margem, sombra in (("dialogs/background", 4, True), ("widgets/panel-background", 4, True), ("widgets/tooltip", 6, True), ("widgets/background", 10, False)):
            gravar(P / pasta / f"{peca}.svg", fundo(r, o, contorno, margem, sombra))
    gravar(P / "metadata.json", json.dumps({"KPackageStructure": "Plasma/Theme", "KPlugin": {
        "Id": ident, "Name": nome, "Authors": [{"Name": "Arvelix OS"}], "License": "CC-BY-SA-4.0", "Category": "Plasma Theme", "Version": "1.0"},
        "X-Plasma-API": "5.0"}, ensure_ascii=False, indent=1) + "\n")
    # ajuste à barra: fica opaca quando uma janela maximizada encosta nela
    gravar(P / "plasmarc", f"[ContrastEffect]\nenabled=true\ncontrast=0.3\nintensity={'0.7' if noite else '1.0'}\nsaturation=1.7\n\n[AdaptiveTransparency]\nenabled=true\n")
    if noite:
        gravar(P / "colors", Path(__file__).with_name("breeze").joinpath("BreezeDark.colors").read_text().replace("61,174,233", "47,211,198"))

# ------------------------------------------------------------------ bordas das janelas (Aurorae)
# id: nome, curva, altura do título, lado do botão, espaço entre botões, desenho dos botões
BORDAS = {
    "Arvelix": ("Arvelix", 12, 32, 20, 8, "linha"),
    "Arvelix-Pontos": ("Arvelix Pontos", 12, 32, 16, 9, "ponto"),
    "Arvelix-Fina": ("Arvelix Fina", 6, 22, 16, 8, "linha"),
    "Arvelix-Neon": ("Arvelix Neon", 10, 32, 20, 8, "neon"),
}
MODOS = {  # fundo ativo, fundo inativo, texto, texto inativo, contorno
    "claro": ("#dee0e2", "#eff0f1", "#232629", "#7f8388", "#00000030"),
    "escuro": ("#292c30", "#202326", "#fcfcfc", "#8b9096", "#ffffff22"),
}
NEON = {"claro": ("#ffffff", "#f3f6fb", "#14233f", "#7a879c", "#0f9fa8"), "escuro": ("#0c1630", "#101a33", "#e8eefb", "#7f8daa", "#2fd3c6")}
SINAIS = {"close": "M{a},{a} L{b},{b} M{b},{a} L{a},{b}", "minimize": "M{a},{c} H{b}", "maximize": "M{a},{a} H{b} V{b} H{a} Z",
          "restore": "M{a},{d} H{e} V{b} H{a} Z M{d},{d} V{a} H{b} V{e} H{e}"}
PONTOS = {"close": "#ef5f57", "minimize": "#f5bd2f", "maximize": "#2bc24c", "restore": "#2bc24c"}


def cor(c):
    """#rrggbbaa vira cor e opacidade, que o SVG do Qt entende."""
    return (c[:7], int(c[7:], 16) / 255) if len(c) == 9 else (c, 1)


def moldura(r, altura, cores, neon):
    p = 26
    t, m = p + r, 64
    d, s = "", ""
    for prefixo, fundo_, forca in (("decoration-", cores[0], .42), ("decoration-inactive-", cores[1], .22)):
        pre = "i" if "inactive" in prefixo else "a"
        d += gradientes(t, r, forca, pre)
        linha, op = cor(cores[4])
        if pre == "i" and neon:
            linha, op = cores[3], .5
        pinta = {(0, 0): "cse", (2, 0): "csd", (0, 2): "cie", (2, 2): "cid", (1, 0): "lcima", (1, 2): "lbaixo", (0, 1): "lesq", (2, 1): "ldir"}
        for nome, x, y, w, h, i, j in nove(t, m, prefixo, 0, 0 if pre == "a" else 300):
            s += f'<g id="{nome}" transform="translate({x},{y})">'
            risco = f'fill="{linha}" fill-opacity="{op:.3f}"'
            if (i, j) == (1, 1):
                s += f'<rect width="{w}" height="{h}" fill="{fundo_}"/>'
            elif i != 1 and j != 1:
                s += f'<rect width="{t}" height="{t}" fill="url(#{pre}{pinta[i, j]})"/>'
                ox, oy = (p if i == 0 else 0), (p if j == 0 else 0)
                if j == 0:
                    s += f'<g transform="translate({ox},{oy})"><path d="{canto(i, j, r)}" fill="{fundo_}"/><path d="{arco(i, j, r)}" {risco}/></g>'
                else:   # embaixo a janela é reta
                    x0 = 0 if i == 0 else r - 1
                    s += f'<g transform="translate({ox},{oy})"><rect width="{r}" height="{r}" fill="{fundo_}"/><path d="M{x0},0 h1 v{r} h-1 Z M{1 if i == 0 else 0},{r - 1} h{r - 1} v1 h-{r - 1} Z" {risco}/></g>'
            else:
                s += f'<rect width="{w}" height="{h}" fill="url(#{pre}{pinta[i, j]})"/>'
                x, y, w2, h2, l = {(1, 0): (0, p, m, r, f"M0,{p} h{m} v1 h-{m} Z"), (1, 2): (0, 0, m, r, f"M0,{r - 1} h{m} v1 h-{m} Z"),
                                   (0, 1): (p, 0, r, m, f"M{p},0 h1 v{m} h-1 Z"), (2, 1): (0, 0, r, m, f"M{r - 1},0 h1 v{m} h-1 Z")}[i, j]
                s += f'<rect x="{x}" y="{y}" width="{w2}" height="{h2}" fill="{fundo_}"/><path d="{l}" {risco}/>'
            s += "</g>"
    for k, (nome, c) in enumerate((("decoration-maximized-center", cores[0]), ("decoration-maximized-inactive-center", cores[1]))):
        s += f'<rect id="{nome}" x="{k * 80}" y="600" width="64" height="64" fill="{c}"/>'
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="400" height="700" viewBox="0 0 400 700"><defs>{d}</defs>{s}</svg>\n'


def botao(qual, lado, desenho, cores):
    s = ""
    c = lado / 2
    a, b = lado * .32, lado * .68
    sinal = SINAIS[qual].format(a=f"{a:.2f}", b=f"{b:.2f}", c=f"{c:.2f}", d=f"{lado * .41:.2f}", e=f"{lado * .59:.2f}")
    for k, estado in enumerate(("active", "hover", "pressed", "inactive", "inactive-hover", "deactivated")):
        sobre, aperta = "hover" in estado, estado == "pressed"
        parado = estado in ("inactive", "deactivated")
        s += f'<g id="{estado}-center" transform="translate({k * (lado + 4)},0)"><rect width="{lado}" height="{lado}" style="opacity:0.001"/>'
        traco, opt = cores[3] if parado else cores[2], 1
        if desenho == "ponto":
            s += f'<circle cx="{c}" cy="{c}" r="{c - 1}" fill="{cores[3] if parado else PONTOS[qual]}" fill-opacity="{.45 if parado else .75 if aperta else 1}"/>'
            traco, opt = "#3a2a10", .75 if sobre or aperta else 0
        elif sobre or aperta:
            fecha = qual == "close"
            base = "#e5484d" if fecha else cores[4][:7] if desenho == "neon" else cores[2]
            s += f'<circle cx="{c}" cy="{c}" r="{c}" fill="{base}" fill-opacity="{(.8 if aperta else 1) if fecha else .34 if aperta else .18}"/>'
            traco = "#ffffff" if fecha else cores[2]
        elif desenho == "neon" and not parado:
            traco = cores[4]
        if opt:
            s += f'<path d="{sinal}" style="fill:none;stroke:{traco};stroke-opacity:{opt};stroke-width:1.3;stroke-linecap:round;stroke-linejoin:round"/>'
        s += "</g>"
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{6 * (lado + 4)}" height="{lado}" viewBox="0 0 {6 * (lado + 4)} {lado}">{s}</svg>\n'


def rgb(c):
    return ",".join(str(int(c[i:i + 2], 16)) for i in (1, 3, 5))


for ident, (nome, r, altura, lado, espaco, desenho) in BORDAS.items():
    for modo in MODOS:
        cores = (NEON if desenho == "neon" else MODOS)[modo]
        T = f"{ident}-{modo}"
        P = RAIZ / "aurorae/themes" / T
        gravar(P / "decoration.svg", moldura(r, altura, cores, desenho == "neon"))
        for b in SINAIS:
            gravar(P / f"{b}.svg", botao(b, lado, desenho, cores))
        meta = {"Id": T, "Name": f"{nome} {modo}", "Authors": [{"Name": "Arvelix OS"}], "License": "CC-BY-SA-4.0", "Version": "1.0"}
        gravar(P / "metadata.json", json.dumps({"KPlugin": meta}, ensure_ascii=False, indent=1) + "\n")
        gravar(P / "metadata.desktop", f"[Desktop Entry]\nName={nome} {modo}\nX-KDE-PluginInfo-Author=Arvelix OS\nX-KDE-PluginInfo-Name={T}\nX-KDE-PluginInfo-Version=1.0\nX-KDE-PluginInfo-License=CC-BY-SA-4.0\n")
        folga = (altura - lado) // 2
        gravar(P / f"{T}rc", f"""[General]
ActiveTextColor={rgb(cores[2])}
InactiveTextColor={rgb(cores[3])}
UseTextShadow=false
TitleAlignment=Center
TitleVerticalAlignment=Center
Animation=120
Shadow=true
LeftButtons=M
RightButtons=IAX

[Layout]
BorderLeft=1
BorderRight=1
BorderBottom=1
TitleEdgeTop=2
TitleEdgeBottom=2
TitleEdgeLeft=8
TitleEdgeRight=8
TitleEdgeTopMaximized=1
TitleEdgeBottomMaximized=1
TitleEdgeLeftMaximized=8
TitleEdgeRightMaximized=8
TitleBorderLeft=6
TitleBorderRight=6
TitleHeight={altura - 4}
ButtonWidth={lado}
ButtonHeight={lado}
ButtonSpacing={espaco}
ButtonMarginTop={max(0, folga - 2)}
ExplicitButtonSpacer=8
PaddingLeft=26
PaddingRight=26
PaddingTop=26
PaddingBottom=26
""")
