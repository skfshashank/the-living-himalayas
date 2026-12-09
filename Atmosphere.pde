/*
  ATMOSPHERE
  Generated soft sprites (glow, clouds, vignette, grain), drifting cloud decks,
  valley mist, spindrift blowing off the summits, and falling snow.
*/

PImage glowImg, puffImg, discImg, vignetteImg, grainImg;
PImage[] cloudImg = new PImage[3];

class Cloud {
  float x, y, z, w, h, speed, alpha, phase;
  int kind;
  boolean sky, mist;
}

ArrayList<Cloud> clouds = new ArrayList<Cloud>();

// spindrift plumes
final int PP = 26;
float[] pfX = new float[NSUMMIT * PP], pfY = new float[NSUMMIT * PP], pfZ = new float[NSUMMIT * PP];
float[] pfVX = new float[NSUMMIT * PP], pfVY = new float[NSUMMIT * PP];
float[] pfAge = new float[NSUMMIT * PP], pfLife = new float[NSUMMIT * PP];

// snowfall
final int NFLAKE = 900;
float[] flX = new float[NFLAKE], flY = new float[NFLAKE], flZ = new float[NFLAKE], flS = new float[NFLAKE];

// ============================================
// SPRITES
// ============================================

PImage makeRadial(int n, float power) {
  PImage im = createImage(n, n, ARGB);
  im.loadPixels();
  for (int j = 0; j < n; j++) {
    for (int i = 0; i < n; i++) {
      float u = (i + 0.5f) / n * 2 - 1, v = (j + 0.5f) / n * 2 - 1;
      float r = sqrt(u * u + v * v);
      float a = r >= 1 ? 0 : pow(1 - r, power);
      im.pixels[j * n + i] = color(255, 255, 255, a * 255);
    }
  }
  im.updatePixels();
  return im;
}

PImage makeCloud(int w, int h, int k) {
  PImage im = createImage(w, h, ARGB);
  im.loadPixels();
  noiseSeed(900 + k * 37);
  noiseDetail(5, 0.5f);
  for (int j = 0; j < h; j++) {
    for (int i = 0; i < w; i++) {
      float u = (i + 0.5f) / w * 2 - 1, v = (j + 0.5f) / h * 2 - 1;
      float e = 1 - (u * u * 1.15f + v * v * 1.5f);
      if (v > 0) e -= v * 0.5f;
      float n = noise(i * 0.030f + k * 13.7f, j * 0.055f + k * 3.1f);
      float n2 = noise(i * 0.09f + 50, j * 0.14f + k);
      float d = n * 1.05f + n2 * 0.5f + e * 0.80f - 0.98f;
      float a = constrain(d * 2.8f, 0, 1);
      a = a * a * (3 - 2 * a);
      im.pixels[j * w + i] = color(255, 255, 255, a * 255);
    }
  }
  im.updatePixels();
  noiseDetail(5, 0.55f);
  return im;
}

void buildSprites() {
  glowImg = makeRadial(256, 2.4f);
  puffImg = makeRadial(64, 1.5f);
  discImg = makeRadial(128, 0.28f);
  for (int k = 0; k < 3; k++) cloudImg[k] = makeCloud(320, 150, k);

  // vignette
  int vw = 320, vh = 200;
  vignetteImg = createImage(vw, vh, ARGB);
  vignetteImg.loadPixels();
  for (int j = 0; j < vh; j++) {
    for (int i = 0; i < vw; i++) {
      float u = (i + 0.5f) / vw * 2 - 1, v = (j + 0.5f) / vh * 2 - 1;
      float r = sqrt(u * u * 0.85f + v * v) / 1.15f;
      float a = pow(constrain(r, 0, 1), 2.6f) * 0.62f;
      vignetteImg.pixels[j * vw + i] = color(5, 8, 16, a * 255);
    }
  }
  vignetteImg.updatePixels();

  // film grain
  int gw = width + 128, gh = height + 96;
  grainImg = createImage(gw, gh, ARGB);
  grainImg.loadPixels();
  randomSeed(31337);
  for (int p = 0; p < grainImg.pixels.length; p++) {
    float g = random(255);
    grainImg.pixels[p] = color(g, g, g, random(0, 15));
  }
  grainImg.updatePixels();
}

