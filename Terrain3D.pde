/*
  TERRAIN
  Rugged flat-shaded Himalayan terrain with a focal summit, a meandering river,
  geological strata, snow line and weather-dependent snow cover.

  Geometry and material colours are baked once per landscape. Each frame only
  does cheap lighting, soft shadows (rolling update) and fog.
*/

final int   MESH_STEP_X = 12;
final int   MESH_STEP_Z = 14;
final float MESH_X_START = -360;
final float MESH_Z_START = -650;
final float MESH_Z_END   = 400;
final float RIVER_Z0     = -330;

int terrainCols, terrainRows, triCount;
float[][] terrainY;

float[] peakX, peakZ, peakHeight, peakWidthX, peakWidthZ;
float[] ridgeBandZ = {-480, -180, 110};

// baked per triangle
float[] tnx, tny, tnz, tcx, tcy, tcz, tR, tG, tB, tShade;

// per-seed parameters
float heightScale = 1, snowBase = 230, snowLine = 230;
float treeLineH = 150, forestDensity = 0.8f;
float riverBase = 640, riverPh1 = 0, riverPh2 = 0, riverAmp = 60;
float focalX = 400;
int focalPeak = -1;

float[] summitX = new float[NSUMMIT], summitY = new float[NSUMMIT], summitZ = new float[NSUMMIT];
int nSummit = 0;

int shadowCursor = 0;
int[] tCol;

// ============================================
// HELPERS
// ============================================

float baseYat(float z) {
  return map(z, -650, 340, 455, 590);
}

float riverX(float z) {
  return riverBase + sin(z * 0.0105f + riverPh1) * riverAmp + sin(z * 0.026f + riverPh2) * 24;
}

float riverHalfWidth(float z) {
  float t = constrain((z - RIVER_Z0) / (MESH_Z_END - RIVER_Z0), 0, 1);
  return lerp(7, 44, pow(t, 0.85f));
}

float groundY(float x, float z) {
  float fx = constrain((x - MESH_X_START) / MESH_STEP_X, 0, terrainCols - 1.001f);
  float fz = constrain((z - MESH_Z_START) / MESH_STEP_Z, 0, terrainRows - 1.001f);
  int ix = int(fx), iz = int(fz);
  float ux = fx - ix, uz = fz - iz;
  float a = lerp(terrainY[iz][ix], terrainY[iz][ix + 1], ux);
  float b = lerp(terrainY[iz + 1][ix], terrainY[iz + 1][ix + 1], ux);
  return lerp(a, b, uz);
}

int triAt(float x, float z) {
  int ix = constrain(int((x - MESH_X_START) / MESH_STEP_X), 0, terrainCols - 2);
  int iz = constrain(int((z - MESH_Z_START) / MESH_STEP_Z), 0, terrainRows - 2);
  return (iz * (terrainCols - 1) + ix) * 2;
}

float shadeAt(float x, float z) {
  return tShade[triAt(x, z)];
}

// ============================================
// 1. GENERATE MOUNTAIN STRUCTURE
// ============================================

