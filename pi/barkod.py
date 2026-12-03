"""foto.jpg -> barkod (pyzbar) -> urun (SQLite) -> sonuc sozlugu.

Guvenlik kurali: barkod okunamazsa, urun yoksa veya alerjen listesi bossa
sonuc asla "ok" olmaz. Bos alerjen listesi guvenli demek degildir.

Tek basina test:  ~/ble/bin/python ~/SafeBite/pi/barkod.py ~/foto.jpg
"""
import json
import os
import sqlite3
import sys

from PIL import Image, ImageOps
from pyzbar.pyzbar import decode, ZBarSymbol

DB_YOLU = os.path.join(os.path.dirname(os.path.abspath(__file__)), "safebite.db")
MAX_BAYT = 180

TIPLER = [ZBarSymbol.EAN13, ZBarSymbol.EAN8, ZBarSymbol.UPCA,
          ZBarSymbol.UPCE, ZBarSymbol.CODE128]


def barkod_oku(yol):
    """Fotograftaki barkod numarasini dondurur, bulamazsa None."""
    img = ImageOps.exif_transpose(Image.open(yol)).convert("L")
    denemeler = [
        img,
        ImageOps.autocontrast(img),
        img.resize((img.width * 2, img.height * 2)),
    ]
    for d in denemeler:
        bulunan = decode(d, symbols=TIPLER)
        if bulunan:
            # EAN-13 varsa onu tercih et
            bulunan.sort(key=lambda s: s.type != "EAN13")
            return bulunan[0].data.decode("ascii", "ignore").strip()
    return None


def kod_varyantlari(kod):
    """UPC-A (12 hane) ile basinda 0 olan EAN-13 ayni urundur."""
    v = [kod]
    if len(kod) == 13 and kod.startswith("0"):
        v.append(kod[1:])
    if len(kod) == 12:
        v.append("0" + kod)
    return v


def urun_bul(kod):
    if not os.path.exists(DB_YOLU):
        print("UYARI: veritabani yok:", DB_YOLU)
        return None
    con = sqlite3.connect(DB_YOLU)
    try:
        for k in kod_varyantlari(kod):
            satir = con.execute(
                "SELECT name, allergens, traces FROM products WHERE code = ?",
                (k,)).fetchone()
            if satir:
                return satir
    finally:
        con.close()
    return None


def _liste(metin):
    try:
        v = json.loads(metin) if metin else []
        return [str(x) for x in v] if isinstance(v, list) else []
    except ValueError:
        return []


def isle(yol):
    kod = barkod_oku(yol)
    if not kod:
        print("Barkod okunamadi")
        return {"s": "no_barcode"}
    print("Barkod:", kod)

    satir = urun_bul(kod)
    if not satir:
        print("Urun veritabaninda yok")
        return {"s": "not_found", "c": kod}

    ad, alerjen, iz = satir
    a, t = _liste(alerjen), _liste(iz)
    if not a:
        # Alerjen verisi bos/eksik: dogrulanamadi
        return {"s": "unverified", "n": ad or "", "c": kod}
    return {"s": "ok", "n": ad or "", "a": a, "t": t, "c": kod}


def _json(d):
    return json.dumps(d, ensure_ascii=False, separators=(",", ":")).encode("utf-8")


def paketle(d):
    """Sonucu en fazla MAX_BAYT bayta sigdirir. Gerekirse once urun adini kisaltir.
    Alerjen listesi kesilmez: sigmazsa sonuc "unverified" olur."""
    veri = _json(d)
    if len(veri) <= MAX_BAYT:
        return veri
    d = dict(d)
    ad = d.get("n", "")
    while ad and len(_json(d)) > MAX_BAYT:
        ad = ad[:-1]
        d["n"] = ad.rstrip() + "…" if ad else ""
    if len(_json(d)) <= MAX_BAYT:
        return _json(d)
    d.pop("c", None)
    if len(_json(d)) <= MAX_BAYT:
        return _json(d)
    return _json({"s": "unverified", "n": (d.get("n") or "")[:30]})


if __name__ == "__main__":
    yol = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser("~/foto.jpg")
    sonuc = paketle(isle(yol))
    print(sonuc.decode("utf-8"), f"({len(sonuc)} bayt)")
