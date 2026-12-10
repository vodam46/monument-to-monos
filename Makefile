.PHONY: all clean

CC=clang
NAME=monument-to-monos
OUT=bin/$(NAME)
CFLAGS += -O3 -Wall -std=c99 -Wno-missing-braces -g
CLIBS = -lm -lraylib
LUAJIT=`pkg-config --cflags --libs luajit`


sources=main.c luaw.c noise.c draw_text.c font.c
lua_files=$(wildcard src/lua/*.lua)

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

obj dep bin bin/lua:
	mkdir -p $@

bin/lua/%.lua: bin bin/lua src/lua/%.lua
	cp src/lua/$*.lua $@

$(OUT): $(addprefix obj/, $(sources:.c=.o)) | $(patsubst src/%,bin/%,$(lua_files)) bin
	$(CC) $(CFLAGS) -o $@ $^ $(CLIBS) $(LUAJIT)
