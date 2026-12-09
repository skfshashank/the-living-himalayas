/*
  POST FX + INTERFACE
  Vignette, film grain, optional letterbox, and a restrained interface:
  an opening title card, a name plate, a clock, and a help sheet.
*/

PFont titleFont, uiFont, plateFont;

void buildFonts() {
  titleFont = createFont("HelveticaNeue-UltraLight", 120, true);
  plateFont = createFont("HelveticaNeue-Light", 80, true);
  uiFont    = createFont("HelveticaNeue", 40, true);
}

void drawOverlay() {
  hint(DISABLE_DEPTH_TEST);
  camera();
  perspective();
  noLights();
  noStroke();
  imageMode(CORNER);

  // vignette
  tint(255, 255 * (0.85f + 0.15f * nightF));
  image(vignetteImg, 0, 0, width, height);
  // film grain, jittered every frame
  tint(255, 255);
  image(grainImg, -int(random(112)), -int(random(80)));
  noTint();

  if (letterbox) {
    float bar = height * 0.105f;
    fill(0);
    rect(0, 0, width, bar);
    rect(0, height - bar, width, bar);
  }

  if (showHud) drawHud();

  if (fadeA > 0.001f) {
    fill(0, 255 * fadeA);
    rect(0, 0, width, height);
  }

  hint(ENABLE_DEPTH_TEST);
}

void spacedText(String s, float x, float y, float spacing) {
  float cx = x;
  for (int i = 0; i < s.length(); i++) {
    char ch = s.charAt(i);
    text(ch, cx, y);
    cx += textWidth(ch) + spacing;
  }
}

float spacedWidth(String s, float spacing) {
  float w = 0;
  for (int i = 0; i < s.length(); i++) w += textWidth(s.charAt(i)) + spacing;
  return w - spacing;
}

void shadowText(String s, float x, float y, float spacing, float a) {
  fill(0, 0, 0, a * 0.55f);
  spacedText(s, x + 1.5f, y + 1.5f, spacing);
  fill(255, 255, 255, a);
  spacedText(s, x, y, spacing);
}

String phaseName() {
  float h = tod;
  if (h >= 4.6f && h < 6.6f) return "Dawn";
  if (h >= 6.6f && h < 10.5f) return "Morning";
  if (h >= 10.5f && h < 15.5f) return "Midday";
  if (h >= 15.5f && h < 17.3f) return "Afternoon";
  if (h >= 17.3f && h < 19.0f) return "Sunset";
  if (h >= 19.0f && h < 20.6f) return "Dusk";
  return "Night";
}

String clockText() {
  int hh = int(tod), mm = int((tod - hh) * 60);
  return nf(hh, 2) + ":" + nf(mm, 2);
}

void drawHud() {

  // ---- opening title card ----
  if (sceneTime < 9.0f && shots == null) {
    float a = smooth01(0.4f, 1.8f, sceneTime) * (1 - smooth01(6.4f, 8.6f, sceneTime));
    if (a > 0.01f) {
      textFont(titleFont);
      textSize(64);
      textAlign(LEFT, BASELINE);
      String t = "THE LIVING HIMALAYAS";
      float w = spacedWidth(t, 14);
      shadowText(t, (width - w) / 2, height * 0.43f, 14, 255 * a);
      textFont(plateFont);
      textSize(15);
      String s = "A  LANDSCAPE  THAT  GROWS  FROM  A  SEED";
      float w2 = spacedWidth(s, 5);
      shadowText(s, (width - w2) / 2, height * 0.43f + 40, 5, 215 * a);
    }
  }

  // ---- name plate ----
  float pa = smooth01(0.3f, 1.2f, sceneAge) * (showHelp ? 1 : 1);
  float px = 52, py = height - 96;
  if (letterbox) py = height - height * 0.105f - 62;

  textAlign(LEFT, BASELINE);
  textFont(plateFont);
  textSize(36);
  shadowText(sceneName, px, py, 1.5f, 245 * pa);

  textFont(uiFont);
  textSize(12);
  String line = "No. " + sceneSeed + "    " + phaseName().toUpperCase() + "    " + WEATHER_NAMES[weather].toUpperCase();
  shadowText(line, px + 2, py + 26, 3.2f, 200 * pa);

  // ---- clock ----
  textAlign(LEFT, BASELINE);
  textFont(uiFont);
  textSize(13);
  String ck = clockText() + (paused && shots == null ? "   PAUSED" : "");
  float cw = spacedWidth(ck, 3);
  shadowText(ck, width - cw - 52, 58 + (letterbox ? height * 0.105f : 0), 3, 210);

  // ---- hint / help ----
  float ha = (sceneTime < 14 && shots == null && reel == null ? 1 - smooth01(10, 14, sceneTime) : 0);
  if (showHelp) ha = 1;
  if (ha > 0.01f) {
    textFont(uiFont);
    textSize(11);
    String[] help = {
      "N  NEW LANDSCAPE      W  WEATHER      SPACE  PAUSE      LEFT RIGHT  TIME      UP DOWN  SPEED",
      "1 2 3 4  DAWN  DAY  SUNSET  NIGHT      C  CAMERA      L  LETTERBOX      H  HIDE      S  SAVE      R  RECORD"
    };
    for (int i = 0; i < help.length; i++) {
      float w = spacedWidth(help[i], 1.6f);
      shadowText(help[i], (width - w) / 2, 34 + i * 20 + (letterbox ? height * 0.105f : 0), 1.6f, 190 * ha);
    }
  }

  if (recording) {
    fill(230, 50, 50, 230);
    ellipse(width - 64, 94 + (letterbox ? height * 0.105f : 0), 10, 10);
  }
}
