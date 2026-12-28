#version 460 core
// A painting that lives: weather only where the picture is open to it, light
// that flickers where it is warm, water that moves where it is wet. At zero
// levels the result is the painting itself, untouched.
#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;      // 0,1
uniform float uTime;     // 2   seconds, wraps at 240
uniform vec4 uCrop;      // 3-6 part of the painting shown: x, y, width, height
uniform float uRain;     // 7   0..1
uniform float uGlass;    // 8   0: rain falls in air; else a pane, and how far off it is
uniform float uSlant;    // 9
uniform float uDrips;    // 10  drops falling from the eaves
uniform float uWind;     // 11
uniform float uMotes;    // 12  dust or fireflies in warm light
uniform float uSnow;     // 13
uniform float uLamp;     // 14  1: lamps as painted, 0: gone out
uniform float uLife;     // 15  how awake the picture is, 0 at rest
uniform vec4 uStorm;     // 16-19 x, y of a glow in the clouds, reach, strength
uniform float uHasMap;   // 20
uniform float uBreath;   // 21  light of the whole picture, 1 as painted
uniform sampler2D uArt;
uniform sampler2D uMap;  // r: open air or glass, g: water, b: leaves and grass

out vec4 fragColor;

const float TAU = 6.2831853;
const float LOOP = TAU / 240.0;

float hash(float n) { return fract(sin(n * 12.9898) * 43758.547); }
float hash2(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.547); }

// 1 below lo, 0 above hi. (smoothstep with its edges reversed is undefined.)
float fall(float lo, float hi, float x) { return 1.0 - smoothstep(lo, hi, x); }

float noise(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x),
             mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}
float cloud(vec2 p) {
  return noise(p) * .55 + noise(p * 2.1 + 7.3) * .3 + noise(p * 4.3 + 1.7) * .15;
}

// One depth of falling streaks. [px] is in screen widths.
float streaks(vec2 px, float columns, float speed, float len, float seed) {
  px.x += px.y * uSlant;
  float cx = px.x * columns;
  float id = floor(cx);
  float r = hash(id + seed);
  float y = px.y * (columns / 9.0) * (.8 + .4 * r) - uTime * speed * (.85 + .3 * r) + r * 17.0;
  float cell = floor(y);
  float q = hash2(vec2(id, cell) + seed);
  float fy = fract(y);
  float x = fract(cx) - (.25 + .5 * q);
  float body = smoothstep(1.0 - len, 1.0, fy) * fall(.985, 1.0, fy);
  float thin = fall(.0, .09, abs(x));
  return body * thin * step(1.0 - uRain * .85, hash(q * 91.7 + cell));
}

// Drops on a pane: x, y bend the picture behind them, z is their light.
vec3 pane(vec2 px, float amount) {
  vec3 sum = vec3(0.0);
  // Beads that gather, stay a while and dry.
  for (int k = 0; k < 2; k++) {
    float n = k == 0 ? 15.0 : 27.0;
    vec2 g = px * n;
    vec2 id = floor(g);
    float r = hash2(id + float(k) * 31.0);
    float life = fract(uTime / 24.0 * (1.0 + floor(r * 2.0)) + r * 7.0);
    float show = step(r, .22 + .5 * amount) * smoothstep(0.0, .12, life) * fall(.8, 1.0, life);
    vec2 c = vec2(.5) + (vec2(hash2(id + 3.1), hash2(id + 9.7)) - .5) * .5;
    vec2 d = fract(g) - c;
    d.y *= .86;
    float size = max((.13 + .2 * hash2(id + 5.3)) * show, .001);
    float inside = fall(size * .55, size, length(d)) * step(.02, size);
    vec2 slope = d / size * inside;
    sum.xy += slope / n * .9;
    sum.z += inside * clamp(-slope.x - slope.y, 0.0, 1.0) * .5;
  }
  // Runners: they stick, then slide, and leave a wet path of small beads.
  float columns = 8.0;
  float base = floor(px.x * columns);
  for (int k = -1; k <= 1; k++) {
    float id = base + float(k);
    float r = hash(id + 41.0);
    if (r > .3 + .7 * amount) continue;
    float turns = floor(9.0 + r * 9.0);
    float p = fract(uTime / 240.0 * turns + hash(id + 7.0));
    float y = (p + .035 * sin(p * TAU * 5.0)) * 2.6 - .3;
    float x = (id + .3 + .4 * hash(id + 13.0)) / columns;
    float wander = .012 * sin(px.y * 23.0 + r * 50.0) + .006 * sin(px.y * 61.0);
    vec2 d = px - vec2(x + wander, y);
    float size = .011 + .009 * hash(id + 23.0);
    float inside = fall(size * .5, size, length(vec2(d.x, d.y * (d.y < 0.0 ? .5 : .9))));
    vec2 slope = d / size * inside;
    float up = smoothstep(-.34, -.02, d.y) * step(d.y, 0.0);
    float path = fall(size * .2, size * .75, abs(d.x)) * up;
    float beads = path * smoothstep(.55, .9, sin(px.y * 190.0 + r * 30.0) * .5 + .5);
    sum.xy += slope * .05 + vec2(d.x / size, 0.0) * path * .012;
    sum.z += inside * clamp(-slope.x - slope.y, 0.0, 1.0) * .8 + beads * .16;
  }
  return sum;
}

