/*
  SKY, TIME OF DAY, LIGHTING
  One continuous day cycle drives sky colour, sun / moon position, light
  colour, ambient light, fog and star visibility.
*/

// ---- time-of-day key frames (hours) ----
final float[] KH = {0, 4.6f, 5.7f, 6.4f, 8.0f, 12, 16, 17.5f, 18.3f, 19.3f, 21, 24};

final int[][] K_ZEN = {
  {6, 10, 28}, {16, 24, 54}, {52, 66, 120}, {84, 120, 178}, {66, 128, 196}, {40, 104, 188},
  {58, 116, 190}, {78, 100, 170}, {70, 62, 126}, {26, 30, 72}, {8, 13, 34}, {6, 10, 28}
};
final int[][] K_HOR = {
  {24, 38, 66}, {88, 80, 120}, {246, 160, 126}, {255, 206, 152}, {206, 228, 240}, {182, 216, 238},
  {210, 226, 232}, {255, 204, 146}, {252, 124, 94}, {108, 66, 108}, {28, 42, 72}, {24, 38, 66}
};
final int[][] K_SUN = {
  {255, 255, 255}, {255, 170, 120}, {255, 172, 112}, {255, 204, 150}, {255, 236, 208}, {255, 248, 238},
  {255, 238, 206}, {255, 196, 128}, {255, 132, 84}, {255, 120, 90}, {255, 255, 255}, {255, 255, 255}
};

// ---- lighting state (read by litFill and everything else) ----
float[] skyZen   = new float[3];
float[] skyHor   = new float[3];
float[] sunCol   = new float[3];
float[] lightDir = new float[3];    // unit vector pointing TOWARD the light, y is down
float[] lightCol = new float[3];
float[] ambCol   = new float[3];    // 0..1
float[] fogCol   = new float[3];    // 0..255
float lightI = 1;
float sunElev = 0, moonElev = 0;
float dayF = 1, nightF = 0, starF = 0, glowAmt = 0, sunVis = 1;
float sunSX, sunSY, moonSX, moonSY;
float fogBase = 0.8f, fogValley = 0.15f, expo = 1.8f;
float overcast = 0;
float windX = 12;

float smooth01(float e0, float e1, float x) {
  float t = constrain((x - e0) / (e1 - e0), 0, 1);
  return t * t * (3 - 2 * t);
}

void sampleKF(int[][] tbl, float h, float[] out) {
  int i = 0;
  while (i < KH.length - 2 && h >= KH[i + 1]) i++;
  float u = constrain((h - KH[i]) / (KH[i + 1] - KH[i]), 0, 1);
  u = u * u * (3 - 2 * u);
  for (int c = 0; c < 3; c++) out[c] = lerp(tbl[i][c], tbl[i + 1][c], u);
}

void desaturate(float[] c, float amt, float lift) {
  float l = (c[0] * 0.3f + c[1] * 0.59f + c[2] * 0.11f) + lift;
  for (int k = 0; k < 3; k++) c[k] = lerp(c[k], l, amt);
}

