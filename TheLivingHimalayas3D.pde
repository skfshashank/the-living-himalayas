/*
  THE LIVING HIMALAYAS
  A generative, animated Himalayan landscape. Processing 4 / Java mode / P3D.

  Creative direction (the "natural language prompt"):
    A cinematic, painterly Himalayan landscape that feels like a scene from a
    travel film. A landscape generator, not a painting: every seed grows a new
    mountain range, forest, river, monastery, village and weather system,
    while the art style stays constant. One day passes in about 100 seconds.

  Controls
    N / click   new landscape            W   cycle weather
    SPACE       pause / resume time      LEFT / RIGHT   scrub time
    UP / DOWN   time speed               1 2 3 4   dawn / day / sunset / night
    C           camera drift on / off    L   letterbox on / off
    H           hide interface           ?   show / hide help
    S           save PNG to exports/     R   record frames to frames/

  Files
    TheLivingHimalayas3D  main loop, scenes, input
    Terrain3D             mountains, river, painterly rock + snow materials
    Sky                   time of day, sky, sun, moon, stars, god rays
    Atmosphere            clouds, mist, spindrift, snowfall
    Forest                conifer stands
    Structures            monastery, village, prayer flags, stones
    Wildlife              soaring birds
    PostFX                vignette, film grain, letterbox, title cards
*/

final int NSUMMIT = 6;             // summits that shed snow plumes

int   sceneSeed = 81427;
int   weather = 0;                 // 0 clear, 1 clouds, 2 mist, 3 snowfall
String[] WEATHER_NAMES = {"Clear", "Clouds", "Mist", "Snowfall"};

float tod = 6.2;                    // time of day in hours, 0..24
float timeSpeed = 0.24;             // in-scene hours per real second
boolean paused = false;

float sceneTime = 0;                // seconds since launch
float sceneAge = 0;                 // seconds since this landscape was generated
String sceneName = "";

boolean showHud = true;
boolean showHelp = false;
boolean letterbox = false;
boolean autoCam = true;
boolean recording = false;
int     recFrame = 0;

// Seeds that look good. N walks through these first, then goes random.
final int[] CURATED = {81427, 30303, 17171, 72727, 61616, 41414, 28282, 74747};
int curIdx = 0;

float camMX = 0, camMY = 0;         // smoothed mouse parallax
float eyeX, eyeY, eyeZ;
int   lastMs = 0;

// dissolve between landscapes: fade out, generate on the black frame, fade in
float fadeA = 0;
int pendingSeed = -1;
int pendingWeather = -2;

// scripted reel (used to render the demo video):
// HIMALAYAS_REEL="seed:weather:hour:speed:seconds;..."  HIMALAYAS_OUT=/dir
String[] reel = null;
String reelOut = "frames";
int reelSeg = 0, reelFrame = 0;

// headless / gallery mode: HIMALAYAS_SHOT="seed:weather:hour:/path/out.png;..."
String[] shots = null;
int shotIdx = 0;
int shotWait = 0;

void settings() {
  size(1280, 800, P3D);
  // HIMALAYAS_DPI=1 renders at 1x if a laptop GPU struggles at retina resolution
  String dpi = System.getenv("HIMALAYAS_DPI");
  pixelDensity(dpi != null ? int(dpi) : displayDensity());
  smooth(4);
}

void setup() {
  frameRate(60);
  surface.setTitle("The Living Himalayas");
  noiseDetail(5, 0.55f);

  buildLUTs();
  buildFonts();
  buildSprites();
  buildStars();

  String reelEnv = System.getenv("HIMALAYAS_REEL");
  String env = System.getenv("HIMALAYAS_SHOT");
  if (reelEnv != null && reelEnv.length() > 0) {
    reel = split(reelEnv, ';');
    String o = System.getenv("HIMALAYAS_OUT");
    if (o != null) reelOut = o;
    startReelSegment(0);
  } else if (env != null && env.length() > 0) {
    shots = split(env, ';');
    applyShot(shots[0]);
  } else {
    newScene(sceneSeed, -1, false);
  }
  lastMs = millis();
}

