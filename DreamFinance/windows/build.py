"""產生 Windows 安裝包 DreamFinance-Windows.zip。執行：python3 build.py"""
import pathlib, struct, zipfile, zlib

here = pathlib.Path(__file__).parent

def png(n=256):
    s = n / 1024
    bars = [(170,560,700,500,760,False),(330,470,610,420,660,True),(490,520,640,480,700,False),(650,330,540,280,600,True),(810,220,390,170,450,True)]
    rows = []
    for py in range(n):
        y = py / s
        row = bytearray(bytes((int(10 + 8*y/1024), int(18 + 14*y/1024), int(36 + 30*y/1024))) * n)
        for x, top, bot, hi, lo, up in bars:
            c = bytes((255,82,87)) if up else bytes((41,194,122))
            half = 50 if top <= y < bot else 8 if hi <= y < lo else 0
            if half:
                a, b = int((x-half)*s), int((x+half)*s)
                row[a*3:b*3] = c * (b-a)
        rows.append(b"\0" + bytes(row))
    chunk = lambda k, d: struct.pack(">I", len(d)) + k + d + struct.pack(">I", zlib.crc32(k + d))
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", n, n, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(b"".join(rows), 9)) + chunk(b"IEND", b"")

image = png()
ico = struct.pack("<HHH", 0, 1, 1) + struct.pack("<BBBBHHII", 0, 0, 0, 0, 1, 32, len(image), 22) + image
crlf = lambda name: (here / name).read_text("utf-8").replace("\r\n", "\n").replace("\n", "\r\n")

with zipfile.ZipFile(here / "DreamFinance-Windows.zip", "w", zipfile.ZIP_DEFLATED) as z:
    z.writestr("DreamFinance-Setup/Install.cmd", crlf("Install.cmd"))
    z.writestr("DreamFinance-Setup/Uninstall.cmd", crlf("Uninstall.cmd"))
    # Windows PowerShell 5.1 需要 BOM 才能正確讀取中文
    for name in ("install.ps1", "launch.ps1"):
        z.writestr("DreamFinance-Setup/" + name, b"\xef\xbb\xbf" + crlf(name).encode())
    z.writestr("DreamFinance-Setup/DreamFinance.ico", ico)
    z.write(here.parent / "web" / "DreamFinance-desktop.html", "DreamFinance-Setup/DreamFinance.html")