// Where drops meet water: small broken glints lying flat, never whole circles.
float rings(vec2 px, float amount) {
  float sum = 0.0;
  for (int k = 0; k < 2; k++) {
    vec2 g = px * vec2(19.0, 74.0) * (k == 0 ? 1.0 : 1.55);
    vec2 id = floor(g);
    float r = hash2(id + float(k) * 17.0);
    float turn = uTime * (.8 + .6 * r) + r * 11.0;
    float p = fract(turn);
    float on = step(hash2(id + floor(turn)), amount * .5);
    vec2 d = fract(g) - vec2(.5) - (vec2(r, hash2(id + 2.0)) - .5) * .3;
    float edge = fall(.0, .10, abs(length(d) - p * .36));
    // The near and the far lip catch the light, the sides do not.
    float lip = smoothstep(.25, .9, abs(d.y) / max(length(d), .001));
    sum += on * edge * lip * (1.0 - p) * (1.0 - p);
  }
  return sum;
}

void main() {
  vec2 at = FlutterFragCoord().xy / uSize;
  float ratio = uSize.y / uSize.x;
  vec2 px = vec2(at.x, at.y * ratio);
  vec2 uv = uCrop.xy + at * uCrop.zw;
  vec3 map = uHasMap > .5 ? texture(uMap, uv).rgb : vec3(.0);
  float t = uTime;

  // Leaves lean with the wind, water drifts sideways, more of it near.
  float gust = .6 + .4 * sin(t * LOOP * 9.0 + px.x * 2.0);
  vec2 bend = vec2(0.0);
  bend.x += map.b * (.0016 * uLife + .006 * uWind) * gust *
            (sin(t * LOOP * 54.0 + px.y * 17.0 + px.x * 9.0) + .6 * sin(t * LOOP * 87.0 + px.x * 31.0));
  bend.x += map.g * uLife * (.0014 + .003 * uWind + .0012 * uRain) *
            (sin(px.y * 120.0 + t * LOOP * 60.0) + .7 * sin(px.y * 67.0 - t * LOOP * 41.0 + px.x * 11.0));
  bend.y += map.g * uLife * .0012 * sin(px.y * 90.0 - t * LOOP * 52.0);

  float glint = 0.0;
  if (uGlass > .0 && uRain > .01) {
    vec3 drop = pane(px * uGlass, uRain) * smoothstep(.35, .75, map.r) * min(1.0, uRain * 6.0);
    bend -= drop.xy * .9 / uGlass;
    glint = drop.z;
  }

  vec3 c = texture(uArt, clamp(uv + bend, vec2(.001), vec2(.999))).rgb;

  // Fire and lamps are the warm, bright paint: they breathe and waver.
  float warm = smoothstep(.10, .38, c.r - c.b) * smoothstep(.22, .62, c.r);
  float waver = .5 * noise(vec2(t * 2.6, at.x * 2.0)) + .32 * noise(vec2(t * 6.1, 4.0)) +
                .18 * sin(t * LOOP * 48.0);
  c *= 1.0 + warm * uLife * (waver - .42) * .55;
  c = mix(c * vec3(.34, .36, .46), c, mix(1.0, uLamp, clamp(warm * 1.25, 0.0, 1.0)));

  float open = uHasMap > .5 ? map.r : .55;

  // Light deep in a cloud, swelling slowly. Never a flash.
  if (uStorm.w > .0) {
    float p = fract(t / 20.0);
    float swell = smoothstep(.0, .09, p) * fall(.10, .34, p) * (.75 + .25 * sin(p * 90.0));
    float near = exp(-dot((uv - uStorm.xy) * vec2(1.0, 1.4), (uv - uStorm.xy) * vec2(1.0, 1.4)) / (uStorm.z * uStorm.z));
    c += vec3(.36, .36, .52) * swell * near * uStorm.w * uLife * open * (.4 + c);
  }

  // Mist carried by the wind; it fades out before the clock starts again.
  float haze = max(uWind, uRain * .45 * step(uGlass, .0));
  if (haze > .01) {
    float edge = smoothstep(0.0, 8.0, t) * fall(232.0, 240.0, t);
    float m = cloud(vec2(px.x * 1.7 + t * (.03 + .06 * uWind), px.y * 3.2 - t * .006));
    m = smoothstep(.42, .86, m) * edge * haze * (.35 + .65 * open);
    c = mix(c, c * .55 + vec3(.20, .235, .26), m * .5);
  }

  if (uRain > .01 && uGlass <= .0) {
    float far = streaks(px, 95.0, 17.0, .55, 3.0);
    float mid = streaks(px + .31, 52.0, 12.0, .42, 19.0);
    float close = streaks(px + .77, 24.0, 9.0, .30, 47.0);
    float streak = far * .15 + mid * .24 + close * .28;
    c += (vec3(.50, .57, .64) + c * .5) * streak * open * (.35 + .65 * uRain);
  }
  if (uRain > .01) c += vec3(.55, .62, .68) * rings(px, uRain) * map.g * .30;
  c += vec3(.80, .86, .92) * glint * (.18 + .5 * dot(c, vec3(.333)));

  // Drops let go at the eaves, one here, one there.
  if (uDrips > .01) {
    float n = 13.0;
    float id = floor(px.x * n);
    float r = hash(id + 71.0);
    float p = fract(t * (.42 + .3 * r) + r * 5.0);
    float y = .10 + p * p * 1.5;
    vec2 d = vec2((fract(px.x * n) - .3 - .4 * r) / n, px.y - y);
    float drop = fall(.001, .0045, abs(d.x)) * smoothstep(-.035 * (.3 + p), 0.0, d.y) * step(d.y, 0.0);
    c += vec3(.62, .70, .76) * drop * uDrips * step(r, .75) * open * .7;
  }

  if (uSnow > .01) {
    float flakes = 0.0;
    for (int k = 0; k < 3; k++) {
      float n = 9.0 + float(k) * 8.0;
      vec2 g = px * n + vec2(.35 * sin(t * LOOP * 12.0 + px.y * 3.0) + float(k) * 3.7, -t * (.55 + .14 * float(k)));
      vec2 id = floor(g);
      float r = hash2(id + float(k) * 11.0);
      vec2 q = fract(g) - .5 - (vec2(r, hash2(id + 4.0)) - .5) * .6;
      flakes += step(r, .55) * fall(.02, .10 + .05 * r, length(q)) * (.85 - .2 * float(k));
    }
    c += vec3(.66, .70, .78) * flakes * uSnow * (uHasMap > .5 ? map.r : 0.0) * .55;
  }

  // Dust in lamplight, or fireflies: they rise, drift and go out.
  if (uMotes > .01) {
    float lights = 0.0;
    for (int k = 0; k < 2; k++) {
      float n = 5.0 + float(k) * 4.0;
      vec2 g = px * n + vec2(float(k) * 5.3, t * (.07 + .03 * float(k)));
      vec2 id = floor(g);
      float r = hash2(id + float(k) * 23.0);
      vec2 sway = .16 * vec2(sin(t * (.4 + r) + r * 40.0), cos(t * (.3 + r * .5) + r * 20.0));
      float d = length(fract(g) - .5 - (vec2(r, hash2(id + 6.0)) - .5) * .5 - sway);
      float pulse = .5 + .5 * sin(t * (.6 + r) + r * TAU * 3.0);
      lights += step(r, .5) * pulse * (fall(.0, .05, d) + .28 * fall(.0, .2, d));
    }
    // They show where there is light to catch.
    float lit = clamp(dot(c, vec3(.6, .3, .1)) * 5.0 - .25, .04, 1.0);
    c += vec3(.95, .74, .40) * lights * uMotes * .6 * uLamp * lit;
  }

  // Lights swell a little more than the dark around them.
  c *= mix(1.0, uBreath, .55 + .45 * smoothstep(.05, .5, dot(c, vec3(.333))));

  fragColor = vec4(clamp(c, 0.0, 1.0), 1.0);
}