void draw() {
  float dt = frameStep();
  sceneTime += dt;
  sceneAge += dt;

  if (reel == null) {
    if (pendingSeed >= 0 || pendingWeather > -2) {
      fadeA = min(1, fadeA + dt / 0.30f);
      if (fadeA >= 1) {
        if (pendingSeed >= 0) newScene(pendingSeed, -1, true);
        else setWeather(pendingWeather);
        pendingSeed = -1;
        pendingWeather = -2;
      }
    } else if (fadeA > 0) {
      fadeA = max(0, fadeA - dt / 0.9f);
    }
  }

  if (!paused) tod = (tod + timeSpeed * dt) % 24.0f;

  updateSky();
  updateShadows(false, false);
  updateAtmosphere(dt);
  updateWildlife(dt);

  // ---- 2D backdrop: sky, stars, sun, moon, rays, high cloud ----
  camera();
  perspective();
  noLights();
  background(0);
  drawSky();

  // ---- 3D world ----
  hint(ENABLE_DEPTH_TEST);
  setSceneCamera(dt);
  noLights();

  draw3DTerrain();
  drawWater();
  drawTrees();
  drawStructures();
  drawBirds();

  hint(DISABLE_DEPTH_MASK);
  drawLamps();
  drawMidClouds();
  drawSpindrift();
  drawSnowfall();
  hint(ENABLE_DEPTH_MASK);

  // ---- 2D overlay ----
  drawOverlay();

  if (recording) {
    saveFrame("frames/himalayas-#####.jpg");
    recFrame++;
  }
  if (shots != null) shotStep();
  if (reel != null) reelStep();
}

float frameStep() {
  if (recording || shots != null || reel != null) return 1.0f / 30.0f;
  int m = millis();
  float d = (m - lastMs) / 1000.0f;
  lastMs = m;
  return constrain(d, 0, 0.05f);
}

void setSceneCamera(float dt) {
  float tx = 0, ty = 0;
  if (focused && (mouseX != 0 || mouseY != 0)) {
    tx = mouseX / (float) width - 0.5f;
    ty = mouseY / (float) height - 0.5f;
  }
  camMX = lerp(camMX, tx, 0.05f);
  camMY = lerp(camMY, ty, 0.05f);

  float drift = autoCam ? 1 : 0;
  eyeX = 640 + drift * sin(sceneTime * 0.071f) * 42 + camMX * 70;
  eyeY = 392 + drift * cos(sceneTime * 0.053f) * 10 + camMY * 26;
  eyeZ = 693 - drift * (14 + 14 * sin(sceneTime * 0.031f));

  perspective(PI / 3.0f, width / (float) height, 10, 4000);
  camera(eyeX, eyeY, eyeZ, 640, 410, 0, 0, 1, 0);
}

// ============================================
// SCENES
// ============================================

void newScene(int seed, int weatherOverride, boolean keepTime) {
  sceneSeed = seed;
  randomSeed(seed + 31);

  float r = random(1);
  int w = r < 0.46f ? 0 : (r < 0.72f ? 1 : (r < 0.88f ? 2 : 3));
  weather = weatherOverride >= 0 ? weatherOverride : w;

  windX = random(8, 20) * (random(1) < 0.5f ? -1 : 1);

  float[] startHours = {6.0f, 6.5f, 8.5f, 12.0f, 17.4f, 17.9f};
  float startTod = startHours[int(random(startHours.length))];
  if (!keepTime) tod = startTod;

  String[] a = {"Kang", "Chho", "Dra", "Nup", "Tse", "Lha", "Pum", "Gya", "Ama", "Thor", "Zhi", "Mani"};
  String[] b = {"ri", "la", "tse", "pa", "ling", "gar", "chen", "po", "dzong", "kyi"};
  String[] c = {"Valley", "Pass", "Basin", "Gorge", "Sanctuary", "Highlands"};
  sceneName = a[int(random(a.length))] + b[int(random(b.length))] + " " + c[int(random(c.length))];

  sceneAge = 0;

  generate3DTerrain();
  placeStructures();
  bakeTerrain();
  plantForest();
  spawnAtmosphere();
  spawnWildlife();

  updateSky();
  updateShadows(true, true);
}

