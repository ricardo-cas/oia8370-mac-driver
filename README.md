# Driver macOS para a impressora térmica de etiquetas OIA-8370

O fabricante só oferece driver para Windows. Este projeto faz a **OIA-8370** (e
provavelmente outras impressoras de etiqueta chinesas que falam **TSPL**) imprimir
no macOS a partir de qualquer programa: PDF, Chrome, Pré-Visualização, Upseller,
etiquetas da Shopee, do Mercado Livre, do TikTok Shop, dos Correios etc.

## Como funciona

O macOS (CUPS) transforma o documento em uma imagem (raster) e o filtro
`rastertotspl` converte essa imagem em comandos TSPL (`SIZE`, `GAP`, `DENSITY`,
`BITMAP`, `PRINT`), que é a linguagem que a impressora entende.

- `rastertotspl.c`: filtro CUPS (raster → TSPL)
- `OIA-8370.ppd`: descrição da impressora (tamanhos e opções)
- `install.sh`: instala o filtro e o PPD e cria a fila de impressão

## Instalação

Requer as Command Line Tools do Xcode (`xcode-select --install`).

```bash
make
sudo ./install.sh            # cria a fila "OIA8370" e detecta a impressora USB
```

Para escolher o nome da fila ou o endereço da impressora:

```bash
sudo ./install.sh MINHA_FILA 'usb:///LABEL-9X20?serial=123'
```

Os endereços disponíveis aparecem com `lpinfo -v | grep usb`.

## Opções (em "Opções da impressora" na janela de impressão)

| Opção | Valores |
|---|---|
| Tamanho da etiqueta | 100×150 (padrão), 100×100, 100×60, 60×40, 50×30, 40×30 mm ou personalizado |
| Escuridão (densidade) | 4 a 15 (padrão 8) |
| Velocidade | 2 a 6 pol/s (padrão 4) |
| Espaço entre etiquetas | 0 (contínuo), 2 (padrão) ou 3 mm |
| Direção de impressão | Normal ou invertida (180°) |
| Ajuste horizontal / vertical | move a impressão para a esquerda / para cima (padrão 1 mm) |

Para mudar o padrão da fila pelo Terminal:

```bash
lpadmin -p OIA8370 -o Darkness=10 -o HOffset=16
```

## Problemas comuns

- **Impressão deslocada ou cortada:** aperte as guias laterais contra o rolo e
  ajuste "Ajuste horizontal/vertical".
- **Puxa etiquetas em branco ou para no meio:** segure o botão FEED para a
  impressora calibrar o sensor de etiqueta.
- **Impressão clara / código de barras não lê:** aumente a "Escuridão".
- **Teste sem driver:** envie TSPL direto para a fila:

  ```bash
  printf 'SIZE 40 mm,30 mm\r\nGAP 2 mm,0 mm\r\nCLS\r\nTEXT 20,20,"3",0,1,1,"TESTE"\r\nPRINT 1,1\r\n' > teste.tspl
  lp -d OIA8370 -o raw teste.tspl
  ```

## Desinstalar

```bash
sudo lpadmin -x OIA8370
sudo rm -rf /Library/Printers/OIA /Library/Printers/PPDs/Contents/Resources/OIA-8370.ppd
```
