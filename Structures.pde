/*
  STRUCTURES
  A hillside monastery (the focal point, placed opposite the summit), a small
  village on the river bank, a foreground cairn with prayer flags that leads
  the eye toward the summit, and lamps that come on at dusk.
*/

boolean hasGompa = false;
float gompaX, gompaY, gompaZ;
final float GOMPA_SCALE = 1.7f;

final int MAX_HOUSES = 10;
int nHouses = 0;
float[] hsX = new float[MAX_HOUSES], hsY = new float[MAX_HOUSES], hsZ = new float[MAX_HOUSES];
float[] hsW = new float[MAX_HOUSES], hsH = new float[MAX_HOUSES], hsD = new float[MAX_HOUSES];
float[] hsR = new float[MAX_HOUSES], hsG = new float[MAX_HOUSES], hsB = new float[MAX_HOUSES];
float villX, villZ;

int nRocks = 0;
final int MAX_ROCKS = 24;
float[] rkX = new float[MAX_ROCKS], rkY = new float[MAX_ROCKS], rkZ = new float[MAX_ROCKS];
float[] rkS = new float[MAX_ROCKS], rkSeed = new float[MAX_ROCKS];

float poleX, poleY, poleZ, poleH;
float flagEndX, flagEndY, flagEndZ;

final int MAX_LAMPS = 40;
int nLamps = 0;
float[] lpX = new float[MAX_LAMPS], lpY = new float[MAX_LAMPS], lpZ = new float[MAX_LAMPS], lpS = new float[MAX_LAMPS];

final int[][] FLAG_COL = {{30, 98, 208}, {244, 242, 234}, {216, 48, 42}, {38, 148, 76}, {246, 198, 42}};

void addLamp(float x, float y, float z, float s) {
  if (nLamps >= MAX_LAMPS) return;
  lpX[nLamps] = x; lpY[nLamps] = y; lpZ[nLamps] = z; lpS[nLamps] = s;
  nLamps++;
}

boolean nearHouse(float x, float z) {
  return nHouses > 0 && dist(x, z, villX, villZ) < 56;
}

// ============================================
// PLACEMENT (runs before the terrain is baked: it levels the building site)
// ============================================

void placeStructures() {
  randomSeed(sceneSeed + 4001);
  nLamps = 0;
  nRocks = 0;
  placeGompa();
  placeVillage();
  placeCairn();
}

void placeGompa() {
  // beneath the great peak, nudged outward so the two never stack exactly
  float targetX = 640 + (focalX - 640) * 0.565f + (focalX < 640 ? -70 : 70);
  float best = 1e9f, bx = targetX, bz = -80;
  hasGompa = false;

  for (int n = 0; n < 1500; n++) {
    float x = random(targetX - 200, targetX + 200);
    float z = random(-170, 50);
    if (z > RIVER_Z0 && abs(x - riverX(z)) < riverHalfWidth(z) + 95) continue;
    float g = groundY(x, z);
    float hab = baseYat(z) - g;
    if (hab < 30 || hab > 150) continue;
    float rough = 0;
    for (int dz = -40; dz <= 40; dz += 40)
      for (int dx = -48; dx <= 48; dx += 24)
        rough = max(rough, abs(groundY(x + dx, z + dz) - g));
    float score = rough * 2 + abs(x - targetX) * 0.12f + abs(hab - 80) * 0.25f;
    if (score < best) { best = score; bx = x; bz = z; hasGompa = true; }
  }

  gompaX = bx; gompaZ = bz;
  float g = groundY(bx, bz);

  // level a terrace for the monastery
  for (int iz = 0; iz < terrainRows; iz++) {
    float z = MESH_Z_START + iz * MESH_STEP_Z;
    if (abs(z - bz) > 110) continue;
    for (int ix = 0; ix < terrainCols; ix++) {
      float x = MESH_X_START + ix * MESH_STEP_X;
      float d = sqrt(sq((x - bx) / 1.3f) + sq((z - bz) * 1.25f));
      if (d > 118) continue;
      float w = 1 - smooth01(58, 118, d);
      terrainY[iz][ix] = lerp(terrainY[iz][ix], g, w);
    }
  }
  gompaY = g;
  hasGompa = true;

  // window lamps
  float S = GOMPA_SCALE;
  for (int k = -1; k <= 1; k += 2) addLamp(gompaX + k * 13 * S, gompaY - 11 * S, gompaZ + 13.8f * S, 14 * S);
  addLamp(gompaX - 6 * S, gompaY - 33 * S, gompaZ + 8.8f * S, 11 * S);
  addLamp(gompaX + 6 * S, gompaY - 33 * S, gompaZ + 8.8f * S, 11 * S);
}