void nextScene() {
  curIdx++;
  int s;
  if (curIdx < CURATED.length) s = CURATED[curIdx];
  else s = int(random(1000, 999999));
  pendingSeed = s;
}

void setWeather(int w) {
  weather = (w + 4) % 4;
  bakeTerrain();
  plantForest();
  spawnAtmosphere();
  updateSky();
  updateShadows(true, true);
}

// ============================================
// HEADLESS GALLERY MODE
// ============================================

void applyShot(String spec) {
  String[] p = split(spec, ':');
  int seed = int(p[0]);
  int wth = int(p[1]);
  newScene(seed, wth, false);
  tod = float(p[2]);
  paused = true;
  showHelp = false;
  sceneAge = 3.0f;
  updateSky();
  updateShadows(true, true);
  String w = System.getenv("HIMALAYAS_WAIT");
  shotWait = w != null ? int(w) : 10;
}

void shotStep() {
  if (shotWait-- > 0) return;
  String[] p = split(shots[shotIdx], ':');
  println("fps " + nf(frameRate, 0, 1) + "  " + p[3]);
  save(p[3]);
  shotIdx++;
  if (shotIdx >= shots.length) exit();
  else applyShot(shots[shotIdx]);
}

// ============================================
// SCRIPTED REEL
// ============================================

void startReelSegment(int i) {
  String[] p = split(reel[i], ':');
  newScene(int(p[0]), int(p[1]), false);
  tod = float(p[2]);
  timeSpeed = float(p[3]);
  paused = false;
  reelFrame = 0;
  updateSky();
  updateShadows(true, true);
}

void reelStep() {
  String[] p = split(reel[reelSeg], ':');
  float len = float(p[4]);
  saveFrame(reelOut + "/f-#####.jpg");
  reelFrame++;
  float t = reelFrame / 30.0f;
  fadeA = max(1 - smooth01(0, 0.7f, t), smooth01(len - 0.7f, len, t));
  if (t >= len) {
    reelSeg++;
    if (reelSeg >= reel.length) exit();
    else startReelSegment(reelSeg);
  }
}

// ============================================
// INPUT
// ============================================

void keyPressed() {
  if (reel != null || shots != null) return;      // scripted renders ignore input
  if (key == CODED) {
    if (keyCode == RIGHT) tod = (tod + 0.5f) % 24.0f;
    if (keyCode == LEFT)  tod = (tod + 23.5f) % 24.0f;
    if (keyCode == UP)    timeSpeed = min(8, timeSpeed * 1.5f);
    if (keyCode == DOWN)  timeSpeed = max(0.02f, timeSpeed / 1.5f);
    return;
  }

  if (key == 'n' || key == 'N') nextScene();
  if (key == 'w' || key == 'W') pendingWeather = (weather + 1) % 4;
  if (key == ' ') paused = !paused;
  if (key == '1') tod = 6.0f;
  if (key == '2') tod = 12.0f;
  if (key == '3') tod = 17.9f;
  if (key == '4') tod = 22.5f;
  if (key == 'c' || key == 'C') autoCam = !autoCam;
  if (key == 'l' || key == 'L') letterbox = !letterbox;
  if (key == 'h' || key == 'H') showHud = !showHud;
  if (key == '?' || key == '/') showHelp = !showHelp;
  if (key == 's' || key == 'S') {
    saveFrame("exports/himalayas-" + sceneSeed + "-####.png");
  }
  if (key == 'r' || key == 'R') {
    recording = !recording;
    if (recording) recFrame = 0;
  }
}

void mousePressed() {
  if (reel != null || shots != null) return;
  nextScene();
}
