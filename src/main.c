
#include "raylib.h"
#include "rcamera.h"
#include "rlgl.h"

#include <lua.h>
#include <lualib.h>
#include <lauxlib.h>
#include <luajit.h>

#include "font.h"
#include "luaw.h"


#if defined(PLATFORM_DESKTOP)
    #define GLSL_VERSION            330
#else   // PLATFORM_ANDROID, PLATFORM_WEB
    #define GLSL_VERSION            100
#endif

int main(void) {
	lua_State* L = luaL_newstate();
	luaL_openlibs(L);

	create_raylib_table(L);

	luaL_dostring(L, "package.path = 'lua/?.lua;' .. package.path");
	luaL_dofile(L, "./lua/init.lua");

	lua_getfield(L, -1, "load");
	lua_pcall(L, 0, 0, 0);

	const int screenWidth = 800;
	const int screenHeight = 450;

	SetTraceLogLevel(LOG_ERROR);

	InitWindow(screenWidth, screenHeight, "monument to monos");
	ToggleFullscreen();

	SetFont("../assets/font.ttf");

	// Shader alphaDiscard = LoadShader(NULL, TextFormat("resources/shaders/glsl%i/alpha_discard.fs", GLSL_VERSION));

	Camera camera = { 0 };
	camera.position = (Vector3){ 0.0f, 10.0f, 0.0f };
	camera.target = (Vector3){ 1.0f, -1.0f, 0.0f };
	camera.up = (Vector3){ 0.0f, 1.0f, 0.0f };
	camera.fovy = 60.0f;
	camera.projection = CAMERA_PERSPECTIVE;

	DisableCursor();

	float speed = 5.0f;

	// SetTargetFPS(60);
	while (!WindowShouldClose()) {

		float dt = GetFrameTime();

        UpdateCameraPro(&camera,
            (Vector3){
                dt*((IsKeyDown(KEY_W) || IsKeyDown(KEY_UP))*speed - (IsKeyDown(KEY_S) || IsKeyDown(KEY_DOWN))*speed),
                dt*((IsKeyDown(KEY_D) || IsKeyDown(KEY_RIGHT))*speed - (IsKeyDown(KEY_A) || IsKeyDown(KEY_LEFT))*speed),
                dt*((IsKeyDown(KEY_SPACE)*speed) - ((IsKeyDown(KEY_LEFT_SHIFT) || IsKeyDown(KEY_RIGHT_SHIFT)))*speed),
            },
            (Vector3){GetMouseDelta().x*0.1f, GetMouseDelta().y*0.1f, 0.0f}, 0.0f);
		if (camera.position.y < 0.1f) camera.position.y = 0.1f;

		if (IsKeyPressed(KEY_R) && (IsKeyDown(KEY_LEFT_CONTROL) || IsKeyDown(KEY_RIGHT_CONTROL))) {
			lua_getfield(L, -1, "restart");
			lua_pcall(L, 0, 0, 0);
		}

		lua_getfield(L, -1, "update");
		lua_pushnumber(L, dt
				* (IsKeyDown(KEY_LEFT_ALT) ? 10 : 1)
				);
		lua_pcall(L, 1, 0, 0);

		BeginDrawing();
		ClearBackground(BLUE);

		BeginMode3D(camera);

		// BeginShaderMode(alphaDiscard);

		DrawCube((Vector3){camera.position.x, 100+camera.position.y, camera.position.z},
				10, 10, 10, YELLOW);

		DrawCube((Vector3){camera.position.x, -0.05f, camera.position.z}, 1024.0f, 0.1f, 1024.0f, GREEN);

		lua_getfield(L, -1, "draw");

		lua_newtable(L);

		lua_pushstring(L, "x");
		lua_pushnumber(L, camera.position.x);
		lua_rawset(L, -3);

		lua_pushstring(L, "y");
		lua_pushnumber(L, camera.position.z);
		lua_rawset(L, -3);

		lua_pushstring(L, "dx");
		lua_pushnumber(L, camera.target.x);
		lua_rawset(L, -3);

		lua_pushstring(L, "dy");
		lua_pushnumber(L, camera.target.z);
		lua_rawset(L, -3);
		lua_pcall(L, 1, 0, 0);

		if (lua_gettop(L) != 1) {
			dumpstack(L);
			break;
		}

		// EndShaderMode();

		EndMode3D();

		lua_getfield(L, -1, "draw2d");
		lua_pcall(L, 0, 0, 0);

		if (lua_gettop(L) != 1) {
			dumpstack(L);
			break;
		}

		const char* str = TextFormat("FPS: %d", GetFPS());
		DrawTextEx(font, str, (Vector2){
				0,
				GetScreenHeight()-70
				}, 20, 0, BLACK);

		EndDrawing();
	}

	lua_getfield(L, -1, "stop");
	lua_pcall(L, 0, 0, 0);

	CloseWindow();

	return 0;
}

