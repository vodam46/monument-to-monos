#include "raylib.h"

Font font;

void SetFont(char* filename) {
	font = LoadFontEx(filename, 20, 0, 500);
}
