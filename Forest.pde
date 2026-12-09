/*
  FOREST
  Stylised conifers planted in stands on the lower slopes. Each tree is two
  stacked, side-lit triangle pairs, so a forest reads as painted brushwork
  and stays cheap to draw. They sway in the wind and take fog, shadow and snow.
*/

final int MAX_TREES = 3400;
int nTrees = 0;
float[] trX = new float[MAX_TREES], trY = new float[MAX_TREES], trZ = new float[MAX_TREES], trH = new float[MAX_TREES];
float[] trR = new float[MAX_TREES], trG = new float[MAX_TREES], trB = new float[MAX_TREES], trP = new float[MAX_TREES];
int[] trT = new int[MAX_TREES];
int[] trCol = new int[MAX_TREES * 4];
boolean treeFresh = true;

void plantForest() {
  randomSeed(sceneSeed + 3001);
  nTrees = 0;

  int tries = 26000;
  for (int n = 0; n < tries && nTrees < MAX_TREES; n++) {

    float x = random(-200, 1480);
    float z = random(-640, 395);
    float g = groundY(x, z);
    float hab = baseYat(z) - g;
    if (hab > treeLineH || hab < -25) continue;

    if (z > RIVER_Z0) {
      float d = abs(x - riverX(z));
      if (d < riverHalfWidth(z) + 18) continue;
    }

    int t = triAt(x, z);
    float slope = 1.0f - abs(tny[t]);
    if (slope > 0.50f) continue;

    // keep a clearing around buildings
    if (hasGompa && dist(x, z, gompaX, gompaZ) < 84) continue;
    if (z > 150 && random(1) < 0.45f) continue;      // keep the foreground calmer
    if (nearHouse(x, z)) continue;

    float stand = noise(x * 0.010f + 200, z * 0.012f + 120);
    float thr = 0.66f - 0.26f * forestDensity;
    if (stand < thr) continue;

    float taper = pow(constrain(1 - hab / treeLineH, 0, 1), 0.6f);
    if (random(1) > taper * (0.55f + 0.45f * smooth01(thr, thr + 0.18f, stand))) continue;

    // snow already lies on bare ground above the pines
    if (weather != 3 && tR[t] > 214 && tG[t] > 214) continue;

    int i = nTrees++;
    trX[i] = x;
    trY[i] = g + 1.5f;
    trZ[i] = z;
    trH[i] = random(11, 21) * (0.75f + 0.45f * taper);
    trP[i] = random(TWO_PI);
    trT[i] = t;

    float alt = constrain(hab / treeLineH, 0, 1);
    float v = random(1);
    trR[i] = lerp(lerp(30, 44, v), 30, alt);
    trG[i] = lerp(lerp(66, 84, v), 58, alt);
    trB[i] = lerp(lerp(46, 56, v), 52, alt);
    // a few golden larches for colour accent
    if (random(1) < 0.07f) { trR[i] = 176; trG[i] = 128; trB[i] = 44; }
  }
  treeFresh = true;
}

// Each tree: two stacked layers, each split into a lit and a shaded half.
// Colours are refreshed for half the trees per frame; geometry every frame.
void drawTrees() {
  if (nTrees == 0) return;

  float snow = weather == 3 ? 0.55f : 0;
  int stride = treeFresh ? 1 : 2;
  int start = treeFresh ? 0 : (frameCount & 1);
  treeFresh = false;

  for (int i = start; i < nTrees; i += stride) {
    float x = trX[i], y = trY[i], z = trZ[i], h = trH[i];
    float sh = tShade[trT[i]];
    float r = trR[i], g = trG[i], b = trB[i];
    float cy = y - h * 0.5f;
    float ur = lerp(r, 235, snow) * 1.05f, ug = lerp(g, 240, snow) * 1.05f, ub = lerp(b, 248, snow) * 1.05f;
    trCol[i * 4]     = litColor(-0.70f, -0.22f, 0.68f, sh, r * 0.82f, g * 0.82f, b * 0.82f, x, cy, z);
    trCol[i * 4 + 1] = litColor(0.70f, -0.22f, 0.68f, sh, r * 0.82f, g * 0.82f, b * 0.82f, x, cy, z);
    trCol[i * 4 + 2] = litColor(-0.70f, -0.22f, 0.68f, sh, ur, ug, ub, x, cy, z);
    trCol[i * 4 + 3] = litColor(0.70f, -0.22f, 0.68f, sh, ur, ug, ub, x, cy, z);
  }

  noStroke();
  beginShape(TRIANGLES);
  for (int i = 0; i < nTrees; i++) {
    float x = trX[i], y = trY[i], z = trZ[i], h = trH[i];
    float sway = sin(sceneTime * 1.25f + trP[i]) * 0.045f * h * (0.4f + abs(windX) / 20.0f);
    float hw1 = h * 0.31f, ax1 = x + sway * 0.5f, ay1 = y - h * 0.64f;
    float hw2 = h * 0.22f, ax2 = x + sway, ay2 = y - h, by2 = y - h * 0.36f;

    fill(trCol[i * 4]);
    vertex(x - hw1, y, z); vertex(x, y, z); vertex(ax1, ay1, z);
    fill(trCol[i * 4 + 1]);
    vertex(x, y, z); vertex(x + hw1, y, z); vertex(ax1, ay1, z);
    fill(trCol[i * 4 + 2]);
    vertex(x - hw2, by2, z + 0.5f); vertex(x, by2, z + 0.5f); vertex(ax2, ay2, z + 0.5f);
    fill(trCol[i * 4 + 3]);
    vertex(x, by2, z + 0.5f); vertex(x + hw2, by2, z + 0.5f); vertex(ax2, ay2, z + 0.5f);
  }
  endShape();
}
