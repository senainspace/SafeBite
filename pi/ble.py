"""SafeBite istasyonu (Raspberry Pi).

def1  Pi -> telefon  read, notify  "1" urun var, "0" yok
def2  telefon -> Pi  write         "S<bayt sayisi>", sonra JPEG parcalari
def3  Pi -> telefon  read, notify  sonuc JSON (en fazla ~180 bayt)

Calistirma:
    sudo rfkill unblock bluetooth
    ~/ble/bin/python ~/SafeBite/pi/ble.py
"""
import asyncio
import os
import time
from gpiozero import Button, LED
from bless import (BlessServer, GATTCharacteristicProperties as P,
                   GATTAttributePermissions as A)

from barkod import isle, paketle

SERVICE = "12345678-1234-5678-1234-56789abcdef0"
CHAR    = "12345678-1234-5678-1234-56789abcdef1"   # urun var/yok
FOTO    = "12345678-1234-5678-1234-56789abcdef2"   # fotograf
SONUC   = "12345678-1234-5678-1234-56789abcdef3"   # sonuc JSON

FOTO_YOLU = os.path.expanduser("~/foto.jpg")


async def main():
    buton, led = Button(5), LED(20)
    server = BlessServer(name="SafeBite")
    server.read_request_func = lambda c, **kw: c.value

    # --- Fotograf alma (BLE callback'i: sadece veri biriktirir, agir is yapmaz) ---
    buf = bytearray()
    durum = {"boyut": 0, "basla": 0.0, "hazir": False}

    def yaz(c, value, **kw):
        value = bytes(value)
        # Baslik: "S<bayt sayisi>". Kisa olma sarti, JPEG parcasiyla karismasin diye.
        if len(value) <= 12 and value[:1] == b"S" and value[1:].isdigit():
            durum["boyut"] = int(value[1:])
            durum["basla"] = time.monotonic()
            buf.clear()
            print("Foto basliyor:", durum["boyut"], "bayt")
            return
        if not durum["boyut"]:
            print("Basliksiz veri geldi, atlandi:", len(value), "bayt")
            return
        buf.extend(value)
        if len(buf) >= durum["boyut"]:
            veri = bytes(buf[:durum["boyut"]])
            with open(FOTO_YOLU, "wb") as f:
                f.write(veri)
            sure = time.monotonic() - durum["basla"]
            print(f"Foto alindi: {len(veri)} bayt, {sure:.1f} sn -> {FOTO_YOLU}")
            durum["boyut"] = 0
            buf.clear()
            durum["hazir"] = True   # ana dongu isleyecek

    server.write_request_func = yaz

    await server.add_new_service(SERVICE)
    await server.add_new_characteristic(
        SERVICE, CHAR, P.read | P.notify, bytearray(b"0"), A.readable)
    await server.add_new_characteristic(
        SERVICE, FOTO, P.write, None, A.writeable)
    await server.add_new_characteristic(
        SERVICE, SONUC, P.read | P.notify, bytearray(b"{}"), A.readable)
    await server.start()
    print("SafeBite yayinda")

    loop = asyncio.get_running_loop()

    async def sonuc_gonder():
        # Barkod okuma ve SQLite sorgusu ayri thread'de: BLE ve buton beklemez.
        try:
            sonuc = await loop.run_in_executor(None, isle, FOTO_YOLU)
        except Exception as e:  # beklenmeyen hata da "dogrulanamadi" olur
            print("Isleme hatasi:", e)
            sonuc = {"s": "unverified"}
        veri = paketle(sonuc)
        print("Sonuc:", veri.decode("utf-8"), f"({len(veri)} bayt)")
        server.get_characteristic(SONUC).value = bytearray(veri)
        server.update_value(SERVICE, SONUC)

    onceki = None
    while True:
        var = buton.is_pressed
        if var != onceki:
            led.value = var
            server.get_characteristic(CHAR).value = bytearray(b"1" if var else b"0")
            server.update_value(SERVICE, CHAR)
            print("Urun var" if var else "Urun yok")
            onceki = var
        if durum["hazir"]:
            durum["hazir"] = False
            asyncio.create_task(sonuc_gonder())
        await asyncio.sleep(0.2)

asyncio.run(main())