// ============================================
// SPAWN
// ============================================

void addCloud(boolean sky, float x, float y, float z, float w, float h, float alpha, float speed) {
  Cloud c = new Cloud();
  c.sky = sky; c.x = x; c.y = y; c.z = z; c.w = w; c.h = h;
  c.alpha = alpha; c.speed = speed; c.kind = int(random(3));
  c.phase = random(TWO_PI);
  clouds.add(c);
}

void spawnAtmosphere() {
  randomSeed(sceneSeed + 9001);
  clouds.clear();

  int highN = new int[] {4, 9, 6, 12}[weather];
  int midN  = new int[] {3, 9, 9, 13}[weather];
  int mistN = new int[] {5, 7, 20, 11}[weather];
  float dens = new float[] {0.8f, 1.0f, 1.0f, 1.15f}[weather];

  // high cloud deck, painted into the sky behind the mountains
  for (int i = 0; i < highN; i++) {
    float w = random(380, 760);
    addCloud(true, random(-200, width + 200), random(40, 240), 0, w, w * random(0.34f, 0.52f),
             random(0.22f, 0.58f) * dens, random(0.5f, 1.0f));
  }
  // mid cloud banks drifting between the ridges
  for (int i = 0; i < midN; i++) {
    float z = random(-560, 40);
    float w = random(300, 620);
    addCloud(false, random(-700, 1800), baseYat(z) - random(70, 300), z, w, w * random(0.26f, 0.40f),
             random(0.45f, 0.9f) * dens, random(0.5f, 1.1f));
  }
  // valley mist lying on the river
  for (int i = 0; i < mistN; i++) {
    float z = random(-420, 200);
    float w = random(520, 1050);
    addCloud(false, 0, baseYat(z) - random(4, 38), z, w, w * random(0.12f, 0.2f),
             random(0.28f, 0.6f) * (weather == 2 ? 1.25f : 1.0f), random(0.25f, 0.6f));
    clouds.get(clouds.size() - 1).mist = true;      // valley mist stays in the river corridor
  }

  clouds.sort((a, b) -> Float.compare(a.z, b.z));

  randomSeed(sceneSeed + 9100);
  for (int i = 0; i < NSUMMIT * PP; i++) {
    pfAge[i] = random(0, 4);
    pfLife[i] = random(2.5f, 5.0f);
    respawnPlume(i);
  }
  for (int i = 0; i < NFLAKE; i++) {
    flX[i] = random(-300, 1600);
    flY[i] = random(-100, 700);
    flZ[i] = random(-250, 520);
    flS[i] = random(0.5f, 1.0f);
  }
}

void respawnPlume(int i) {
  int s = i / PP;
  if (s >= nSummit) { pfAge[i] = 99; return; }
  pfX[i] = summitX[s] + random(-4, 4);
  pfY[i] = summitY[s] + random(-4, 2);
  pfZ[i] = summitZ[s] + random(-6, 6);
  pfVX[i] = windX * random(1.6f, 3.2f);
  pfVY[i] = random(-7, -1);
  pfAge[i] = 0;
  pfLife[i] = random(2.6f, 5.2f);
}

// ============================================
// UPDATE
// ============================================

void updateAtmosphere(float dt) {
  float wind = windX;
  for (Cloud c : clouds) {
    if (c.mist) {
      c.x = riverX(c.z) + sin(sceneTime * 0.045f * c.speed + c.phase) * 190 + sin(sceneTime * 0.11f + c.phase * 2) * 40;
      continue;
    }
    c.x += wind * c.speed * dt * (c.sky ? 0.9f : 1.6f);
    float lim = c.sky ? width + c.w : 1800 + c.w;
    float lo = c.sky ? -c.w : -700 - c.w;
    if (c.x > lim) c.x = lo;
    if (c.x < lo) c.x = lim;
  }

  for (int i = 0; i < NSUMMIT * PP; i++) {
    pfAge[i] += dt;
    if (pfAge[i] > pfLife[i]) respawnPlume(i);
    pfX[i] += pfVX[i] * dt;
    pfY[i] += pfVY[i] * dt;
    pfVY[i] += 1.5f * dt;
  }

  if (weather == 3) {
    for (int i = 0; i < NFLAKE; i++) {
      flY[i] += (48 + flS[i] * 62) * dt;
      flX[i] += (windX * 1.2f + sin(sceneTime * 0.9f + i) * 14) * dt;
      if (flY[i] > 700) { flY[i] = -120; flX[i] = random(-300, 1600); }
      if (flX[i] > 1600) flX[i] = -300;
      if (flX[i] < -300) flX[i] = 1600;
    }
  }
}

