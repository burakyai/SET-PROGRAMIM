"""Oyuncu sütununun başlığı boş bırakılmış, ikinci sayfasında tablo başlığı hiç olmayan günlük program.
Gerçek yapım verisi içermez: tüm karakter, mekân ve özetler uydurmadır.

    python3 e2e/fixtures/make_noheader.py

Çıktı: e2e/fixtures/basliksiz.pdf
"""
from make_fixtures import OUT, W, H, COLS, CX, canvas, ctext, row, team, total


def top_block(c, n):
    # the sheet's info block: its labels sit over the ZAMAN column, the values over MEKAN
    c.setFont("DV", 4.7)
    for i, (k, v) in enumerate([("TARİH:", "16 KASIM PAZARTESİ"), ("GÜN DOĞUMU:", "07:12"), ("GÜN BATIMI:", "17:41"),
                                ("SICAKLIK:", "14°"), ("HAVA DURUM:", "BULUTLU"), ("SET:", "08:30" if n == 1 else "")]):
        y = 572 - i * 6
        c.drawRightString(CX["ZAMAN"] + 14, y, k)
        c.drawCentredString(CX["MEKAN"], y, v)
    c.drawString(640, 572, "İŞ GÜNÜ: %d" % n)
    c.drawString(640, 560, "GÜN:")
    c.drawString(640, 554, "GECE:")


def header_without_cast(c, y):
    for name, x in COLS:
        if name == "OYUNCULAR":
            continue
        c.setFont("DV", 4.7)
        c.drawString(x, y, name)


def build(path):
    c = canvas.Canvas(str(path), pagesize=(W, H))
    top_block(c, 1)
    team(c, 528, "1.EKİP")
    header_without_cast(c, 517)
    y = 500
    for r in [("7", "2", "110", "0,5", "DIŞ/GÜN", "ESKİ DEPO", "NECİP-SALİH", "Necip depoyu basar."),
              ("8", "1", "20", "0,25", "DIŞ/GÜN", "PANSİYON ÖNÜ", "RIZA-KAPTAN-MELTEM", "Rıza ile Kaptan tekneyle yanaşır."),
              ("8", "1", "22", "0,5", "DIŞ/GÜN", "PANSİYON ÖNÜ", "RIZA-KAPTAN-MELTEM", "Kaptan haberi öğrenir."),
              ("8", "1", "21", "0,25", "İÇ/GÜN", "PANSİYON", "MELTEM", "Meltem battaniye alır."),
              ("8", "1", ["46-48-50-52-", "53-55-59"], "5,75", "İÇ/GÜN", "SAĞLIK OCAĞI", "NECİP-SALİH", ["Necip yarasını diktirir,", "Salih içeri girer."])]:
        row(c, y, *r)
        y -= 22
    total(c, y, "7,25")
    c.showPage()
    # ---- page 2: second unit, no table header at all ----
    top_block(c, 2)
    team(c, 528, "2.EKİP")
    y = 508
    for r in [("8", "FB", "5", "0,25", "DIŞ/GÜN", "KÖY EVİ FB", "MELTEM", "Meltem yazmayı sarar."),
              ("8", "1", "68", "3,25", "DIŞ/GÜN", "KONAK ÇARDAK", "HATİCE-SALİH-KAPTAN", "Kaptan konuşmanın ortasında gelir."),
              ("8", "1", "63-64-65", "2,5", "İÇ/DIŞ GÜN", "KONAK SALON", "HATİCE-NECİP", "Hatice Necip'i kovar."),
              ("8", "1", "X", "", "DIŞ/GECE", "SAHİL", "HATİCE-KAPTAN", "SAHNE GELECEK")]:
        row(c, y, *r)
        y -= 22
    total(c, y, "6")
    c.showPage()
    c.save()


if __name__ == "__main__":
    build(OUT / "basliksiz.pdf")
    print("basliksiz.pdf")


def build_scaled(path, single=False):
    """İkinci sayfası yatay ve daha geniş çizilmiş, tablo başlığı olmayan program (sütunlar kaymış gelir)."""
    from make_fixtures import header, day_title
    c = canvas.Canvas(str(path), pagesize=(W, H))
    day_title(c, 564, "17 KASIM SALI")
    team(c, 549, "1.EKİP")
    header(c, 538)
    y = 520
    for r in [("7", "2", "99", "2,5", "DIŞ/GÜN", "KONAK BAHÇE", "NECİP-SALİH-HATİCE", "Necip izin vermez."),
              ("7", "2", "96", "0,25", "İÇ/GÜN", "KONAK ODA", "HATİCE-MELTEM", "Hatice durumu anlar.")]:
        row(c, y, *r)
        y -= 22
    total(c, y, "2,75")
    c.showPage()
    # ---- page 2: wider page, every x stretched and shifted, no header row ----
    c.setPageSize((W * 1.45, H))
    c.translate(-28, 0)
    c.scale(1.45, 1)
    team(c, 549, "2.EKİP")
    y = 528
    rows = [("7", "1", "22", "0,25", "DIŞ/GÜN", "PANSİYON ÖNÜ", "RIZA-KAPTAN-MELTEM", "Kaptan'ın geldiğini söylerler.")] if single else None
    for r in rows or [("7", "1", "46", "1,25", "DIŞ/GÜN", "SAĞLIK OCAĞI YOL", "MELTEM-SALİH", "Peş peşe gelirler."),
              ("7", "1", "22", "0,25", "DIŞ/GÜN", "PANSİYON ÖNÜ", "RIZA-KAPTAN-MELTEM", "Tekneyle yanaşırlar."),
              ("7", "1", "24", "0,5", "DIŞ/GÜN", "PANSİYON ÖNÜ", "RIZA-KAPTAN-MELTEM", "Kaptan haberi öğrenir."),
              ("7", "2", "100", "1,5", "DIŞ/GÜN", "TESİSLER", "KAPTAN-NECİP", "Kaptan tekneyi bağlar."),
              ("7", "2", "DIŞ/GECE", "0,25", "DIŞ/GECE", "MEZARLIK", "MELTEM", "Meltem dua okur.")]:
        row(c, y, *r)
        y -= 22
    total(c, y, "3,75")
    c.showPage()
    c.save()


if __name__ == "__main__":
    build_scaled(OUT / "olcekli.pdf")
    build_scaled(OUT / "olcekli-tek.pdf", single=True)
    print("olcekli.pdf olcekli-tek.pdf")