void generate3DTerrain() {

  noiseSeed(sceneSeed);
  randomSeed(sceneSeed + 7001);

  heightScale = random(0.90f, 1.12f);
  snowBase = random(222, 262);
  treeLineH = random(120, 175);
  forestDensity = random(0.55f, 1.0f);
  riverBase = random(520, 770);
  riverPh1 = random(TWO_PI);
  riverPh2 = random(TWO_PI);
  riverAmp = random(36, 66);
  focalX = width * (random(1) < 0.5f ? random(0.30f, 0.38f) : random(0.62f, 0.70f));

  terrainCols = ceil((width + 720.0f) / MESH_STEP_X) + 1;
  terrainRows = ceil((MESH_Z_END - MESH_Z_START) / MESH_STEP_Z) + 1;
  terrainY = new float[terrainRows][terrainCols];

  int peakCount = 21;
  peakX = new float[peakCount];
  peakZ = new float[peakCount];
  peakHeight = new float[peakCount];
  peakWidthX = new float[peakCount];
  peakWidthZ = new float[peakCount];

  randomSeed(sceneSeed + 7002);

  for (int i = 0; i < peakCount; i++) {
    int band = i % 3;
    int position = i / 3;
    float t = position / 6.0f;

    float baseX = lerp(-180, width + 180, t);
    peakX[i] = baseX + random(-70, 70);
    peakZ[i] = ridgeBandZ[band] + random(-40, 40);

    if (band == 0) {
      peakHeight[i] = random(300, 400);          // distant summits
    } else if (band == 1) {
      peakHeight[i] = random(230, 330);          // middle range
    } else {
      peakHeight[i] = random(95, 185);           // foreground ridges, kept low
    }

    peakWidthX[i] = random(112, 180);
    peakWidthZ[i] = random(140, 210);
  }

  // The focal summit: tallest, slightly narrower pyramid on a third of the frame.
  float bestD = 1e9f;
  focalPeak = 0;
  for (int i = 0; i < peakCount; i += 3) {
    float d = abs(peakX[i] - focalX);
    if (d < bestD) { bestD = d; focalPeak = i; }
  }
  peakX[focalPeak] = focalX;
  peakHeight[focalPeak] = 455 * heightScale;
  peakWidthX[focalPeak] = 105;
  peakWidthZ[focalPeak] = 165;
  peakZ[focalPeak] = -500;

  for (int iz = 0; iz < terrainRows; iz++) {
    float z = MESH_Z_START + iz * MESH_STEP_Z;
    for (int ix = 0; ix < terrainCols; ix++) {
      float x = MESH_X_START + ix * MESH_STEP_X;
      terrainY[iz][ix] = calculateTerrainHeight(x, z);
    }
  }

  findSummits();
}

float calculateTerrainHeight(float x, float z) {

  float baseY = baseYat(z);

  float broadNoise = noise(
    (x + sceneSeed * 0.11f) * 0.0025f,
    (z - sceneSeed * 0.13f) * 0.0025f
  );
  float fineNoise = noise(
    (x + sceneSeed) * 0.018f,
    (z - sceneSeed) * 0.018f
  );

  float elevation = 0;
  float mountainMask = 0;

  for (int i = 0; i < peakX.length; i++) {
    float dx = abs(x - peakX[i]) / peakWidthX[i];
    float dz = abs(z - peakZ[i]) / peakWidthZ[i];
    float distance = max(dx, dz * 0.82f) + min(dx, dz * 0.82f) * 0.22f;
    float profile = max(0, 1.0f - distance);
    if (profile <= 0) continue;

    float crestNoise = 0.82f + noise(x * 0.012f + i * 7, z * 0.015f + i * 3) * 0.30f;
    float fractureNoise = (noise(x * 0.028f + i * 13, z * 0.035f) - 0.5f) * 0.18f;

    elevation += peakHeight[i] * profile * (crestNoise + fractureNoise);
    mountainMask = max(mountainMask, profile);
  }

  for (int band = 0; band < 3; band++) {
    float ridgeDistance = abs(z - ridgeBandZ[band]) / 210.0f;
    float ridgeProfile = max(0, 1.0f - ridgeDistance);
    if (ridgeProfile <= 0) continue;
    float ridgeVariation = 0.65f + noise(x * 0.005f + band * 17, z * 0.009f + band * 8) * 0.55f;
    elevation += ridgeProfile * (band == 2 ? 26 : 47) * ridgeVariation;
    mountainMask = max(mountainMask, ridgeProfile * 0.65f);
  }

  float geologicalNoise = (fineNoise - 0.5f) * 23;
  float fractureNoise2 = (noise(x * 0.032f, z * 0.038f) - 0.5f) * 42 * mountainMask;
  float ridgeNoise = (noise(x * 0.014f, z * 0.022f) - 0.5f) * 30 * mountainMask;

  float y = baseY - elevation * heightScale + geologicalNoise + fractureNoise2 + ridgeNoise - broadNoise * 15;

  // carve the river valley
  if (z > RIVER_Z0) {
    float rx = riverX(z);
    float w = riverHalfWidth(z);
    float d = abs(x - rx);
    float bank = 64 + (z - RIVER_Z0) * 0.05f;
    float t = constrain((d - w) / bank, 0, 1);
    t = pow(t, 0.62f);
    t = t * t * (3 - 2 * t);
    float floorY = baseY + 6;
    float s = constrain((z - RIVER_Z0) / 130.0f, 0, 1);
    y = lerp(y, lerp(floorY, y, t), s);
  }
  return y;
}