void placeVillage() {
  nHouses = 0;
  float best = 1e9f, cx = riverBase + 120, cz = 90;
  for (int n = 0; n < 500; n++) {
    float z = random(-40, 200);
    float side = random(1) < 0.5f ? -1 : 1;
    float x = riverX(z) + side * (riverHalfWidth(z) + random(60, 120));
    if (x < 300 || x > 980) continue;
    if (hasGompa && dist(x, z, gompaX, gompaZ) < 90) continue;
    float g = groundY(x, z);
    float hab = baseYat(z) - g;
    float rough = abs(groundY(x + 16, z) - g) + abs(groundY(x, z + 16) - g) + abs(groundY(x - 16, z) - g);
    float score = rough + abs(hab - 6) * 0.6f;
    if (score < best) { best = score; cx = x; cz = z; }
  }
  villX = cx; villZ = cz;

  int want = int(random(6, 9));
  for (int tries = 0; tries < 120 && nHouses < want; tries++) {
    float hx = cx + random(-36, 36), hz = cz + random(-22, 22);
    if (hz > RIVER_Z0 && abs(hx - riverX(hz)) < riverHalfWidth(hz) + 34) continue;
    boolean clash = false;
    for (int j = 0; j < nHouses; j++) if (abs(hx - hsX[j]) < 17 && abs(hz - hsZ[j]) < 13) clash = true;
    if (clash) continue;

    int i = nHouses++;
    hsW[i] = random(9, 14);
    hsH[i] = random(5, 8);
    hsD[i] = hsW[i] * random(0.7f, 0.9f);
    hsX[i] = hx; hsZ[i] = hz;
    float y = 0;
    for (int dx = -1; dx <= 1; dx += 2)
      for (int dz = -1; dz <= 1; dz += 2)
        y = max(y, groundY(hx + dx * hsW[i] * 0.5f, hz + dz * hsD[i] * 0.5f));
    hsY[i] = y + 0.8f;
    float v = random(1);
    hsR[i] = lerp(226, 196, v); hsG[i] = lerp(214, 168, v); hsB[i] = lerp(196, 138, v);
    if (v > 0.8f) { hsR[i] = 168; hsG[i] = 78; hsB[i] = 60; }
    addLamp(hx - hsW[i] * 0.2f, hsY[i] - hsH[i] * 0.55f, hz + hsD[i] * 0.5f + 1.2f, 7);
  }
}

void placeCairn() {
  // The cairn sits opposite the summit, so the flag line rises toward it.
  float side = focalX < width / 2.0f ? 1 : -1;
  float z = 232;
  poleX = side > 0 ? 984 : 296;
  poleZ = z;
  poleY = groundY(poleX, poleZ);
  poleH = 150;

  // the line leaves the top of the frame, clear of the summit
  float endScreenX = side > 0 ? 830 : 450;
  flagEndX = 640 + (endScreenX - 640) / 1.5f;
  flagEndY = 70 + random(-10, 10);
  flagEndZ = z - 4;

  for (int i = 0; i < 9; i++) {
    float a = random(TWO_PI), r = random(2, 26);
    int k = nRocks++;
    rkX[k] = poleX + cos(a) * r; rkZ[k] = poleZ + sin(a) * r * 0.7f;
    rkY[k] = groundY(rkX[k], rkZ[k]) + 1;
    rkS[k] = random(7, 17) * (1 - r / 70.0f);
    rkSeed[k] = random(1000);
  }
  // a few boulders in the opposite corner anchor the foreground
  float bxc = side > 0 ? 330 : 950;
  for (int i = 0; i < 5; i++) {
    float a = random(TWO_PI), r = random(2, 30);
    int k = nRocks++;
    rkX[k] = bxc + cos(a) * r; rkZ[k] = 300 + sin(a) * r * 0.6f;
    rkY[k] = groundY(rkX[k], rkZ[k]) + 1;
    rkS[k] = random(8, 20);
    rkSeed[k] = random(1000);
  }
}

// ============================================
// DRAW PRIMITIVES (call inside beginShape(TRIANGLES))
// ============================================