// ============================================
// DRAW
// ============================================

void cloudTints(float[] lit, float[] shade) {
  float cd = smooth01(-0.28f, 0.10f, sunElev);
  float B = 0.16f + 0.84f * cd;
  for (int c = 0; c < 3; c++) {
    float day = lerp(250, sunCol[c], 0.30f + 0.55f * glowAmt);
    float moon = new float[] {70, 86, 128}[c];
    lit[c] = lerp(moon, day, cd) * (0.62f + 0.5f * B);
    float sh = lerp(skyZen[c], skyHor[c], 0.55f) * 0.92f + 14;
    // clouds are underlit by a low sun: bases glow warm
    sh = lerp(sh, sunCol[c] * 0.82f, glowAmt * 0.6f * (1 - overcast));
    shade[c] = lerp(new float[] {26, 34, 58}[c], sh * 1.1f, cd);
  }
}

float[] cLit = new float[3], cShade = new float[3];

void drawCloudSprite(Cloud c, float fogF) {
  float fx = lerp(1, 0.93f, 0), shift = c.w * 0.05f;
  // shadow body
  tint(cShade[0], cShade[1], cShade[2], 255 * c.alpha * (1 - fogF * 0.35f));
  image(cloudImg[c.kind], c.x, c.y, c.w, c.h);
  // sunlit crown, offset toward the light
  float sd = sunSX > c.x ? 1 : -1;
  tint(cLit[0], cLit[1], cLit[2], 255 * c.alpha * 0.8f * (1 - fogF * 0.3f));
  image(cloudImg[c.kind], c.x + sd * shift, c.y - c.h * 0.10f, c.w * 0.92f, c.h * 0.78f);
}

void drawSkyClouds() {
  imageMode(CENTER);
  cloudTints(cLit, cShade);
  for (Cloud c : clouds) {
    if (!c.sky) continue;
    drawCloudSprite(c, 0);
  }
  noTint();
}

void drawMidClouds() {
  imageMode(CENTER);
  cloudTints(cLit, cShade);
  for (Cloud c : clouds) {
    if (c.sky) continue;
    float f = fogAt(c.x, c.y, c.z);
    pushMatrix();
    translate(0, 0, c.z);
    drawCloudSprite(c, f);
    popMatrix();
  }
  noTint();
}

void drawSpindrift() {
  if (weather == 2 || nSummit == 0) return;
  imageMode(CENTER);
  float B = 0.25f + 0.75f * dayF;
  for (int i = 0; i < nSummit * PP; i++) {
    float u = pfAge[i] / pfLife[i];
    if (u >= 1) continue;
    float a = sin(PI * u) * 64 * B * (weather == 3 ? 0.5f : 1);
    float s = 7 + pfAge[i] * 9;
    tint(lerp(235, sunCol[0], 0.3f * glowAmt + 0.15f) * B + 20, lerp(238, sunCol[1], 0.3f * glowAmt + 0.15f) * B + 22, 250 * B + 12, a);
    pushMatrix();
    translate(pfX[i], pfY[i], pfZ[i]);
    image(puffImg, 0, 0, s, s * 0.7f);
    popMatrix();
  }
  noTint();
}

void drawSnowfall() {
  if (weather != 3) return;
  float B = 0.45f + 0.55f * dayF;
  stroke(235 * B + 20, 240 * B + 22, 255 * B + 12, 200);
  for (int i = 0; i < NFLAKE; i++) {
    strokeWeight(map(flZ[i], -250, 520, 1.1f, 3.8f) * flS[i]);
    point(flX[i], flY[i], flZ[i]);
  }
  noStroke();
}
