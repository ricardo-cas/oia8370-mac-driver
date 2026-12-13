#!/bin/zsh
# Remove o driver OIA-8370 e as filas de impressão que o usam.
# Uso: sudo /Library/Printers/OIA/uninstall.sh
#      (ou dê dois cliques em "Desinstalar.command" no .dmg)

if [[ $EUID -ne 0 ]]; then
  exec sudo "$0" "$@"
fi

for q in $(lpstat -a 2>/dev/null | awk '{print $1}'); do
  if lpoptions -p "$q" 2>/dev/null | grep -q "printer-make-and-model='OIA-8370"; then
    echo "Removendo fila $q"
    lpadmin -x "$q"
  fi
done

rm -f /Library/Printers/PPDs/Contents/Resources/OIA-8370.ppd
rm -rf /Library/Printers/OIA
pkgutil --forget io.github.ricardo-cas.oia8370-driver >/dev/null 2>&1

echo "Driver OIA-8370 removido."