void litTri(float x1, float y1, float z1, float x2, float y2, float z2, float x3, float y3, float z3,
            float r, float g, float b, float sh) {
  float ux = x2 - x1, uy = y2 - y1, uz = z2 - z1;
  float vx = x3 - x1, vy = y3 - y1, vz = z3 - z1;
  float nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx;
  float cx = (x1 + x2 + x3) / 3, cy = (y1 + y2 + y3) / 3, cz = (z1 + z2 + z3) / 3;
  if (nx * (eyeX - cx) + ny * (eyeY - cy) + nz * (eyeZ - cz) < 0) { nx = -nx; ny = -ny; nz = -nz; }
  float l = max(0.0001f, sqrt(nx * nx + ny * ny + nz * nz));
  litFill(nx / l, ny / l, nz / l, sh, r, g, b, cx, cy, cz);
  vertex(x1, y1, z1); vertex(x2, y2, z2); vertex(x3, y3, z3);
}

void litQuad(float x1, float y1, float z1, float x2, float y2, float z2,
             float x3, float y3, float z3, float x4, float y4, float z4,
             float r, float g, float b, float sh) {
  litTri(x1, y1, z1, x2, y2, z2, x3, y3, z3, r, g, b, sh);
  litTri(x1, y1, z1, x3, y3, z3, x4, y4, z4, r, g, b, sh);
}

void box3(float x, float yb, float z, float w, float h, float d, float r, float g, float b, float sh) {
  float x0 = x - w / 2, x1 = x + w / 2, z0 = z - d / 2, z1 = z + d / 2, yt = yb - h;
  litQuad(x0, yb, z1, x1, yb, z1, x1, yt, z1, x0, yt, z1, r, g, b, sh);   // front
  litQuad(x0, yb, z0, x0, yb, z1, x0, yt, z1, x0, yt, z0, r, g, b, sh);   // left
  litQuad(x1, yb, z1, x1, yb, z0, x1, yt, z0, x1, yt, z1, r, g, b, sh);   // right
  litQuad(x0, yt, z1, x1, yt, z1, x1, yt, z0, x0, yt, z0, r, g, b, sh);   // top
}

// truncated pyramid roof
void roof3(float x, float yb, float z, float w, float d, float tw, float td, float h,
           float r, float g, float b, float sh) {
  float x0 = x - w / 2, x1 = x + w / 2, z0 = z - d / 2, z1 = z + d / 2;
  float a0 = x - tw / 2, a1 = x + tw / 2, c0 = z - td / 2, c1 = z + td / 2, yt = yb - h;
  litQuad(x0, yb, z1, x1, yb, z1, a1, yt, c1, a0, yt, c1, r, g, b, sh);
  litQuad(x0, yb, z0, x0, yb, z1, a0, yt, c1, a0, yt, c0, r, g, b, sh);
  litQuad(x1, yb, z1, x1, yb, z0, a1, yt, c0, a1, yt, c1, r, g, b, sh);
  litQuad(a0, yt, c1, a1, yt, c1, a1, yt, c0, a0, yt, c0, r, g, b, sh);
}

void rock3(float x, float y, float z, float s, float seed, float sh) {
  int K = 7;
  float rx0 = 0, ry0 = 0, rz0 = 0;
  float[] px = new float[K], pz = new float[K], py = new float[K], bx = new float[K], bz = new float[K];
  for (int k = 0; k < K; k++) {
    float a = k * TWO_PI / K + noise(seed, k) * 0.6f;
    float rr = s * (0.72f + 0.55f * noise(seed + 10, k * 1.7f));
    px[k] = x + cos(a) * rr; pz[k] = z + sin(a) * rr * 0.8f;
    py[k] = y - s * (0.28f + 0.30f * noise(seed + 20, k * 2.3f));
    bx[k] = x + cos(a) * rr * 1.14f; bz[k] = z + sin(a) * rr * 0.8f * 1.14f;
  }
  float ay = y - s * (0.72f + 0.2f * noise(seed + 30, 1));
  float tone = 0.78f + 0.4f * noise(seed + 40, 2);
  for (int k = 0; k < K; k++) {
    int n = (k + 1) % K;
    float v = 0.88f + 0.24f * noise(seed + k, 9);
    litTri(x, ay, z, px[k], py[k], pz[k], px[n], py[n], pz[n], 108 * tone * v, 102 * tone * v, 98 * tone * v, sh);
    litQuad(bx[k], y + 1, bz[k], bx[n], y + 1, bz[n], px[n], py[n], pz[n], px[k], py[k], pz[k],
            92 * tone * v, 88 * tone * v, 86 * tone * v, sh);
  }
}

// ============================================
// PRAYER FLAGS
// ============================================

