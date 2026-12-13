CC      = clang
CFLAGS  = -O2 -Wall -Wno-deprecated-declarations -arch arm64 -arch x86_64
LDLIBS  = -lcups

rastertotspl: rastertotspl.c
	$(CC) $(CFLAGS) -o $@ $< $(LDLIBS)

check: rastertotspl
	cupstestppd -I filters -W translations -W sizes OIA-8370.ppd

clean:
	rm -f rastertotspl

.PHONY: check clean
