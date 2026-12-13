/*
 * rastertotspl - filtro CUPS para impressoras de etiqueta TSPL (OIA-8370 e similares)
 *
 * Recebe CUPS raster (1 bit ou 8 bits em escala de cinza) e gera comandos TSPL:
 *   SIZE / GAP / DENSITY / SPEED / DIRECTION / CLS / BITMAP / PRINT
 *
 * Opções vindas do PPD (via setpagedevice):
 *   cupsInteger1 = densidade (0-15)
 *   cupsInteger2 = velocidade (1-6)
 *   cupsInteger3 = gap em mm (0 = papel contínuo)
 *   cupsInteger4 = direção (0 ou 1)
 *
 * Uso (pelo CUPS): rastertotspl job user title copies options [file]
 */

#include <cups/cups.h>
#include <cups/raster.h>
#include <fcntl.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static volatile sig_atomic_t canceled = 0;

static void on_cancel(int sig) { (void)sig; canceled = 1; }

/* Lê o pixel x da linha e diz se é preto (deve imprimir). */
static int is_black(const cups_page_header2_t *h, const unsigned char *line, unsigned x)
{
  if (h->cupsBitsPerPixel == 1) {
    int bit = (line[x >> 3] >> (7 - (x & 7))) & 1;
    /* Em K/CMYK, 1 = tinta; em W/RGB/sW, 1 = branco */
    switch (h->cupsColorSpace) {
      case CUPS_CSPACE_K:
      case CUPS_CSPACE_CMYK:
      case CUPS_CSPACE_KCMY:
        return bit;
      default:
        return !bit;
    }
  }
  if (h->cupsBitsPerPixel == 8) {
    unsigned char v = line[x];
    switch (h->cupsColorSpace) {
      case CUPS_CSPACE_K:
        return v >= 128;
      default: /* W, sW: 0 = preto */
        return v < 128;
    }
  }
  if (h->cupsBitsPerPixel == 24) {
    const unsigned char *p = line + x * 3;
    unsigned lum = (p[0] * 30 + p[1] * 59 + p[2] * 11) / 100;
    return lum < 128;
  }
  return 0;
}

int main(int argc, char *argv[])
{
  int fd = 0;
  cups_raster_t *ras;
  cups_page_header2_t h;
  int page = 0;

  if (argc < 6 || argc > 7) {
    fprintf(stderr, "Uso: %s job user title copies options [file]\n", argv[0]);
    return 1;
  }
  if (argc == 7 && (fd = open(argv[6], O_RDONLY)) < 0) {
    perror("ERROR: não foi possível abrir o arquivo");
    return 1;
  }

  signal(SIGTERM, on_cancel);
  setbuf(stderr, NULL);

  ras = cupsRasterOpen(fd, CUPS_RASTER_READ);

  while (!canceled && cupsRasterReadHeader2(ras, &h)) {
    unsigned width = h.cupsWidth, height = h.cupsHeight;
    unsigned wbytes = (width + 7) / 8;
    unsigned char *line, *bitmap;
    unsigned y, x;
    unsigned xdpi = h.HWResolution[0] ? h.HWResolution[0] : 203;
    unsigned ydpi = h.HWResolution[1] ? h.HWResolution[1] : 203;
    double wmm = width * 25.4 / xdpi;
    double hmm = height * 25.4 / ydpi;
    int density = h.cupsInteger[1];
    int speed = h.cupsInteger[2];
    int gap = h.cupsInteger[3];
    int direction = h.cupsInteger[4];
    /* Correção de posição (em pontos, 8 pontos = 1 mm): move a imagem para a
       esquerda / para cima, compensando o deslocamento mecânico da impressora */
    unsigned hoff = (h.cupsInteger[5] > 0 && h.cupsInteger[5] < 200) ? h.cupsInteger[5] : 0;
    unsigned voff = (h.cupsInteger[6] > 0 && h.cupsInteger[6] < 200) ? h.cupsInteger[6] : 0;

    page++;
    fprintf(stderr, "INFO: Imprimindo etiqueta %d (%ux%u pontos, %.0fx%.0f mm)\n",
            page, width, height, wmm, hmm);

    if (width == 0 || height == 0 || h.cupsBytesPerLine == 0)
      continue;

    line = malloc(h.cupsBytesPerLine);
    bitmap = malloc((size_t)wbytes * height);
    if (!line || !bitmap) {
      fputs("ERROR: sem memória\n", stderr);
      return 1;
    }

    /* TSPL BITMAP modo 0: bit 0 = imprime (preto), bit 1 = branco */
    memset(bitmap, 0xFF, (size_t)wbytes * height);
    for (y = 0; y < height && !canceled; y++) {
      if (cupsRasterReadPixels(ras, line, h.cupsBytesPerLine) < 1)
        break;
      if (y < voff)
        continue;
      unsigned char *row = bitmap + (size_t)(y - voff) * wbytes;
      for (x = hoff; x < width; x++)
        if (is_black(&h, line, x)) {
          unsigned d = x - hoff;
          row[d >> 3] &= (unsigned char)~(0x80 >> (d & 7));
        }
    }

    if (density < 0 || density > 15) density = 8;
    if (speed < 1 || speed > 6) speed = 4;
    if (gap < 0 || gap > 20) gap = 2;
    if (direction != 1) direction = 0;

    printf("SIZE %.1f mm,%.1f mm\r\n", wmm, hmm);
    printf("GAP %d mm,0 mm\r\n", gap);
    printf("DENSITY %d\r\n", density);
    printf("SPEED %d\r\n", speed);
    printf("DIRECTION %d\r\n", direction);
    printf("REFERENCE 0,0\r\n");
    printf("CLS\r\n");
    printf("BITMAP 0,0,%u,%u,0,", wbytes, height);
    fwrite(bitmap, 1, (size_t)wbytes * height, stdout);
    printf("\r\nPRINT 1,1\r\n");
    fflush(stdout);

    free(line);
    free(bitmap);
  }

  cupsRasterClose(ras);
  if (fd) close(fd);

  if (page == 0) {
    fputs("ERROR: nenhuma página recebida\n", stderr);
    return 1;
  }
  fprintf(stderr, "INFO: %d etiqueta(s) enviada(s)\n", page);
  return 0;
}
