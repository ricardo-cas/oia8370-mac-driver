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
- `install.sh`: instala a partir do código-fonte (para desenvolvedores)
- `packaging/`: instalador `.pkg`/`.dmg`, desinstalador e script de build
- `.github/workflows/release.yml`: publica o instalador a cada versão

## Baixar e instalar (para usuários)

1. Ligue a impressora e conecte o cabo USB ao Mac.
2. Na página de [Releases](https://github.com/ricardo-cas/oia8370-mac-driver/releases/latest),
   baixe o **`.dmg`** (recomendado) ou o **`.pkg`** avulso.
3. Abra o `.dmg` e dê dois cliques em **Instalar Driver OIA-8370.pkg**.

Pronto: a impressora aparece como **OIA-8370 Etiquetas**, com etiqueta 100 × 150 mm
como padrão. Se ela não estava conectada durante a instalação, conecte-a e adicione em
*Ajustes do Sistema › Impressoras e Scanners › Adicionar impressora*, escolhendo
**OIA-8370 Label TSPL** em *Usar*.

### Apareceu "Apple não pode verificar" / "não foi possível abrir"?

O instalador é gratuito e não tem a assinatura paga da Apple, então o macOS avisa na
primeira vez. Feche o aviso, abra **Ajustes do Sistema › Privacidade e Segurança**, role
até o fim, clique em **Abrir Mesmo Assim** e digite a senha do Mac.

## Compilar a partir do código (para desenvolvedores)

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

### Gerar o instalador

```bash
packaging/build.sh 1.0.0     # gera dist/OIA-8370-Driver-1.0.0.pkg e .dmg
```

Para publicar uma versão, envie uma tag; o GitHub Actions gera o `.pkg`/`.dmg` e cria a
Release automaticamente:

```bash
git tag v1.0.0 && git push origin v1.0.0
```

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

Dê dois cliques em **Desinstalar.command** no `.dmg`, ou rode:

```bash
sudo /Library/Printers/OIA/uninstall.sh
```

## Licença

MIT. Veja [LICENSE](LICENSE).
