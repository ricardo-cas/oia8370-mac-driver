#!/bin/zsh
# Gera o instalador .pkg e o .dmg (com o .pkg dentro) em dist/.
# Uso: packaging/build.sh [VERSÃO]     (padrão: 1.0.0)
#
# Sem assinatura Apple: no primeiro uso o macOS pede para liberar em
# Ajustes > Privacidade e Segurança > "Abrir Mesmo Assim".
# Para assinar no futuro, defina SIGN_IDENTITY="Developer ID Installer: ..."
set -euo pipefail
export COPYFILE_DISABLE=1   # evita arquivos ._* (AppleDouble) no pacote
cd "$(dirname "$0")/.."

VERSION=${1:-1.0.0}
ID=io.github.ricardo-cas.oia8370-driver
NAME="OIA-8370-Driver-$VERSION"
BUILD=build
DIST=dist

rm -rf "$BUILD" && mkdir -p "$BUILD"/{root,resources,dmg} "$DIST"
rm -f "$DIST/$NAME.pkg" "$DIST/$NAME.dmg"

# 1. Compila o filtro (universal: Apple Silicon + Intel)
make -s clean
make -s rastertotspl

# 2. Arquivos que vão para o disco do usuário
R="$BUILD/root/Library/Printers"
install -d "$R/OIA/Filter" "$R/PPDs/Contents/Resources"
install -m 755 rastertotspl "$R/OIA/Filter/rastertotspl"
install -m 755 packaging/uninstall.sh "$R/OIA/uninstall.sh"
install -m 644 OIA-8370.ppd "$R/PPDs/Contents/Resources/OIA-8370.ppd"
xattr -cr "$BUILD/root"

# 3. Pacote de componente (com o script pós-instalação)
chmod 755 packaging/scripts/postinstall
pkgbuild --root "$BUILD/root" --scripts packaging/scripts \
  --identifier "$ID" --version "$VERSION" --install-location / \
  --ownership recommended "$BUILD/component.pkg"

# 3b. Se o macOS marcou os arquivos com atributos que não podem ser removidos
#     (ex.: com.apple.provenance), o pkgbuild inclui arquivos ._* no pacote.
#     Nesse caso, refaz o Payload, o Bom e os Scripts sem eles.
X="$BUILD/component.expanded"
pkgutil --expand "$BUILD/component.pkg" "$X"
if lsbom -s "$X/Bom" | grep -q '/\._' || ls -A "$X/Scripts" | grep -q '^\._'; then
  echo "Removendo arquivos ._* do pacote"
  rm -f "$X"/Scripts/._*
  (cd "$BUILD/root" && find . | cpio -o --format odc -R 0:0 --quiet | gzip -9 -c) > "$X/Payload"
  mkbom "$BUILD/root" "$BUILD/raw.bom"
  lsbom "$BUILD/raw.bom" | awk -F'\t' 'BEGIN{OFS="\t"} {$3="0/0"; print}' > "$BUILD/bom.txt"
  rm -f "$X/Bom" && mkbom -i "$BUILD/bom.txt" "$X/Bom"
  COUNT=$(find "$BUILD/root" | wc -l | tr -d ' ')
  sed -i '' "s/numberOfFiles=\"[0-9]*\"/numberOfFiles=\"$COUNT\"/" "$X/PackageInfo"
  rm -f "$BUILD/component.pkg"
  pkgutil --flatten "$X" "$BUILD/component.pkg"
fi
rm -rf "$X"

# 4. Instalador final com telas de boas-vindas, licença e conclusão
cp packaging/resources/*.html "$BUILD/resources/"
cp LICENSE "$BUILD/resources/LICENSE.txt"
cat > "$BUILD/distribution.xml" <<EOF
<?xml version="1.0" encoding="utf-8"?>
<installer-gui-script minSpecVersion="2">
  <title>Driver da impressora OIA-8370</title>
  <welcome file="welcome.html" mime-type="text/html"/>
  <license file="LICENSE.txt"/>
  <conclusion file="conclusion.html" mime-type="text/html"/>
  <options customize="never" require-scripts="true" hostArchitectures="arm64,x86_64"/>
  <domains enable_anywhere="false" enable_currentUserHome="false" enable_localSystem="true"/>
  <choices-outline><line choice="default"><line choice="$ID"/></line></choices-outline>
  <choice id="default"/>
  <choice id="$ID" visible="false"><pkg-ref id="$ID"/></choice>
  <pkg-ref id="$ID" version="$VERSION" onConclusion="none">component.pkg</pkg-ref>
</installer-gui-script>
EOF

SIGN=()
[[ -n "${SIGN_IDENTITY:-}" ]] && SIGN=(--sign "$SIGN_IDENTITY")
productbuild --distribution "$BUILD/distribution.xml" --resources "$BUILD/resources" \
  --package-path "$BUILD" "${SIGN[@]}" "$DIST/$NAME.pkg"

# 5. DMG com o instalador, o desinstalador e instruções
cp "$DIST/$NAME.pkg" "$BUILD/dmg/Instalar Driver OIA-8370.pkg"
install -m 755 packaging/Desinstalar.command "$BUILD/dmg/Desinstalar.command"
cp packaging/LEIA-ME.txt "$BUILD/dmg/LEIA-ME.txt"
xattr -cr "$BUILD/dmg"
hdiutil create -quiet -volname "Driver OIA-8370" -srcfolder "$BUILD/dmg" \
  -fs HFS+ -format UDZO -ov "$DIST/$NAME.dmg"

(cd "$DIST" && shasum -a 256 "$NAME.pkg" "$NAME.dmg" > "$NAME.sha256")
echo
echo "Gerados em $DIST/:"
ls -lh "$DIST"
