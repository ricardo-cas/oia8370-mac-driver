# macOS driver for the OIA-8370 thermal label printer (TSPL)

[Português](README.md) | **English**

The manufacturer only ships a Windows driver. This project lets the **OIA-8370**
(and most likely other Chinese thermal label printers that speak **TSPL**) print on
macOS from any app: PDF, Chrome, Safari, Preview, shipping labels from Shopee,
Mercado Livre, TikTok Shop, Amazon, eBay, Etsy, UPS, USPS, FedEx and so on.

It works on Apple Silicon (M1/M2/M3/M4) and Intel Macs.

## Download and install (for users)

1. Turn the printer on and connect it to the Mac with the USB cable.
2. On the [Releases](https://github.com/ricardo-cas/oia8370-mac-driver/releases/latest)
   page, download the **`.dmg`** (recommended) or the standalone **`.pkg`**.
3. Open the `.dmg` and double-click **Instalar Driver OIA-8370.pkg** ("Install OIA-8370 Driver").

Done. The printer shows up as **OIA-8370 Etiquetas**, with 100 × 150 mm (4 × 6 in)
labels as the default. If the printer was not connected during installation, connect
it and add it in *System Settings › Printers & Scanners › Add Printer*, then choose
**OIA-8370 Label TSPL** under *Use*.

> The installer screens and printer option names are in Portuguese. The table under
> [Options](#options) gives the English meaning of each one.

### "Apple could not verify…" / "cannot be opened"?

The installer is free and is not signed with a paid Apple Developer certificate, so
macOS warns you the first time. Close the warning, open **System Settings › Privacy &
Security**, scroll to the bottom, click **Open Anyway** and enter your Mac password.

## Is my printer compatible?

If your label printer is not an OIA-8370, it may still work if it speaks TSPL. With the
printer connected over USB, run:

```bash
lpinfo -l -v | grep -i -B4 tspl
```

If the output shows `COMMANDSET:TSPL` (or `CMD:TSPL`), the driver will most likely work.
Many generic 4-inch (100 mm) shipping label printers sold under different brands use
TSPL at 203 dpi. Please [open an issue](https://github.com/ricardo-cas/oia8370-mac-driver/issues)
to report whether your model works, so others can find it.

## How it works

macOS (CUPS) renders the document into an image (raster), and the `rastertotspl`
filter converts that image into TSPL commands (`SIZE`, `GAP`, `DENSITY`, `BITMAP`,
`PRINT`), which is the language the printer understands.

- `rastertotspl.c`: CUPS filter (raster → TSPL)
- `OIA-8370.ppd`: printer description (label sizes and options)
- `install.sh`: install from source (for developers)
- `packaging/`: `.pkg`/`.dmg` installer, uninstaller and build script
- `.github/workflows/release.yml`: publishes the installer for every version

## Build from source (for developers)

Requires the Xcode Command Line Tools (`xcode-select --install`).

```bash
make
sudo ./install.sh            # creates the "OIA8370" queue and detects the USB printer
```

To pick the queue name or the printer address:

```bash
sudo ./install.sh MY_QUEUE 'usb:///LABEL-9X20?serial=123'
```

Available addresses are listed by `lpinfo -v | grep usb`.

### Build the installer

```bash
packaging/build.sh 1.0.0     # creates dist/OIA-8370-Driver-1.0.0.pkg and .dmg
```

To publish a version, push a tag. GitHub Actions builds the `.pkg`/`.dmg` and creates
the Release automatically:

```bash
git tag v1.0.0 && git push origin v1.0.0
```

## Options

Found under "Printer Options" in the print dialog.

| Option (as shown) | Meaning | Values |
|---|---|---|
| Tamanho da etiqueta | Label size | 100×150 (default), 100×100, 100×60, 60×40, 50×30, 40×30 mm or custom |
| Escuridão (densidade) | Darkness | 4 to 15 (default 8) |
| Velocidade | Print speed | 2 to 6 in/s (default 4) |
| Espaço entre etiquetas | Gap between labels | 0 (continuous), 2 (default) or 3 mm |
| Direção de impressão | Print direction | Normal or rotated 180° |
| Ajuste horizontal / vertical | Horizontal / vertical offset | moves the print left / up (default 1 mm) |

To change the queue defaults from Terminal:

```bash
lpadmin -p OIA8370 -o Darkness=10 -o HOffset=16
```

## Troubleshooting

- **Nothing prints / garbage output:** make sure the queue uses the "OIA-8370 Label TSPL"
  driver and not "Generic PostScript Printer". Label printers do not understand PostScript.
- **Print is shifted or cut off:** tighten the side guides against the label roll and
  tweak the horizontal/vertical offset.
- **Feeds blank labels or stops halfway:** hold the FEED button so the printer
  calibrates its label gap sensor.
- **Light print / barcode won't scan:** increase the darkness.
- **A4/Letter PDF:** check "Scale to fit" in the print dialog.
- **Test without the driver:** send raw TSPL straight to the queue:

  ```bash
  printf 'SIZE 40 mm,30 mm\r\nGAP 2 mm,0 mm\r\nCLS\r\nTEXT 20,20,"3",0,1,1,"TEST"\r\nPRINT 1,1\r\n' > test.tspl
  lp -d OIA8370 -o raw test.tspl
  ```

## Uninstall

Double-click **Desinstalar.command** ("Uninstall") in the `.dmg`, or run:

```bash
sudo /Library/Printers/OIA/uninstall.sh
```

## License

MIT. See [LICENSE](LICENSE).

---

**Keywords:** OIA-8370 Mac driver, OIA 8370 macOS, thermal label printer Mac driver,
TSPL printer macOS, TSPL CUPS driver, 4x6 shipping label printer Mac, 100x150 label
printer macOS, LABEL-9X20, POS Label Printer USB 0416:5011, Windows-only label printer
driver on Mac, Apple Silicon label printer driver, print Shopee / Mercado Livre /
TikTok Shop labels on Mac.
