#!/bin/zsh
# Instala o driver TSPL da OIA-8370 e cria (ou atualiza) a fila de impressão.
#
# Uso:
#   make                         # compila o filtro
#   sudo ./install.sh [FILA] [URI]
#
#   FILA  nome da fila no macOS (padrão: OIA8370)
#   URI   endereço da impressora; se omitido, detecta a impressora USB
#         automaticamente (lpinfo -v). Ex.: 'usb:///LABEL-9X20?serial=123'
set -e
cd "$(dirname "$0")"

if [[ $EUID -ne 0 ]]; then
  echo "Rode com sudo: sudo ./install.sh [FILA] [URI]"; exit 1
fi

QUEUE=${1:-OIA8370}
URI=$2

if [[ ! -x rastertotspl ]]; then
  echo "Filtro não compilado. Rode 'make' antes (sem sudo)."; exit 1
fi

if [[ -z "$URI" ]]; then
  # Reaproveita o endereço se a fila já existe
  URI=$(lpstat -v "$QUEUE" 2>/dev/null | sed -n 's/.*: \(usb:.*\)$/\1/p')
fi
if [[ -z "$URI" ]]; then
  URIS=("${(@f)$(lpinfo -v 2>/dev/null | awk '$2 ~ /^usb:/ {print $2}')}")
  URIS=(${URIS:#})
  if (( ${#URIS} == 0 )); then
    echo "Nenhuma impressora USB encontrada. Ligue a impressora e tente de novo."; exit 1
  elif (( ${#URIS} > 1 )); then
    echo "Mais de uma impressora USB encontrada. Escolha uma e passe como 2º argumento:"
    printf '  %s\n' "${URIS[@]}"; exit 1
  fi
  URI=${URIS[1]}
fi
echo "Impressora: $URI"

install -d -o root -g wheel -m 755 /Library/Printers/OIA/Filter
install -o root -g wheel -m 755 rastertotspl /Library/Printers/OIA/Filter/rastertotspl
install -d -o root -g wheel -m 755 /Library/Printers/PPDs/Contents/Resources
install -o root -g wheel -m 644 OIA-8370.ppd /Library/Printers/PPDs/Contents/Resources/OIA-8370.ppd

lpadmin -p "$QUEUE" -v "$URI" -P /Library/Printers/PPDs/Contents/Resources/OIA-8370.ppd \
  -D "OIA-8370 Etiquetas" -o PageSize=w283h425 -o printer-error-policy=abort-job -E
cupsenable "$QUEUE"
cupsaccept "$QUEUE"

echo
echo "Driver instalado. Fila $QUEUE agora usa: $(lpoptions -p "$QUEUE" | grep -o "printer-make-and-model='[^']*'")"