void flagString(float ax, float ay, float az, float bx, float by, float bz,
                float sag, int n, float fw, float fh, float phase0) {

  int COLS = 4, ROWS = 3;
  float gust = 0.6f + 0.8f * noise(sceneTime * 0.33f, phase0);
  float dirW = windX > 0 ? 1 : -1;
  float[][] P = new float[(COLS + 1) * (ROWS + 1)][3];

  // the string itself, a thin dark ribbon
  float lw = fh * 0.035f + 0.18f;
  for (int s = 0; s < 24; s++) {
    float t0 = s / 24.0f, t1 = (s + 1) / 24.0f;
    float x0 = lerp(ax, bx, t0), y0 = lerp(ay, by, t0) + sag * 4 * t0 * (1 - t0), z0 = lerp(az, bz, t0);
    float x1 = lerp(ax, bx, t1), y1 = lerp(ay, by, t1) + sag * 4 * t1 * (1 - t1), z1 = lerp(az, bz, t1);
    litQuad(x0, y0, z0, x1, y1, z1, x1, y1 + lw, z1, x0, y0 + lw, z0, 70, 56, 46, 1);
  }

  for (int i = 0; i < n; i++) {
    float t0 = (i + 0.07f) / n, t1 = (i + 0.93f) / n;
    int[] c = FLAG_COL[i % 5];

    for (int k = 0; k <= COLS; k++) {
      float t = lerp(t0, t1, k / (float) COLS);
      float sx = lerp(ax, bx, t), sy = lerp(ay, by, t) + sag * 4 * t * (1 - t) + lw, sz = lerp(az, bz, t);
      for (int m = 0; m <= ROWS; m++) {
        float v = m / (float) ROWS;
        float ph = sceneTime * 3.3f + i * 0.9f + k * 0.8f + phase0;
        float amp = fh * 0.40f * gust * v;
        float dz = sin(ph) * amp;
        float dx = dirW * fh * 0.34f * gust * v * (0.55f + 0.45f * sin(ph * 0.7f + 1.3f));
        float dy = v * fh - abs(dx) * 0.30f;
        float[] p = P[k * (ROWS + 1) + m];
        p[0] = sx + dx; p[1] = sy + dy; p[2] = sz + dz;
      }
    }
    float sh = 1;
    for (int k = 0; k < COLS; k++) {
      for (int m = 0; m < ROWS; m++) {
        float[] p00 = P[k * (ROWS + 1) + m], p10 = P[(k + 1) * (ROWS + 1) + m];
        float[] p01 = P[k * (ROWS + 1) + m + 1], p11 = P[(k + 1) * (ROWS + 1) + m + 1];
        litQuad(p00[0], p00[1], p00[2], p10[0], p10[1], p10[2], p11[0], p11[1], p11[2], p01[0], p01[1], p01[2],
                c[0] * 1.08f, c[1] * 1.08f, c[2] * 1.08f, sh);
      }
    }
  }
}

// ============================================
// DRAW
// ============================================

void drawStructures() {

  noStroke();
  beginShape(TRIANGLES);

  if (hasGompa) drawGompa();

  for (int i = 0; i < nHouses; i++) {
    float sh = shadeAt(hsX[i], hsZ[i]);
    box3(hsX[i], hsY[i], hsZ[i], hsW[i], hsH[i], hsD[i], hsR[i], hsG[i], hsB[i], sh);
    roof3(hsX[i], hsY[i] - hsH[i], hsZ[i], hsW[i] * 1.12f, hsD[i] * 1.12f, hsW[i] * 0.95f, hsD[i] * 0.9f, 1.6f,
          110, 84, 66, sh);
    // window
    float lampF = lampFactor();
    emitFill(lerp(40, 255, lampF), lerp(34, 186, lampF), lerp(36, 96, lampF), hsX[i], hsY[i], hsZ[i]);
    float wx = hsX[i] - hsW[i] * 0.2f, wy = hsY[i] - hsH[i] * 0.55f, wz = hsZ[i] + hsD[i] * 0.5f + 0.2f;
    float ww = hsW[i] * 0.17f, wh = hsH[i] * 0.3f;
    vertex(wx - ww, wy - wh, wz); vertex(wx + ww, wy - wh, wz); vertex(wx + ww, wy + wh, wz);
    vertex(wx - ww, wy - wh, wz); vertex(wx + ww, wy + wh, wz); vertex(wx - ww, wy + wh, wz);
  }

  // cairns and the foreground pole
  for (int i = 0; i < nRocks; i++) rock3(rkX[i], rkY[i], rkZ[i], rkS[i], rkSeed[i], 1);
  box3(poleX, poleY, poleZ, 3.4f, poleH, 3.4f, 104, 80, 60, 1);

  // prayer flags: one line rising out of the frame
  flagString(poleX, poleY - poleH, poleZ, flagEndX, flagEndY, flagEndZ, 12, 19, 19, 15, 1.7f);

  endShape();
}

