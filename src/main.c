#include <stdio.h>

#include "raylib.h"
#include "rcamera.h"
#include "rlgl.h"

#include <lua.h>
#include <lualib.h>
#include <lauxlib.h>
#include <luajit.h>

static void dumpstack(lua_State *L) {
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

int lua_draw_cube(lua_State* L) {
	float angle = lua_tonumber(L, -4),
		  anglex = lua_tonumber(L, -3),
		  angley = lua_tonumber(L, -2),
		  anglez = lua_tonumber(L, -1);
	lua_pop(L, 4);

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
	lua_pop(L, 1);

	rlPushMatrix();

	rlTranslatef(x, y, z);
	rlRotatef(-angle,anglex,angley,anglez);

	DrawCube((Vector3){0,0,0}, width, height, length, *c);
	DrawCubeWires((Vector3){0,0,0}, width, height, length, BLACK);

	rlPopMatrix();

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

#include "noise.c"

int lua_perlin2d(lua_State* L) {
	float x = lua_tonumber(L, -4),
		  y = lua_tonumber(L, -3),
		  freq = lua_tonumber(L, -2),
		  depth = lua_tonumber(L, -1);
	lua_pop(L, 4);
	lua_pushnumber(L, perlin2d(x, y, freq, depth));
	return 1;
}

char* str = NULL;
int lua_draw_text(lua_State* L) {
	str = (char*)lua_tostring(L, -1);
	lua_pop(L, 1);
	return 0;
}


int main(void) {
	// TODO: lua setup


	lua_State* L = luaL_newstate();
	luaL_openlibs(L);

	lua_newtable(L);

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
	lua_setglobal(L, "raylib");


	luaL_dostring(L, "package.path = 'lua/?.lua;' .. package.path");
	luaL_dofile(L, "./lua/init.lua");

	lua_getfield(L, -1, "load");
	lua_pcall(L, 0, 0, 0);

	const int screenWidth = 800;
	const int screenHeight = 450;

	SetTraceLogLevel(LOG_ERROR);

	InitWindow(screenWidth, screenHeight, "monument to monos");
	ToggleFullscreen();

	// camera setup
	int cameraMode = CAMERA_FREE;

	Camera camera = { 0 };
	camera.position = (Vector3){ 0.0f, 2.0f, 0.0f };
	camera.target = (Vector3){ 10.0f, 2.0f, 0.0f };
	camera.up = (Vector3){ 0.0f, 10.0f, 0.0f };
	camera.fovy = 60.0f;
	camera.projection = CAMERA_PERSPECTIVE;

	DisableCursor();

	// SetTargetFPS(60);
	while (!WindowShouldClose()) {
		float dt = GetFrameTime();
		lua_getfield(L, -1, "update");
		lua_pushnumber(L, dt);
		lua_pcall(L, 1, 0, 0);

		UpdateCamera(&camera, cameraMode);

		BeginDrawing();
		ClearBackground(BLUE);

		BeginMode3D(camera);

		DrawCube((Vector3){camera.position.x, 100+camera.position.y, camera.position.z},
				10, 10, 10, YELLOW);

		DrawCube((Vector3){camera.position.x, 0.0f, camera.position.z}, 1024.0f, 0.1f, 1024.0f, GREEN);

		// TODO: draw lua
		lua_getfield(L, -1, "draw");
		lua_pushnumber(L, camera.position.x);
		lua_pushnumber(L, camera.position.z);
		lua_pcall(L, 2, 0, 0);

		if (lua_gettop(L) != 1) {
			dumpstack(L);
			break;
		}

		EndMode3D();

		DrawText(TextFormat("FPS: %d", GetFPS()), 0, 0, 20, BLACK);
		DrawText(str, 0, 20, 20, BLACK);

		EndDrawing();
	}

	CloseWindow();

	return 0;
}