void findSummits() {
  nSummit = 0;
  float[] ys = new float[peakX.length];
  for (int i = 0; i < peakX.length; i++) {
    float best = 1e9f, bx = peakX[i], bz = peakZ[i];
    for (int dz = -3; dz <= 3; dz++) {
      for (int dx = -3; dx <= 3; dx++) {
        float x = peakX[i] + dx * MESH_STEP_X;
        float z = peakZ[i] + dz * MESH_STEP_Z;
        if (x < MESH_X_START || x > width + 300 || z < MESH_Z_START || z > MESH_Z_END) continue;
        float y = groundY(x, z);
        if (y < best) { best = y; bx = x; bz = z; }
      }
    }
    ys[i] = best;
    // only the far and middle bands carry snow plumes
    if (i % 3 == 2) ys[i] = 1e9f;
  }
  for (int k = 0; k < NSUMMIT; k++) {
    int bi = -1; float by = 1e9f;
    for (int i = 0; i < ys.length; i++) if (ys[i] < by) { by = ys[i]; bi = i; }
    if (bi < 0 || by > 1e8f) break;
    summitX[k] = peakX[bi];
    summitZ[k] = peakZ[bi];
    summitY[k] = by;
    nSummit++;
    ys[bi] = 1e9f;
  }
}

// ============================================
// 2. BAKE FACETS: normals, centroids, material colours
// ============================================

void bakeTerrain() {

  snowLine = snowBase + (weather == 3 ? 80 : 0);

  int cells = (terrainRows - 1) * (terrainCols - 1);
  triCount = cells * 2;
  if (tnx == null || tnx.length != triCount) {
    tnx = new float[triCount]; tny = new float[triCount]; tnz = new float[triCount];
    tcx = new float[triCount]; tcy = new float[triCount]; tcz = new float[triCount];
    tR = new float[triCount]; tG = new float[triCount]; tB = new float[triCount];
    tShade = new float[triCount];
    tCol = new int[triCount];
  }

  randomSeed(sceneSeed + 555);

  int t = 0;
  for (int iz = 0; iz < terrainRows - 1; iz++) {
    for (int ix = 0; ix < terrainCols - 1; ix++) {
      bakeTri(t++, ix, iz, ix + 1, iz, ix, iz + 1);
      bakeTri(t++, ix + 1, iz, ix + 1, iz + 1, ix, iz + 1);
    }
  }
  terrainFresh = true;
}

