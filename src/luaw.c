#include <stdio.h>

#include "raylib.h"
#include "rcamera.h"
#include "rlgl.h"

#include <lua.h>
#include <lualib.h>
#include <lauxlib.h>
#include <luajit.h>

#include "luaw.h"
#include "noise.h"
#include "font.h"

#include "draw_text.h"

void dumpstack(lua_State *L) {
	int top=lua_gettop(L);
	for (int i=1; i <= top; i++) {
		printf("%d\t%s\t", i, luaL_typename(L,i));
		switch (lua_type(L, i)) {
			case LUA_TNUMBER:
				printf("%g\n",lua_tonumber(L,i));
				break;
			case LUA_TSTRING:
				printf("%s\n",lua_tostring(L,i));
				break;
			case LUA_TBOOLEAN:
				printf("%s\n", (lua_toboolean(L, i) ? "true" : "false"));
				break;
			case LUA_TNIL:
				printf("%s\n", "nil");
				break;
			default:
				printf("%p\n",lua_topointer(L,i));
				break;
		}
	}
}

int lua_draw_line(lua_State* L) {
	Color* c = lua_touserdata(L, -1);
	lua_pop(L, 1);
	float ex = lua_tonumber(L, -3),
		  ey = lua_tonumber(L, -2),
		  ez = lua_tonumber(L, -1);
	lua_pop(L, 3);
	float sx = lua_tonumber(L, -3),
		  sy = lua_tonumber(L, -2),
		  sz = lua_tonumber(L, -1);
	lua_pop(L, 3);
	DrawLine3D((Vector3){sx, sy, sz}, (Vector3){ex, ey, ez}, *c);
	return 0;
}

int lua_rlPopMatrix(lua_State* L) {
	rlPopMatrix();
	return 0;
}

int lua_rlPushMatrix(lua_State* L) {
	rlPushMatrix();
	return 0;
}

int lua_rlTranslatef(lua_State* L) {
	float x = lua_tonumber(L, -3),
		  y = lua_tonumber(L, -2),
		  z = lua_tonumber(L, -1);
	lua_pop(L, 3);
	rlTranslatef(x, y, z);
	return 0;
}

int lua_rlRotatef(lua_State* L) {
	float angle = lua_tonumber(L, -4),
		  anglex = lua_tonumber(L, -3),
		  angley = lua_tonumber(L, -2),
		  anglez = lua_tonumber(L, -1);
	lua_pop(L, 4);
	rlRotatef(-angle, anglex, angley, anglez);
	return 0;
}

int lua_draw_cube(lua_State* L) {
	Color* c = lua_touserdata(L, -1);
	lua_pop(L, 1);
	float width = lua_tonumber(L, -3),
		  height = lua_tonumber(L, -2),
		  length = lua_tonumber(L, -1);
	lua_pop(L, 3);

	lua_pushnumber(L, 1);
	lua_gettable(L, -2);
	float x = lua_tonumber(L, -1);
	lua_pop(L, 1);
	lua_pushnumber(L, 2);
	lua_gettable(L, -2);
	float y = lua_tonumber(L, -1);
	lua_pop(L, 1);
	lua_pushnumber(L, 3);
	lua_gettable(L, -2);
	float z = lua_tonumber(L, -1);
	lua_pop(L, 2);

	DrawCube((Vector3){x, y, z}, width, height, length, *c);
	DrawCubeWires((Vector3){x, y, z}, width, height, length, BLACK);

	return 0;
}

int lua_create_color(lua_State* L) {
	int r = lua_tointeger(L, -4),
		g = lua_tointeger(L, -3),
		b = lua_tointeger(L, -2),
		a = lua_tointeger(L, -1);
	lua_pop(L, 4);
	Color* c = lua_newuserdata(L, sizeof(Color));
	c->r = r;
	c->g = g;
	c->b = b;
	c->a = a;
	return 1;
}

int lua_perlin2d(lua_State* L) {
	float x = lua_tonumber(L, -4),
		  y = lua_tonumber(L, -3),
		  freq = lua_tonumber(L, -2),
		  depth = lua_tonumber(L, -1);
	lua_pop(L, 4);
	lua_pushnumber(L, perlin2d(x, y, freq, depth));
	return 1;
}


int lua_draw_text(lua_State* L) {
	char* str = (char*)lua_tostring(L, -5);
	float x = lua_tonumber(L, -4),
		  y = lua_tonumber(L, -3);
	float h = lua_tonumber(L, -2);
	Color* c = lua_touserdata(L, -1);
	lua_pop(L, 5);
	DrawTextEx(font, str, (Vector2){x, y}, h, 2, *c);
	return 0;
}