void updateSky() {
  float h = tod;
  sampleKF(K_ZEN, h, skyZen);
  sampleKF(K_HOR, h, skyHor);
  sampleKF(K_SUN, h, sunCol);

  overcast = new float[] {0, 0.35f, 0.6f, 0.72f}[weather];
  desaturate(skyZen, overcast, 14);
  desaturate(skyHor, overcast * 0.8f, 8);

  float a = (h - 6.0f) / 12.0f * PI;
  sunElev = sin(a);
  moonElev = -sunElev;

  dayF   = smooth01(-0.15f, 0.30f, sunElev);
  nightF = 1 - dayF;
  starF  = smooth01(0.06f, -0.22f, sunElev) * (1 - overcast * 0.9f);
  sunVis = smooth01(-0.14f, 0.05f, sunElev);
  glowAmt = sunElev > -0.28f ? exp(-sq(sunElev / 0.30f)) : 0;
  glowAmt *= (1 - overcast * 0.45f);

  // screen position of sun and moon
  float horizonY = 335;
  float p = (h - 6.0f) / 12.0f;
  sunSX = width * (0.12f + 0.76f * p);
  sunSY = horizonY - sunElev * (horizonY - 96);
  float pm = (h - 18.0f) / 12.0f;
  if (pm < 0) pm += 2;
  moonSX = width * (0.12f + 0.76f * pm);
  moonSY = horizonY - moonElev * (horizonY - 110);

  // main light: sun by day, moon by night
  float weatherLight = new float[] {1.0f, 0.62f, 0.45f, 0.42f}[weather];
  float sI = smooth01(-0.05f, 0.07f, sunElev);
  float mI = smooth01(0.05f, 0.35f, moonElev) * 0.34f;
  if (sunElev > -0.04f) {
    float dx = -cos(a) * 0.92f, dy = -sin(a), dz = 0.16f;
    normalizeInto(lightDir, dx, dy, dz);
    lightCol[0] = sunCol[0] / 255.0f; lightCol[1] = sunCol[1] / 255.0f; lightCol[2] = sunCol[2] / 255.0f;
    // low sun is barely attenuated, only reddened: keep it strong for alpenglow
    lightI = sI * (1.45f + 0.15f * max(0, sunElev)) * weatherLight;
  } else {
    float dx = cos(a) * 0.92f, dy = sin(a), dz = 0.16f;
    normalizeInto(lightDir, dx, dy, dz);
    lightCol[0] = 0.62f; lightCol[1] = 0.72f; lightCol[2] = 0.95f;
    lightI = mI * weatherLight;
  }

  // ambient: sky colour by day, deep blue by night
  for (int c = 0; c < 3; c++) {
    float day = lerp(skyZen[c], skyHor[c], 0.18f) * 0.80f;
    float night = new float[] {44, 62, 108}[c];
    ambCol[c] = lerp(night, day, dayF) / 255.0f;
  }
  float amb = 1.0f + overcast * 0.35f;
  ambCol[0] *= amb; ambCol[1] *= amb; ambCol[2] *= amb;

  // fog takes the horizon colour, slightly cooler
  for (int c = 0; c < 3; c++) fogCol[c] = lerp(skyHor[c], skyZen[c], 0.20f);

  fogBase   = new float[] {0.80f, 0.86f, 0.96f, 0.92f}[weather];
  fogValley = new float[] {0.14f, 0.22f, 0.46f, 0.30f}[weather];
}

void normalizeInto(float[] out, float x, float y, float z) {
  float l = sqrt(x * x + y * y + z * z);
  out[0] = x / l; out[1] = y / l; out[2] = z / l;
}

// ============================================
// SHARED LIGHTING + ATMOSPHERIC PERSPECTIVE
// ============================================

float fogAt(float cx, float cy, float cz) {
  float dn = constrain((340 - cz) / 990.0f, 0, 1);
  float f = fogBase * dn * sqrt(sqrt(dn));
  f += fogValley * smooth01(430, 545, cy) * (1 - f);
  return f;
}

float[] fogTint = new float[3];

// look-up tables replace exp() in the per-triangle hot path
float[] toneLUT = new float[2049];
float[] expLUT = new float[513];

void buildLUTs() {
  for (int k = 0; k <= 2048; k++) toneLUT[k] = 1 - exp(-expo * k / 512.0f);
  for (int k = 0; k <= 512; k++) expLUT[k] = exp(-k / 64.0f);
}

float tone(float r) {
  int k = int(r * 512);
  return k >= 2048 ? toneLUT[2048] : toneLUT[k];
}

float expNeg(float g) {
  int k = int(g * 64);
  return k >= 512 ? 0 : expLUT[k];
}

void fogTintAt(float cx, float cz) {
  float sx = 640 + (cx - 640) * 692.8f / (693 - cz);
  float dxs = (sx - sunSX) / (width * 0.5f);
  float t = glowAmt * expNeg(dxs * dxs * 2.2f) * 0.62f;
  fogTint[0] = lerp(fogCol[0], sunCol[0], t);
  fogTint[1] = lerp(fogCol[1], sunCol[1], t);
  fogTint[2] = lerp(fogCol[2], sunCol[2], t);
}