void bakeTri(int t, int ax, int az, int bx, int bz, int cx, int cz) {

  float x1 = MESH_X_START + ax * MESH_STEP_X, y1 = terrainY[az][ax], z1 = MESH_Z_START + az * MESH_STEP_Z;
  float x2 = MESH_X_START + bx * MESH_STEP_X, y2 = terrainY[bz][bx], z2 = MESH_Z_START + bz * MESH_STEP_Z;
  float x3 = MESH_X_START + cx * MESH_STEP_X, y3 = terrainY[cz][cx], z3 = MESH_Z_START + cz * MESH_STEP_Z;

  float ux = x2 - x1, uy = y2 - y1, uz = z2 - z1;
  float vx = x3 - x1, vy = y3 - y1, vz = z3 - z1;

  float nx = uy * vz - uz * vy;
  float ny = uz * vx - ux * vz;
  float nz = ux * vy - uy * vx;
  if (ny > 0) { nx = -nx; ny = -ny; nz = -nz; }

  float len = max(0.001f, sqrt(nx * nx + ny * ny + nz * nz));
  nx /= len; ny /= len; nz /= len;

  tnx[t] = nx; tny[t] = ny; tnz[t] = nz;
  tcx[t] = (x1 + x2 + x3) / 3.0f;
  tcy[t] = (y1 + y2 + y3) / 3.0f;
  tcz[t] = (z1 + z2 + z3) / 3.0f;
  tShade[t] = 1;

  float slope = 1.0f - abs(ny);
  terrainAlbedo(t, tcx[t], tcy[t], tcz[t], slope);
}

// Painterly material: strata-banded rock, ochre meadow, dark pine slopes,
// wind-sheltered snow that sheds from steep faces.
void terrainAlbedo(int t, float x, float y, float z, float slope) {

  float geo = noise(x * 0.045f, z * 0.047f);
  float strata = sin(y * 0.17f + noise(x * 0.01f, z * 0.01f) * 7.0f) * 0.5f + 0.5f;

  // rock: cool slate to warm sandstone
  float rr = lerp(66, 156, geo), rg = lerp(68, 138, geo), rb = lerp(76, 116, geo);
  float band = 0.88f + 0.22f * strata * (0.45f + slope);
  rr *= band; rg *= band; rb *= band;
  if (slope > 0.38f) {
    float cliff = constrain((slope - 0.38f) * 0.9f, 0, 0.5f);
    rr = lerp(rr, 46, cliff); rg = lerp(rg, 48, cliff); rb = lerp(rb, 56, cliff);
  }

  // vegetation: golden meadow, olive grass, deep pine
  float hab = baseYat(z) - y;
  float n1 = noise(x * 0.012f + 91, z * 0.014f + 17);
  float n2 = noise(x * 0.03f + 5, z * 0.03f + 77);
  float mr = lerp(150, 98, n1), mg = lerp(124, 108, n1), mb = lerp(72, 58, n1);   // ochre -> olive
  float pine = constrain((n2 - 0.38f) * 2.8f, 0, 1) * 0.85f;
  mr = lerp(mr, 30, pine); mg = lerp(mg, 56, pine); mb = lerp(mb, 44, pine);

  float lowF = smooth01(155, 45, hab);
  lowF *= 1 - constrain((slope - 0.46f) * 2.6f, 0, 1);
  float r = lerp(rr, mr, lowF), g = lerp(rg, mg, lowF), b = lerp(rb, mb, lowF);

  // snow
  float snowN = noise(x * 0.018f + 31, z * 0.024f + 67);
  float alt = snowLine - y;
  float cover = alt / 48.0f + (snowN - 0.5f) * 1.15f;
  cover *= 1 - constrain((slope - 0.60f) * 2.6f, 0, 0.8f);   // only the very steepest faces shed snow
  cover = smooth01(0.18f, 0.45f, cover);
  if (weather == 3) {
    // fresh snowfall blankets gentle ground down to the valley
    float blanket = (1 - constrain((slope - 0.35f) * 2.2f, 0, 1)) * 0.78f;
    cover = max(cover, blanket * smooth01(0.1f, 0.45f, snowN + 0.2f));
  }
  float sr = 246 - 6 * (1 - snowN), sg = 247 - 4 * (1 - snowN), sb = 250;
  r = lerp(r, sr, cover); g = lerp(g, sg, cover); b = lerp(b, sb, cover);

  // per-facet jitter keeps the low-poly look hand-made
  float j = 0.93f + random(0.14f);
  tR[t] = r * j; tG[t] = g * j; tB[t] = b * j;
}

