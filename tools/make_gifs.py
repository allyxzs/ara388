#!/usr/bin/env python3
"""Gera assets/demo.gif e assets/print.png do ARA 388 (820x460, PIL).

Identidade: labirinto de jardim visto de cima — sebes verdes, caminhos
de cascalho e placa de madeira. Sem gradiente, sem vidro, sem brilho.
O GIF percorre o caminho do labirinto enquanto os contadores mostram
n^3 contra 2^n e os resultados reais do núcleo Chapel.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

RAIZ = Path(__file__).resolve().parent.parent
W, H = 820, 460
FUNDO = (232, 223, 200)
SEBE = (46, 93, 51)
SEBE2 = (60, 115, 66)
CASCALHO = (217, 201, 163)
MADEIRA = (138, 90, 43)
MADEIRA_ESCURA = (109, 68, 32)
TEXTO = (61, 43, 22)
CREME = (247, 236, 210)

SERIF = "/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf"
SERIF_B = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"
MONO = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"


def fonte(caminho, tamanho):
    return ImageFont.truetype(caminho, tamanho)


PADRAO = [
    "SSSSCCSSSSSS",
    "SCCCCSCSSSCC",
    "SCSSSSCSCCCS",
    "SCCCSSSCCSSS",
    "SSSCSCCCCSCS",
    "CCCCSSSCSSSC",
]
# caminho percorrido no GIF (células de cascalho, em ordem)
CAMINHO = [(4, 0), (4, 1), (3, 1), (2, 1), (1, 1), (1, 2), (1, 3),
           (2, 3), (3, 3), (3, 4), (4, 4), (5, 4), (6, 4), (6, 3),
           (7, 3), (8, 3), (8, 2), (9, 2), (10, 2), (10, 1), (11, 1)]

CEL = 34
ORIGEM_X, ORIGEM_Y = 24, 24


def desenhar_base(d):
    d.rectangle([0, 0, W, H], fill=FUNDO)
    for y, linha in enumerate(PADRAO):
        for x, c in enumerate(linha):
            px, py = ORIGEM_X + x * CEL, ORIGEM_Y + y * CEL
            if c == "S":
                cor = SEBE2 if (x + y) % 3 == 0 else SEBE
            else:
                cor = CASCALHO
            d.rectangle([px, py, px + CEL - 1, py + CEL - 1], fill=cor)
    # placa de madeira
    d.rectangle([452, 24, 796, 118], fill=MADEIRA,
                outline=MADEIRA_ESCURA, width=5)
    d.text((624, 40), "ARA 388", font=fonte(SERIF_B, 34),
           fill=CREME, anchor="ma")
    d.text((624, 84), "complexidade computacional", font=fonte(SERIF, 16),
           fill=CREME, anchor="ma")


def quadro(passo):
    img = Image.new("RGB", (W, H), FUNDO)
    d = ImageDraw.Draw(img)
    desenhar_base(d)
    # rastro do caminho já percorrido
    for i, (x, y) in enumerate(CAMINHO[:passo]):
        px = ORIGEM_X + x * CEL + CEL // 2
        py = ORIGEM_Y + y * CEL + CEL // 2
        d.ellipse([px - 7, py - 7, px + 7, py + 7], fill=(176, 84, 44))
    if passo > 0:
        x, y = CAMINHO[min(passo, len(CAMINHO)) - 1]
        px = ORIGEM_X + x * CEL + CEL // 2
        py = ORIGEM_Y + y * CEL + CEL // 2
        d.ellipse([px - 10, py - 10, px + 10, py + 10],
                  fill=(247, 236, 210), outline=(176, 84, 44), width=3)

    # painel de contadores: n cresce com o passo
    n = 5 + passo * 2
    d.rectangle([452, 134, 796, 300], fill=(244, 236, 216),
                outline=(179, 155, 107), width=2)
    d.text((468, 146), "passos para n = %d" % n, font=fonte(SERIF_B, 19),
           fill=TEXTO)
    d.text((468, 186), "n^3  = %d" % (n ** 3), font=fonte(MONO, 19),
           fill=SEBE)
    d.text((468, 220), "2^n  = %d" % (2 ** n), font=fonte(MONO, 19),
           fill=(138, 90, 43))
    # barras em escala log2
    import math
    larg_poli = int(3 * math.log2(n) * 7)
    larg_expo = int(n * 7)
    d.rectangle([468, 254, 468 + min(larg_poli, 312), 268], fill=(122, 154, 77))
    d.rectangle([468, 276, 468 + min(larg_expo, 312), 290], fill=MADEIRA)

    # rodapé com resultados reais do núcleo
    d.rectangle([24, 316, 796, 436], fill=(244, 236, 216),
                outline=(179, 155, 107), width=2)
    linhas = [
        "O labirinto tem saída; achá-la é outra história",
        "3-SAT: 6 soluções em 64 atribuições; a 1ª é a 29ª testada, x=(0,0,1,1,1,0)",
        "maior clique {0, 1, 2, 3} = maior conjunto independente do complementar",
        "verificar o certificado: poucos literais. Buscar: até 2^n. Isso é NP.",
    ]
    for i, linha in enumerate(linhas):
        f = fonte(SERIF_B, 19) if i == 0 else fonte(SERIF, 16)
        d.text((40, 330 + i * 27), linha, font=f, fill=TEXTO)
    return img


def main():
    quadros = []
    total = len(CAMINHO) + 6
    for passo in range(total + 1):
        quadros.append(quadro(min(passo, len(CAMINHO))))
    # ~15 s: quadros a 680 ms
    quadros[0].save(RAIZ / "assets" / "demo.gif", save_all=True,
                    append_images=quadros[1:], duration=680, loop=0)
    quadro(len(CAMINHO)).save(RAIZ / "assets" / "print.png")
    print("demo.gif e print.png gerados:", len(quadros), "quadros")


if __name__ == "__main__":
    main()