// Lit + fogged colour as a packed int. (nx,ny,nz) must be a unit normal, y is down.
int litColor(float nx, float ny, float nz, float sh,
             float R, float G, float B, float cx, float cy, float cz) {
  float lam = nx * lightDir[0] + ny * lightDir[1] + nz * lightDir[2];
  if (lam < 0) lam = 0;
  float direct = lightI * lam * sh;
  float hemi = 0.62f + 0.38f * (-ny);

  float k = 1.0f / 255.0f;
  float r = tone(R * k * (lightCol[0] * direct + ambCol[0] * hemi));
  float g = tone(G * k * (lightCol[1] * direct + ambCol[1] * hemi));
  float b = tone(B * k * (lightCol[2] * direct + ambCol[2] * hemi));

  float f = fogAt(cx, cy, cz);
  fogTintAt(cx, cz);
  return color(lerp(r * 255, fogTint[0], f),
               lerp(g * 255, fogTint[1], f),
               lerp(b * 255, fogTint[2], f));
}

void litFill(float nx, float ny, float nz, float sh,
             float R, float G, float B, float cx, float cy, float cz) {
  fill(litColor(nx, ny, nz, sh, R, G, B, cx, cy, cz));
}

// Fill for things that glow on their own (windows, lamps): only fog applies.
void emitFill(float R, float G, float B, float cx, float cy, float cz) {
  float f = fogAt(cx, cy, cz);
  fogTintAt(cx, cz);
  fill(lerp(R, fogTint[0], f), lerp(G, fogTint[1], f), lerp(B, fogTint[2], f));
}

// ============================================
// STARS, SKY, SUN, MOON
// ============================================

int NSTAR = 1100;
float[] stX = new float[NSTAR], stY = new float[NSTAR], stM = new float[NSTAR], stP = new float[NSTAR];
float meteorT = -1, meteorX, meteorY, meteorNext = 8;

void buildStars() {
  randomSeed(777);
  for (int i = 0; i < NSTAR; i++) {
    if (i < 700) {
      stX[i] = random(width);
      stY[i] = random(0, 400);
    } else {
      // milky way: dense diagonal band
      float t = random(1);
      stX[i] = lerp(-40, width + 40, t);
      stY[i] = lerp(360, 20, t) + randomGaussian() * 38;
    }
    stM[i] = pow(random(1), 3.2f);
    stP[i] = random(TWO_PI);
  }
}

void drawSky() {
  hint(DISABLE_DEPTH_TEST);
  noStroke();

  // gradient: zenith -> horizon
  int N = 32;
  beginShape(QUAD_STRIP);
  for (int i = 0; i <= N; i++) {
    float t = i / (float) N;
    float y = t * 470;
    float m = pow(t, 1.45f);
    fill(lerp(skyZen[0], skyHor[0], m), lerp(skyZen[1], skyHor[1], m), lerp(skyZen[2], skyHor[2], m));
    vertex(0, y);
    vertex(width, y);
  }
  endShape();
  fill(skyHor[0], skyHor[1], skyHor[2]);
  rect(0, 469, width, height);

  // stars
  if (starF > 0.01f) {
    strokeWeight(1.7f);
    beginShape(POINTS);
    for (int i = 0; i < NSTAR; i++) {
      float tw = 0.72f + 0.28f * sin(sceneTime * (1.5f + stM[i] * 2) + stP[i]);
      float hz = smooth01(430, 240, stY[i]);
      float a = starF * (0.22f + 0.78f * stM[i]) * tw * hz * 255;
      stroke(255, 248, 236, a);
      vertex(stX[i], stY[i]);
    }
    endShape();
    noStroke();
    // milky way haze
    blendMode(ADD);
    imageMode(CENTER);
    for (int k = 0; k < 7; k++) {
      float t = k / 6.0f;
      tint(110, 120, 190, 11 * starF);
      float sz = 360 + 90 * sin(k * 2.1f);
      image(glowImg, lerp(-20, width + 20, t), lerp(350, 40, t), sz, sz * 0.55f);
    }
    noTint();
    blendMode(BLEND);
    drawMeteor();
  }

  // sun glow, rays, disc
  if (sunVis > 0.01f) drawSun();
  if (moonElev > -0.1f) drawMoon();

  drawSkyClouds();
  hint(ENABLE_DEPTH_TEST);
}

