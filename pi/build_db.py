"""Urun veritabanini kurar (internet varken BIR KEZ calistirilir).

barkodlar.txt icindeki her barkod icin Open Food Facts'ten urun adi,
alerjenler ve iz miktari bilgisi cekilir, safebite.db'ye yazilir.
Calisma aninda (ble.py) internet kullanilmaz.

Kullanim:  ~/ble/bin/python ~/SafeBite/pi/build_db.py
"""
import json
import os
import sqlite3
import time
import urllib.error
import urllib.request

KLASOR = os.path.dirname(os.path.abspath(__file__))
DB_YOLU = os.path.join(KLASOR, "safebite.db")
LISTE = os.path.join(KLASOR, "barkodlar.txt")

URL = ("https://world.openfoodfacts.org/api/v2/product/{}.json"
       "?fields=code,product_name,allergens_tags,traces_tags")
USER_AGENT = "SafeBite/1.0 (CME4436 Basics of IoT student project, offline allergen station)"


def etiket(t):
    """'en:milk' -> 'milk'. Baska dildeki etiketler oldugu gibi kalir (orn. 'tr:susam')."""
    return t[3:] if t.startswith("en:") else t


def cek(kod):
    istek = urllib.request.Request(URL.format(kod), headers={"User-Agent": USER_AGENT})
    try:
        with urllib.request.urlopen(istek, timeout=20) as r:
            veri = json.load(r)
    except urllib.error.HTTPError as e:
        if e.code == 404:
            return None
        raise
    if veri.get("status") != 1:
        return None
    return veri.get("product") or {}


def main():
    if not os.path.exists(LISTE):
        print("barkodlar.txt bulunamadi:", LISTE)
        return
    kodlar = []
    with open(LISTE, encoding="utf-8") as f:
        for satir in f:
            satir = satir.split("#")[0].strip()
            if satir:
                kodlar.append(satir)
    if not kodlar:
        print("barkodlar.txt bos. Her satira bir barkod yaz.")
        return

    con = sqlite3.connect(DB_YOLU)
    con.execute("""CREATE TABLE IF NOT EXISTS products(
        code TEXT PRIMARY KEY, name TEXT, allergens TEXT, traces TEXT)""")

    eklenen, bulunamayan, eksik = 0, [], []
    for i, kod in enumerate(kodlar):
        if i:
            time.sleep(1)  # Open Food Facts'e nazik ol
        try:
            urun = cek(kod)
        except Exception as e:
            print(f"{kod}: HATA {e}")
            bulunamayan.append(kod)
            continue
        if urun is None:
            print(f"{kod}: bulunamadi")
            bulunamayan.append(kod)
            continue

        ad = (urun.get("product_name") or "").strip()
        a = [etiket(t) for t in urun.get("allergens_tags") or []]
        t = [etiket(x) for x in urun.get("traces_tags") or []]
        satir = (ad, json.dumps(a), json.dumps(t))
        # Hem yazilan barkodu hem OFF'un dondurdugu kodu kaydet
        for k in {kod, str(urun.get("code") or kod)}:
            con.execute("INSERT OR REPLACE INTO products VALUES (?,?,?,?)", (k, *satir))
        eklenen += 1
        isaret = "" if a else "   <-- alerjen verisi bos: uygulamada 'Unverified' cikar"
        print(f"{kod}: {ad or '(adsiz)'} | alerjen {a} | iz {t}{isaret}")
        if not a:
            eksik.append(kod)

    con.commit()
    toplam = con.execute("SELECT COUNT(*) FROM products").fetchone()[0]
    con.close()
    print(f"\nEklenen: {eklenen}, bulunamayan: {len(bulunamayan)}, "
          f"alerjen verisi bos: {len(eksik)}. Veritabaninda {toplam} kayit var.")
    if bulunamayan:
        print("Bulunamayanlar (uygulamada 'Unverified'):", ", ".join(bulunamayan))
    print("Veritabani:", DB_YOLU)


if __name__ == "__main__":
    main()