// ============================================
// 3. SOFT SHADOWS (rolling update)
// ============================================

void updateShadows(boolean all, boolean snap) {
  if (tShade == null) return;

  if (lightI < 0.02f) {
    for (int t = 0; t < triCount; t++) tShade[t] = 1;
    return;
  }

  float hx = lightDir[0], hz = lightDir[2], up = -lightDir[1];
  float hl = max(0.001f, sqrt(hx * hx + hz * hz));
  float ux = hx / hl, uz = hz / hl;
  float rise = up / hl;
  int STEP = 16, N = 30;

  int start = all ? 0 : shadowCursor;
  int stride = all ? 1 : 5;

  for (int t = start; t < triCount; t += stride) {
    float cx = tcx[t], cz = tcz[t];
    float hc = -tcy[t] + 1.5f;
    float s = 1;
    for (int k = 1; k <= N; k++) {
      float d = k * STEP;
      float px = cx + ux * d, pz = cz + uz * d;
      int ix = int((px - MESH_X_START) / MESH_STEP_X + 0.5f);
      int iz = int((pz - MESH_Z_START) / MESH_STEP_Z + 0.5f);
      if (ix < 0 || ix >= terrainCols || iz < 0 || iz >= terrainRows) break;
      float occl = -terrainY[iz][ix] - (hc + rise * d);
      if (occl > 0) {
        s = min(s, 1 - constrain(occl / (d * 0.10f + 5), 0, 1));
        if (s <= 0.02f) break;
      }
    }
    tShade[t] = snap ? s : lerp(tShade[t], s, 0.5f);
  }

  if (!all) shadowCursor = (shadowCursor + 1) % 5;
}

// ============================================
// 4. RENDER
// ============================================

// Lighting is the expensive part, so triangle colours are refreshed on alternate
// frames (30 Hz is plenty for a slow sun). Geometry is submitted every frame.
boolean terrainFresh = true;

void draw3DTerrain() {

  int stride = terrainFresh ? 1 : 2;
  int start = terrainFresh ? 0 : (frameCount & 1);
  terrainFresh = false;
  for (int t = start; t < triCount; t += stride) {
    tCol[t] = litColor(tnx[t], tny[t], tnz[t], tShade[t], tR[t], tG[t], tB[t], tcx[t], tcy[t], tcz[t]);
  }

  noStroke();
  beginShape(TRIANGLES);
  int cells = terrainCols - 1;
  for (int iz = 0; iz < terrainRows - 1; iz++) {
    float z0 = MESH_Z_START + iz * MESH_STEP_Z, z1 = z0 + MESH_STEP_Z;
    for (int ix = 0; ix < cells; ix++) {
      float x0 = MESH_X_START + ix * MESH_STEP_X, x1 = x0 + MESH_STEP_X;
      float y00 = terrainY[iz][ix], y10 = terrainY[iz][ix + 1];
      float y01 = terrainY[iz + 1][ix], y11 = terrainY[iz + 1][ix + 1];
      int t = (iz * cells + ix) * 2;

      fill(tCol[t]);
      vertex(x0, y00, z0); vertex(x1, y10, z0); vertex(x0, y01, z1);
      fill(tCol[t + 1]);
      vertex(x1, y10, z0); vertex(x1, y11, z1); vertex(x0, y01, z1);
    }
  }
  endShape();
}

// ============================================
// 5. RIVER
// ============================================

