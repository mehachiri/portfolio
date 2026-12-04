#include "rendu.h"
#include <SDL2/SDL_image.h>

SDL_Texture *texLoup = NULL;
SDL_Texture *texMouton = NULL;

#define COLS 4
#define ROWS 5

int wLoup;
int hLoup;
int wMouton;
int hMouton;
int frame = 0;

int rendu_init(SDL_Renderer *ren) {
  SDL_Surface *s;

  IMG_Init(IMG_INIT_PNG);

  s = IMG_Load("sprites/loup.png");
  if (s) {
    wLoup = s->w;
    hLoup = s->h;
    texLoup = SDL_CreateTextureFromSurface(ren, s);
    SDL_FreeSurface(s);
  }

  s = IMG_Load("sprites/mouton.png");
  if (s) {
    wMouton = s->w;
    hMouton = s->h;
    texMouton = SDL_CreateTextureFromSurface(ren, s);
    SDL_FreeSurface(s);
  }

  return texLoup != NULL && texMouton != NULL;
}
void rendu_quit(void) {
  if (texLoup)
    SDL_DestroyTexture(texLoup);

  if (texMouton)
    SDL_DestroyTexture(texMouton);

  IMG_Quit();
}

void rect(SDL_Renderer *r, int x, int y, int w, int h, int R, int G, int B) {
  SDL_Rect rc;
  SDL_SetRenderDrawColor(r, R, G, B, 255);
  rc.x = x;
  rc.y = y;
  rc.w = w;
  rc.h = h;
  SDL_RenderFillRect(r, &rc);
}
void sprite(SDL_Renderer *ren, SDL_Texture *tex, int sw, int sh, int ligne,
            int col, int cx, int cy, int regard) {
  SDL_Rect source;
  SDL_Rect destination;
  SDL_Rect state;
  SDL_RendererFlip flip;

  int offset_x;
  int offset_y;
  float zoom;

  source.x = 0;
  source.y = 0;
  source.w = sw;
  source.h = sh;

  offset_x = source.w / COLS;
  offset_y = source.h / ROWS;

  state.x = col * offset_x;
  state.y = ligne * offset_y;
  state.w = offset_x;
  state.h = offset_y;

  zoom = (TILE * 1.6f) / state.h;

  destination.w = (int)(state.w * zoom);
  destination.h = (int)(state.h * zoom);
  destination.x = cx * TILE + (TILE - destination.w) / 2;
  destination.y = cy * TILE + (TILE - destination.h) / 2;

  if (regard == OUEST)
    flip = SDL_FLIP_HORIZONTAL;
  else
    flip = SDL_FLIP_NONE;

  SDL_RenderCopyEx(ren, tex, &state, &destination, 0, NULL, flip);
}

void barre_energie(SDL_Renderer *r, int gx, int gy, float frac) {
  int x = gx * TILE + 3;
  int y = gy * TILE + 1;
  int w = TILE - 6;

  if (frac < 0)
    frac = 0;
  if (frac > 1)
    frac = 1;

  rect(r, x, y, w, 4, 30, 30, 30);
  rect(r, x, y, w * frac, 4, 255 * (1 - frac), 255 * frac, 40);
}
void dessiner(SDL_Renderer *ren, Monde *M) {
  int x;
  int y;
  int i;
  int ligne;

  SDL_SetRenderDrawColor(ren, 0, 0, 0, 255);
  SDL_RenderClear(ren);

  for (y = 0; y < H; y++) {
    for (x = 0; x < L; x++) {
      if (M->grille[y][x] == 1) {
        rect(ren, x * TILE, y * TILE, TILE, TILE, 110, 95,
             80); // obstacle:marron
      } else if (M->herbe[y][x] == 0) {
        rect(ren, x * TILE, y * TILE, TILE, TILE, 95, 160, 90); // herbe:vert
      } else if (M->herbe[y][x] == ARIDE) {
        rect(ren, x * TILE, y * TILE, TILE, TILE, 196, 178,
             135); // beige:zone sans herbe
      } else {
        rect(ren, x * TILE, y * TILE, TILE, TILE, 150, 120,
             70); // herbe mangé recemment
      }
    }
  }

  frame = frame + 1;
  frame = frame % COLS;

  for (i = 0; i < NB_TOTAL; i++) {
    if (M->ag[i].vivant) {
      if (M->ag[i].bouge) {
        ligne = 1;
      } else {
        ligne = 0;
      }

      if (M->ag[i].loup) {
        if (texLoup) {
          sprite(ren, texLoup, wLoup, hLoup, ligne, frame, M->ag[i].x,
                 M->ag[i].y, M->ag[i].regard);
        } else {
          rect(ren, M->ag[i].x * TILE, M->ag[i].y * TILE, TILE, TILE, 60, 60,
               80);
        }
      } else {
        if (texMouton) {
          sprite(ren, texMouton, wMouton, hMouton, ligne, frame, M->ag[i].x,
                 M->ag[i].y, M->ag[i].regard);
        } else {
          rect(ren, M->ag[i].x * TILE, M->ag[i].y * TILE, TILE, TILE, 240, 240,
               235);
        }
      }

      barre_energie(ren, M->ag[i].x, M->ag[i].y,
                    M->ag[i].energie / ENERGIE_MAX);
    }
  }

  SDL_RenderPresent(ren);
}