void drawGompa() {
  float S = GOMPA_SCALE;
  float x = gompaX, y = gompaY, z = gompaZ;
  float sh = shadeAt(x, z);

  float[] white = {240, 232, 216}, maroon = {136, 40, 36}, gold = {234, 178, 62}, stone = {132, 122, 110};

  box3(x, y + 1, z, 58 * S, 6 * S, 36 * S, stone[0], stone[1], stone[2], sh);                  // terrace wall
  box3(x, y - 5 * S, z, 44 * S, 17 * S, 26 * S, white[0], white[1], white[2], sh);             // main hall
  box3(x, y - 22 * S, z, 45.5f * S, 5 * S, 27.5f * S, maroon[0], maroon[1], maroon[2], sh);    // maroon band
  box3(x, y - 27 * S, z, 52 * S, 2.6f * S, 32 * S, gold[0], gold[1], gold[2], sh);             // gilded eaves
  box3(x, y - 29.6f * S, z, 28 * S, 11 * S, 17 * S, white[0], white[1], white[2], sh);         // upper tier
  box3(x, y - 40.6f * S, z, 29.5f * S, 4 * S, 18.5f * S, maroon[0], maroon[1], maroon[2], sh); // upper band
  roof3(x, y - 44.6f * S, z, 38 * S, 25 * S, 13 * S, 7 * S, 9 * S,
        gold[0] * 1.12f, gold[1] * 1.1f, gold[2] * 1.05f, sh);                                 // golden roof
  box3(x, y - 53.6f * S, z, 2.2f * S, 8 * S, 2.2f * S, gold[0], gold[1], gold[2], sh);         // finial

  // door
  litQuad(x - 3.4f * S, y - 5 * S, z + 13.1f * S, x + 3.4f * S, y - 5 * S, z + 13.1f * S,
          x + 3.4f * S, y - 15 * S, z + 13.1f * S, x - 3.4f * S, y - 15 * S, z + 13.1f * S, 96, 30, 28, sh);

  // windows glow when the lamps are lit
  float lampF = lampFactor();
  emitFill(lerp(36, 255, lampF), lerp(30, 188, lampF), lerp(34, 98, lampF), x, y, z);
  for (int k = -1; k <= 1; k += 2) {
    float wx = x + k * 13 * S;
    quadFlat(wx - 2.4f * S, y - 15 * S, wx + 2.4f * S, y - 7 * S, z + 13.2f * S);
  }
  quadFlat(x - 8.2f * S, y - 36 * S, x - 3.8f * S, y - 30 * S, z + 8.7f * S);
  quadFlat(x + 3.8f * S, y - 36 * S, x + 8.2f * S, y - 30 * S, z + 8.7f * S);

  // strings of tiny prayer flags from the finial to the terrace
  flagString(x, y - 61 * S, z, x - 40 * S, y - 4 * S, z + 14 * S, 3, 7, 3.4f * S, 3.0f * S, 2.2f);
  flagString(x, y - 61 * S, z, x + 40 * S, y - 4 * S, z + 14 * S, 3, 7, 3.4f * S, 3.0f * S, 4.4f);
}

void quadFlat(float x0, float y0, float x1, float y1, float z) {
  vertex(x0, y0, z); vertex(x1, y0, z); vertex(x1, y1, z);
  vertex(x0, y0, z); vertex(x1, y1, z); vertex(x0, y1, z);
}

float lampFactor() {
  return (1 - smooth01(-0.06f, 0.26f, sunElev)) * (0.35f + 0.65f * (1 - overcast * 0.3f)) + overcast * 0.0f;
}

void drawLamps() {
  float lf = lampFactor();
  if (lf < 0.02f) return;
  blendMode(ADD);
  imageMode(CENTER);
  for (int i = 0; i < nLamps; i++) {
    float flick = 0.86f + 0.14f * noise(i * 7.1f, sceneTime * 2.2f);
    float f = fogAt(lpX[i], lpY[i], lpZ[i]);
    float a = lf * flick * (1 - f * 0.6f);
    pushMatrix();
    translate(lpX[i], lpY[i], lpZ[i] + 1.5f);
    tint(255, 150, 60, 105 * a);
    image(glowImg, 0, 0, lpS[i] * 3.6f, lpS[i] * 3.6f);
    tint(255, 214, 140, 235 * a);
    image(glowImg, 0, 0, lpS[i] * 1.1f, lpS[i] * 1.1f);
    popMatrix();
  }
  noTint();
  blendMode(BLEND);
}