void drawWater() {

  noStroke();
  int M = 8;
  beginShape(TRIANGLES);

  int iz0 = max(0, int((RIVER_Z0 - MESH_Z_START) / MESH_STEP_Z));

  for (int iz = iz0; iz < terrainRows - 1; iz++) {
    float za = MESH_Z_START + iz * MESH_STEP_Z;
    float zb = za + MESH_STEP_Z;
    for (int m = 0; m < M; m++) {
      float ua = lerp(-1, 1, m / (float) M), ub = lerp(-1, 1, (m + 1) / (float) M);
      float xa0 = riverX(za) + ua * (riverHalfWidth(za) + 5), xb0 = riverX(za) + ub * (riverHalfWidth(za) + 5);
      float xa1 = riverX(zb) + ua * (riverHalfWidth(zb) + 5), xb1 = riverX(zb) + ub * (riverHalfWidth(zb) + 5);
      float ya = baseYat(za) + 3.2f, yb = baseYat(zb) + 3.2f;

      waterFill(xa0, ya, za, ua);
      vertex(xa0, ya, za);
      waterFill(xb0, ya, za, ub);
      vertex(xb0, ya, za);
      waterFill(xa1, yb, zb, ua);
      vertex(xa1, yb, zb);

      waterFill(xb0, ya, za, ub);
      vertex(xb0, ya, za);
      waterFill(xb1, yb, zb, ub);
      vertex(xb1, yb, zb);
      waterFill(xa1, yb, zb, ua);
      vertex(xa1, yb, zb);
    }
  }
  endShape();
}

// Mirror of the sky, darkened toward the banks, with a moving sun glitter.
void waterFill(float x, float y, float z, float u) {

  float near = constrain((z - RIVER_Z0) / (MESH_Z_END - RIVER_Z0), 0, 1);
  float fres = lerp(0.88f, 0.52f, near);

  float skyR = lerp(skyZen[0], skyHor[0], 0.72f);
  float skyG = lerp(skyZen[1], skyHor[1], 0.72f);
  float skyB = lerp(skyZen[2], skyHor[2], 0.72f);

  float deepR = 22, deepG = 58, deepB = 74;
  float lit = dayF * 0.9f + 0.18f;

  float rip = noise(x * 0.06f, z * 0.30f - sceneTime * 0.55f, sceneTime * 0.12f);
  float flow = noise(x * 0.02f + 40, z * 0.09f - sceneTime * 0.9f);

  float edge = pow(abs(u), 2.2f);
  float r = lerp(deepR * lit, skyR, fres * (0.78f + 0.4f * (rip - 0.5f)));
  float g = lerp(deepG * lit, skyG, fres * (0.78f + 0.4f * (rip - 0.5f)));
  float b = lerp(deepB * lit, skyB, fres * (0.78f + 0.4f * (rip - 0.5f)));

  // bank reflection: dark rock and pine
  r = lerp(r, 26, edge * 0.55f);
  g = lerp(g, 36, edge * 0.55f);
  b = lerp(b, 40, edge * 0.55f);

  // glitter streaks in the sun's path, or the moon's path at night
  float gx = (sunElev > -0.04f) ? sunSX : moonSX;
  float gl = (sunElev > -0.04f) ? sunVis * (1 - overcast * 0.6f) : moonVis();
  float sx = 640 + (x - 640) * 692.8f / (693 - z);
  float path = exp(-sq((sx - gx) / (170 + near * 120)));
  float spark = pow(constrain((rip - 0.52f) * 3.0f, 0, 1), 2) * path * gl;
  float lr = (sunElev > -0.04f) ? sunCol[0] : 190, lg = (sunElev > -0.04f) ? sunCol[1] : 205, lb = (sunElev > -0.04f) ? sunCol[2] : 240;
  r += lr * spark * 0.9f + (flow - 0.5f) * 8;
  g += lg * spark * 0.9f + (flow - 0.5f) * 8;
  b += lb * spark * 0.9f + (flow - 0.5f) * 8;

  float f = fogAt(x, y, z);
  fogTintAt(x, z);
  fill(constrain(lerp(r, fogTint[0], f), 0, 255),
       constrain(lerp(g, fogTint[1], f), 0, 255),
       constrain(lerp(b, fogTint[2], f), 0, 255));
}

float moonVis() {
  return smooth01(-0.1f, 0.12f, moonElev) * (1 - overcast * 0.6f) * 0.6f;
}