int lua_draw_rectangle(lua_State* L) {
	float x = lua_tonumber(L, -5),
		  y = lua_tonumber(L, -4),
		  w = lua_tonumber(L, -3),
		  h = lua_tonumber(L, -2);
	Color* c = lua_touserdata(L, -1);
	lua_pop(L, 5);
	DrawRectangle(x, y, w, h, *c);
	return 0;
}

// draw_text3d(text, {x, y, z}, size, color)
int lua_draw_text3d(lua_State* L) {
	Color* c = lua_touserdata(L, -1);
	lua_pop(L, 1);
	float fontSize = lua_tonumber(L, -1);;
	lua_pop(L, 1);
	Vector3 position;

	lua_pushnumber(L, 1);
	lua_gettable(L, -2);
	position.x = lua_tonumber(L, -1);
	lua_pop(L, 1);

	lua_pushnumber(L, 2);
	lua_gettable(L, -2);
	position.y = lua_tonumber(L, -1);
	lua_pop(L, 1);

	lua_pushnumber(L, 3);
	lua_gettable(L, -2);
	position.z = lua_tonumber(L, -1);
	lua_pop(L, 2);

	char* str = (char*)lua_tostring(L, -1);
	lua_pop(L, 1);

	DrawText3D(font, str, position, fontSize, 0.05, -0.1, true, *c);
	return 0;
}

int lua_measure_text(lua_State* L) {
	int size = lua_tonumber(L, -1);
	const char* text = lua_tostring(L, -2);
	lua_pop(L, 2);

	lua_pushinteger(L, MeasureText(text, size));
	return 1;
}
int lua_measure_text_ex(lua_State* L) {
	int size = lua_tonumber(L, -1);
	const char* text = lua_tostring(L, -2);
	lua_pop(L, 2);
	Vector2 v = MeasureTextEx(font, text, size, 2);
	lua_pushinteger(L, v.x);
	lua_pushinteger(L, v.y);
	return 2;
}

int lua_get_screen_width(lua_State* L) {
	lua_pushinteger(L, GetScreenWidth());
	return 1;
}
int lua_get_screen_height(lua_State* L) {
	lua_pushinteger(L, GetScreenHeight());
	return 1;
}

int lua_getFPS(lua_State* L) {
	lua_pushinteger(L, GetFPS());
	return 1;
}

void create_raylib_table(lua_State* L) {
	lua_newtable(L);

	lua_pushstring(L, "rlPopMatrix");
	lua_pushcfunction(L, lua_rlPopMatrix);
	lua_rawset(L, -3);

	lua_pushstring(L, "rlPushMatrix");
	lua_pushcfunction(L, lua_rlPushMatrix);
	lua_rawset(L, -3);

	lua_pushstring(L, "rlTranslatef");
	lua_pushcfunction(L, lua_rlTranslatef);
	lua_rawset(L, -3);

	lua_pushstring(L, "rlRotatef");
	lua_pushcfunction(L, lua_rlRotatef);
	lua_rawset(L, -3);

	lua_pushstring(L, "draw_cube");
	lua_pushcfunction(L, lua_draw_cube);
	lua_rawset(L, -3);

	lua_pushstring(L, "draw_line");
	lua_pushcfunction(L, lua_draw_line);
	lua_rawset(L, -3);

	lua_pushstring(L, "create_color");
	lua_pushcfunction(L, lua_create_color);
	lua_rawset(L, -3);

	lua_pushstring(L, "perlin2d");
	lua_pushcfunction(L, lua_perlin2d);
	lua_rawset(L, -3);

	lua_pushstring(L, "draw_text");
	lua_pushcfunction(L, lua_draw_text);
	lua_rawset(L, -3);

	lua_pushstring(L, "draw_text3d");
	lua_pushcfunction(L, lua_draw_text3d);
	lua_rawset(L, -3);

	lua_pushstring(L, "draw_rectangle");
	lua_pushcfunction(L, lua_draw_rectangle);
	lua_rawset(L, -3);

	lua_pushstring(L, "measure_text");
	lua_pushcfunction(L, lua_measure_text);
	lua_rawset(L, -3);
	lua_pushstring(L, "measure_text_ex");
	lua_pushcfunction(L, lua_measure_text_ex);
	lua_rawset(L, -3);

	lua_pushstring(L, "get_screen_width");
	lua_pushcfunction(L, lua_get_screen_width);
	lua_rawset(L, -3);
	lua_pushstring(L, "get_screen_height");
	lua_pushcfunction(L, lua_get_screen_height);
	lua_rawset(L, -3);

	lua_pushstring(L, "getFPS");
	lua_pushcfunction(L, lua_getFPS);
	lua_rawset(L, -3);

	lua_setglobal(L, "raylib");
}
