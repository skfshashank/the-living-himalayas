/*
  WILDLIFE
  Griffon vultures riding thermals in lazy circles over the valley. They bank
  (wings narrow as they turn edge-on), flap rarely, and settle at dusk.
*/

final int NBIRD = 6;
float[] bdCX = new float[NBIRD], bdCY = new float[NBIRD], bdCZ = new float[NBIRD];
float[] bdR = new float[NBIRD], bdAng = new float[NBIRD], bdSpd = new float[NBIRD];
float[] bdSize = new float[NBIRD], bdPh = new float[NBIRD];
float[] bdX = new float[NBIRD], bdY = new float[NBIRD], bdZ = new float[NBIRD];

void spawnWildlife() {
  randomSeed(sceneSeed + 5001);
  for (int i = 0; i < NBIRD; i++) {
    bdCZ[i] = i == 0 ? 120 : random(-330, 60);
    bdCX[i] = i == 0 ? width * (focalX < width / 2.0f ? 0.62f : 0.38f) : random(150, 1150);
    bdCY[i] = baseYat(bdCZ[i]) - random(150, 320) - (i == 0 ? 60 : 0);
    bdR[i] = random(60, 150);
    bdAng[i] = random(TWO_PI);
    bdSpd[i] = random(0.16f, 0.30f) * (random(1) < 0.5f ? -1 : 1);
    bdSize[i] = i == 0 ? 15 : random(6, 11);
    bdPh[i] = random(TWO_PI);
  }
}

void updateWildlife(float dt) {
  for (int i = 0; i < NBIRD; i++) {
    bdAng[i] += bdSpd[i] * dt;
    bdX[i] = bdCX[i] + cos(bdAng[i]) * bdR[i] * 1.5f;
    bdY[i] = bdCY[i] + sin(bdAng[i] * 0.7f + bdPh[i]) * 14 + sin(sceneTime * 0.5f + bdPh[i]) * 4;
    bdZ[i] = bdCZ[i] + sin(bdAng[i]) * bdR[i] * 0.5f;
  }
}

void drawBirds() {
  float vis = smooth01(-0.02f, 0.16f, sunElev);
  if (vis < 0.03f) return;

  noFill();
  strokeCap(ROUND);
  strokeJoin(ROUND);

  for (int i = 0; i < NBIRD; i++) {
    float x = bdX[i], y = bdY[i], z = bdZ[i];
    float s = bdSize[i];

    float turn = abs(sin(bdAng[i]));                 // wings foreshorten when flying across / toward us
    float span = s * (0.55f + 0.45f * turn);
    float flap = sin(sceneTime * 1.6f + bdPh[i]);
    float glide = 0.18f * sin(sceneTime * 0.6f + bdPh[i] * 2);
    float tip = s * (0.10f + 0.22f * max(0, flap) * (0.4f + 0.6f * smooth01(0.7f, 1, sin(sceneTime * 0.21f + bdPh[i]))) + glide);

    float f = fogAt(x, y, z);
    fogTintAt(x, z);
    float a = vis * 255 * (1 - f * 0.55f);
    stroke(lerp(26, fogTint[0], f), lerp(26, fogTint[1], f), lerp(32, fogTint[2], f), a);
    strokeWeight(max(1.2f, s * 0.22f));

    beginShape();
    vertex(x - span, y + tip, z);
    vertex(x - span * 0.5f, y - s * 0.20f, z);
    vertex(x, y, z);
    vertex(x + span * 0.5f, y - s * 0.20f, z);
    vertex(x + span, y + tip, z);
    endShape();

    // fingered wing tips
    strokeWeight(max(0.8f, s * 0.12f));
    line(x - span, y + tip, z, x - span * 1.12f, y + tip + s * 0.10f, z);
    line(x + span, y + tip, z, x + span * 1.12f, y + tip + s * 0.10f, z);
  }
  noStroke();
}
