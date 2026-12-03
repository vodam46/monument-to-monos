.PHONY: all clean

CC=clang
NAME=monument-to-monos
OUT=bin/$(NAME)
CFLAGS += -O0 -Wall -std=c99 -Wno-missing-braces -g
CLIBS = -lm -lraylib
LUAJIT=`pkg-config --cflags --libs luajit`


sources=main.c

default: $(OUT)
build: $(OUT)

clean:
	-rm -Rf obj dep bin

run: $(OUT)
	cd bin; ./$(NAME)



ifeq (,$(filter $(MAKECMDGOALS), clean count test))
include $(addprefix dep/, $(sources:.c=.d))
endif

dep/%.d: src/%.c | dep
	$(CC) $(LUAJIT) $(CFLAGS) -M $^ > $@

obj/%.o: src/%.c | obj
	$(CC) $(LUAJIT) $(CFLAGS) -c -o $@ $(realpath $<)

obj dep bin:
	mkdir -p $@

bin/lua: src/lua/* | bin
	cp -r src/lua bin/lua

$(OUT): $(addprefix obj/, $(sources:.c=.o)) | bin bin/lua
	$(CC) $(CFLAGS) -o $@ $^ $(CLIBS) $(LUAJIT)
