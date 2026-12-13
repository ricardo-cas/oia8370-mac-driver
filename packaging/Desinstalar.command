#!/bin/zsh
# Dois cliques para remover o driver OIA-8370 (pede a senha do Mac).
echo "Removendo o driver da impressora OIA-8370..."
echo
if [[ -x /Library/Printers/OIA/uninstall.sh ]]; then
  sudo /Library/Printers/OIA/uninstall.sh
else
  echo "O driver não está instalado neste Mac."
fi
echo
read -k1 "?Pressione qualquer tecla para fechar."
