"""Test araci: bilgisayardan Pi'ye BLE ile JPEG gonderir (telefonun yapacagi isin aynisi).

Kurulum: pip install bleak
Kullanim: python tools/foto_gonder.py resim.jpg
"""
import asyncio
import sys
import time
from bleak import BleakClient, BleakScanner

SERVICE = "12345678-1234-5678-1234-56789abcdef0"
FOTO    = "12345678-1234-5678-1234-56789abcdef2"


async def main(yol):
    veri = open(yol, "rb").read()
    print(f"Dosya: {yol}, {len(veri)} bayt")

    print("SafeBite araniyor...")
    cihaz = await BleakScanner.find_device_by_filter(
        lambda d, ad: d.name == "SafeBite" or SERVICE in ad.service_uuids,
        timeout=15)
    if not cihaz:
        print("SafeBite bulunamadi. Pi'de ble.py calisiyor mu?")
        return

    async with BleakClient(cihaz) as client:
        parca = max(20, min(180, client.mtu_size - 3))
        print(f"Baglandi. MTU {client.mtu_size}, parca {parca} bayt")

        basla = time.monotonic()
        await client.write_gatt_char(FOTO, f"S{len(veri)}".encode(), response=True)
        for i in range(0, len(veri), parca):
            await client.write_gatt_char(FOTO, veri[i:i + parca], response=True)
            gonderilen = min(i + parca, len(veri))
            print(f"\r{gonderilen}/{len(veri)} bayt (%{100 * gonderilen // len(veri)})",
                  end="", flush=True)
        sure = time.monotonic() - basla
        print(f"\nBitti: {sure:.1f} sn, {len(veri) / sure / 1024:.1f} KB/sn")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        print("Kullanim: python tools/foto_gonder.py resim.jpg")
        sys.exit(1)
    asyncio.run(main(sys.argv[1]))