void drawSun() {
  blendMode(ADD);
  imageMode(CENTER);

  float low = 0.55f + 0.9f * glowAmt;
  tint(sunCol[0], sunCol[1] * 0.92f, sunCol[2] * 0.8f, 78 * sunVis * low * (1 - overcast * 0.5f));
  image(glowImg, sunSX, sunSY, 1700, 1700);
  tint(255, sunCol[1], sunCol[2], 150 * sunVis * (1 - overcast * 0.4f));
  image(glowImg, sunSX, sunSY, 520, 520);
  tint(255, 244, 226, 255 * sunVis);
  image(glowImg, sunSX, sunSY, 150, 150);
  noTint();

  // god rays
  float rayStrength = glowAmt * sunVis * (1 - overcast);
  if (rayStrength > 0.03f) {
    noStroke();
    beginShape(TRIANGLES);
    for (int k = 0; k < 16; k++) {
      float ang = -PI * 0.95f + k * (PI * 0.95f / 15.0f) + sin(sceneTime * 0.06f + k) * 0.03f;
      float wdt = 0.028f + 0.02f * noise(k * 3.7f, sceneTime * 0.05f);
      float pulse = 0.35f + 0.65f * noise(k * 1.9f, sceneTime * 0.12f);
      float al = 12 * rayStrength * pulse;
      fill(sunCol[0], sunCol[1], sunCol[2], al);
      vertex(sunSX, sunSY);
      fill(sunCol[0], sunCol[1], sunCol[2], 0);
      vertex(sunSX + cos(ang - wdt) * 1500, sunSY + sin(ang - wdt) * 1500);
      vertex(sunSX + cos(ang + wdt) * 1500, sunSY + sin(ang + wdt) * 1500);
    }
    endShape();
  }
  blendMode(BLEND);

  // disc: a soft-edged sprite, not a hard circle
  tint(255, 247, 232, 255 * sunVis);
  image(discImg, sunSX, sunSY, 74, 74);
  noTint();
}

void drawMoon() {
  float vis = smooth01(-0.1f, 0.12f, moonElev) * (1 - overcast * 0.6f);
  blendMode(ADD);
  imageMode(CENTER);
  tint(150, 175, 230, 70 * vis);
  image(glowImg, moonSX, moonSY, 620, 620);
  tint(190, 205, 240, 110 * vis);
  image(glowImg, moonSX, moonSY, 220, 220);
  noTint();
  blendMode(BLEND);

  noStroke();
  fill(238, 240, 232, 255 * vis);
  ellipse(moonSX, moonSY, 46, 46);
  // maria
  fill(190, 196, 196, 120 * vis);
  ellipse(moonSX - 8, moonSY - 5, 14, 12);
  ellipse(moonSX + 6, moonSY + 4, 11, 9);
  ellipse(moonSX - 2, moonSY + 11, 8, 6);
  ellipse(moonSX + 10, moonSY - 9, 6, 6);
}

void drawMeteor() {
  if (meteorT < 0) {
    meteorNext -= 1.0f / 60.0f;
    if (meteorNext <= 0) {
      meteorT = 0;
      meteorX = random(width * 0.25f, width * 0.9f);
      meteorY = random(30, 180);
      meteorNext = random(9, 20);
    }
    return;
  }
  meteorT += 1.0f / 60.0f;
  float t = meteorT / 0.9f;
  if (t > 1) { meteorT = -1; return; }
  float hx = meteorX - t * 260, hy = meteorY + t * 120;
  float al = sin(PI * t) * 255 * starF;
  blendMode(ADD);
  strokeWeight(2);
  beginShape(LINES);
  stroke(255, 255, 255, al);
  vertex(hx, hy);
  stroke(255, 255, 255, 0);
  vertex(hx + 90, hy - 42);
  endShape();
  noStroke();
  blendMode(BLEND);
}
