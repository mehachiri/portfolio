#ifndef RENDU_H
#define RENDU_H

#include "jeu.h"
#include <SDL2/SDL.h>
int rendu_init(SDL_Renderer *ren);
void rendu_quit(void);
void rect(SDL_Renderer *r, int x, int y, int w, int h, int R, int G, int B);
void sprite(SDL_Renderer *ren, SDL_Texture *tex, int sw, int sh, int ligne,
            int col, int cx, int cy, int regard);
void barre_energie(SDL_Renderer *r, int gx, int gy, float frac);
void dessiner(SDL_Renderer *ren, Monde *M);

#endif