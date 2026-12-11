#include "raylib.h"

Font font;

void SetFont(char* filename) {
	font = LoadFontEx(filename, 100, 0, 500);
}
