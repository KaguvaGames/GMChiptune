// The room of the page "One tune, four chips": a television, a console and its cartridges on a desk at night, worked out for every point of
// the picture. No models. The picture on the television comes from scr_ct_room as a texture.
precision highp float;
varying vec2 v_uv;
uniform sampler2D u_tv;
uniform vec4 u_view;    // aspect, seconds, how near, which cartridge is in the console (0..3)
uniform vec3 u_eye;     // the camera
uniform vec3 u_at;      // and what it looks at
uniform vec4 u_glow;    // the light of the television: red, green, blue; and noise on its picture (0..1)
uniform vec4 u_led1;    // how loud the voices are (0..1): lamps on the console
uniform vec4 u_led2;

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
mat2 turn(float a) { float c = cos(a); float s = sin(a); return mat2(c, -s, s, c); }
float box(vec3 p, vec3 b, float r) { vec3 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r; }
float ball(vec3 p, vec3 r) { float k = length(p / r); return k * (k - 1.0) / max(length(p / (r * r)), 0.0001); }
float rod(vec3 p, vec3 a, vec3 b, float r) { vec3 q = p - a; vec3 d = b - a; return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)) - r; }
float horn(vec3 p, vec3 a, vec3 b, float r1, float r2) { vec3 q = p - a; vec3 d = b - a; float h = clamp(dot(q, d) / dot(d, d), 0.0, 1.0); return (length(q - d * h) - mix(r1, r2, h)) * 0.9; }
float can(vec3 p, float r, float h) { vec2 d = vec2(length(p.xz) - r, abs(p.y) - h); return min(max(d.x, d.y), 0.0) + length(max(d, 0.0)); }
float ring(vec3 p, float r, float w) { return length(vec2(length(p.xy) - r, p.z)) - w; }
float soft(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }
float carve(float a, float b, float k) { return -soft(-a, b, k); }

vec2 best;
void add(float d, float m) { if (d < best.x) best = vec2(d, m); }

const vec3 TV = vec3(-0.55, 0.12, 0.0);
const vec2 SCREEN = vec2(1.36, 1.02);           // half its size
const float FLOOR = -1.42;

// materials: 1 plastic of the television, 2 dark plastic, 3 its screen, 4 desk, 5 console, 6 orange, 7 lamps of the voices, 8 cartridge, 9 label,
// 10 metal, 11 button red, 12 pot, 13 plant, 14 wall, 15 books, 16 gamepad, 17 button cream, 18 lamp shade, 19 lamp bulb
void cartridge(vec3 q, float k) {
    float d = box(q, vec3(0.30, 0.36, 0.055), 0.03);
    d = max(d, -(box(vec3(abs(q.x) - 0.31, q.y - 0.10, q.z), vec3(0.03, 0.05, 0.2), 0.005)));
    add(d, 30.0 + k);
    add(box(q - vec3(0.0, 0.05, 0.052), vec3(0.225, 0.20, 0.008), 0.006), 40.0 + k);
}
vec2 map(vec3 p) {
    best = vec2(60.0, 0.0);
    add(p.y - FLOOR, 4.0);
    add(p.z + 2.1, 14.0);
    // the television
    vec3 q = p - TV;
    float near = box(q, vec3(2.35, 1.9, 1.3), 0.0);
    if (near > 0.3) best.x = min(best.x, near);
    else {
        float d = box(q - vec3(0.0, 0.0, -0.1), vec3(2.10, 1.34, 0.92), 0.20);
        d = soft(d, box(q - vec3(0.0, -0.05, -0.75), vec3(1.55, 0.95, 0.75), 0.25), 0.1);
        vec3 s = q - vec3(-0.42, 0.04, 0.84);
        d = carve(d, box(s - vec3(0.0, 0.0, 0.03), vec3(SCREEN + 0.10, 0.12), 0.16), 0.07);
        add(d, 1.0);
        vec2 f2 = abs(s.xy) - SCREEN + 0.06;
        d = length(max(f2, 0.0)) + min(max(f2.x, f2.y), 0.0) - 0.12;           // the frame around the screen
        add(max(abs(d - 0.04) - 0.045, abs(s.z + 0.02) - 0.09), 2.0);
        float r = 2.0 * length(s.xy) * length(s.xy);
        add(max((s.z + 0.03 + 0.008 * r) * 0.9, max(abs(s.x) - SCREEN.x - 0.06, abs(s.y) - SCREEN.y - 0.06)), 3.0);
        // two knobs and the grille of the loudspeaker
        vec3 k = q - vec3(1.52, 0.72, 0.84);
        k.y -= clamp(floor(k.y / 0.56 + 0.5), -1.0, 0.0) * 0.56;
        add(can(k.xzy, 0.20, 0.07) - 0.01, 2.0);
        k.xy = turn(0.6 + u_view.w * 0.8) * k.xy;
        add(box(k - vec3(0.0, 0.0, 0.07), vec3(0.035, 0.17, 0.045), 0.02), 10.0);
        k = q - vec3(1.52, -0.66, 0.82);
        d = box(k, vec3(0.32, 0.36, 0.02), 0.03);
        k.y -= clamp(floor(k.y / 0.095 + 0.5), -3.0, 3.0) * 0.095;
        add(d + 0.008, 2.0);
        add(box(k - vec3(0.0, 0.0, 0.025), vec3(0.27, 0.022, 0.012), 0.01), 10.0);
        vec3 f = vec3(abs(q.x) - 1.4, q.y + 1.42, q.z);
        add(can(f - vec3(0.0, 0.0, 0.45), 0.10, 0.12), 2.0);
        add(can(f - vec3(0.0, 0.0, -0.60), 0.10, 0.12), 2.0);
        // the antenna
        f = vec3(abs(q.x - 0.2), q.y - 1.34, q.z + 0.3);
        add(ball(f, vec3(0.26, 0.12, 0.20)), 2.0);
    }
    q = p - TV - vec3(0.2, 1.38, -0.3);
    add(rod(q, vec3(0.0), vec3(-1.15, 1.35, -0.1), 0.018), 10.0);
    add(rod(q, vec3(0.0), vec3(1.05, 1.45, -0.1), 0.018), 10.0);
    add(min(length(q - vec3(-1.15, 1.35, -0.1)), length(q - vec3(1.05, 1.45, -0.1))) - 0.045, 10.0);
    // the console, with a cartridge in it
    q = p - vec3(2.75, FLOOR + 0.30, 0.95);
    q.xz = turn(0.32) * q.xz;
    near = box(q - vec3(0.0, 0.3, 0.0), vec3(1.2, 0.85, 1.0), 0.0);
    if (near > 0.3) best.x = min(best.x, near);
    else {
        float d = box(q - vec3(0.0, -0.07, 0.0), vec3(1.08, 0.17, 0.80), 0.07);
        d = soft(d, box(q - vec3(0.0, 0.12, -0.12), vec3(0.96, 0.13, 0.58), 0.06), 0.05);
        d = carve(d, box(q - vec3(0.0, 0.26, -0.20), vec3(0.36, 0.10, 0.10), 0.01), 0.02);
        d = max(d, 0.012 - abs(q.y + 0.055));
        add(d, 5.0);
        add(box(q - vec3(0.0, -0.14, 0.785), vec3(1.0, 0.035, 0.02), 0.01), 6.0);
        vec3 k = q - vec3(-0.05, 0.02, 0.80);
        k.x -= (clamp(floor(k.x / 0.17 + 0.5 - 0.5) + 0.5, -3.5, 3.5)) * 0.17;
        add(box(k, vec3(0.058, 0.030, 0.02), 0.012), 7.0);
        k = q - vec3(-0.62, 0.26, 0.22);
        add(box(k, vec3(0.16, 0.035, 0.07), 0.02), 11.0);
        add(box(k - vec3(1.24, 0.0, 0.0), vec3(0.16, 0.035, 0.07), 0.02), 17.0);
        cartridge(q - vec3(0.0, 0.50, -0.20), u_view.w);
    }
    // the other cartridges wait on the left
    q = p - vec3(-3.35, FLOOR + 0.39, 1.0);
    near = box(q, vec3(1.0, 0.6, 0.7), 0.0);
    if (near > 0.3) best.x = min(best.x, near);
    else {
        for (int i = 0; i < 4; i++) {
            float k = float(i);
            if (abs(k - u_view.w) < 0.5) continue;
            vec3 c = q - vec3(-0.55 + 0.40 * k, 0.0, 0.22 * k - 0.45);
            c.xz = turn(-0.35 + 0.12 * k) * c.xz;
            c.yz = turn(0.16) * c.yz;
            cartridge(c, k);
        }
    }
    // the gamepad and its wire
    q = p - vec3(0.72, FLOOR + 0.13, 2.05);
    q.xz = turn(-0.22) * q.xz;
    q.yz = turn(0.10) * q.yz;
    near = box(q, vec3(0.9, 0.3, 0.55), 0.0);
    if (near > 0.3) best.x = min(best.x, near);
    else {
        float d = box(q, vec3(0.62, 0.075, 0.30), 0.06);
        d = soft(d, ball(vec3(abs(q.x) - 0.52, q.y, q.z - 0.08), vec3(0.28, 0.10, 0.36)), 0.10);
        add(d, 16.0);
        vec3 k = q - vec3(-0.45, 0.10, 0.0);
        add(min(box(k, vec3(0.15, 0.045, 0.048), 0.012), box(k, vec3(0.048, 0.045, 0.15), 0.012)), 2.0);
        k = q - vec3(0.45, 0.10, 0.0);
        k.xz = turn(0.5) * k.xz;
        add(can(vec3(abs(k.x) - 0.105, k.yz), 0.075, 0.035) - 0.008, 11.0);
        k = q - vec3(0.0, 0.085, 0.06);
        add(rod(vec3(abs(k.x) - 0.09, k.yz), vec3(-0.03, 0.0, 0.03), vec3(0.03, 0.0, -0.03), 0.025), 2.0);
    }
    if (p.y < FLOOR + 0.3) {
        q = p - vec3(0.72, FLOOR + 0.035, 1.75);
        float x = clamp(q.x, 0.0, 1.55);
        add((length(vec2(q.z + 0.22 * x * x - 0.42 * x - 0.10 * sin(x * 5.0), q.y)) - 0.03) * 0.6 + 0.6 * max(abs(q.x - 0.775) - 0.775, 0.0), 2.0);
    }
    // a cactus and books behind
    q = p - vec3(3.55, FLOOR, -0.75);
    near = length(q - vec3(0.0, 1.0, 0.0)) - 1.35;
    if (near > 0.3) best.x = min(best.x, near);
    else {
        add(max(length(q.xz) - 0.34 - 0.12 * q.y, abs(q.y - 0.30) - 0.30) * 0.9, 12.0);
        float a = atan(q.z, q.x);
        float rib = 0.022 * cos(a * 12.0);
        float d = rod(q, vec3(0.0, 0.5, 0.0), vec3(0.0, 1.55, 0.0), 0.24 + rib);
        d = soft(d, rod(q, vec3(0.1, 0.95, 0.0), vec3(0.42, 1.0, 0.02), 0.11), 0.06);
        d = soft(d, rod(q, vec3(0.42, 1.0, 0.02), vec3(0.45, 1.40, 0.02), 0.11), 0.05);
        d = soft(d, rod(q, vec3(-0.1, 1.15, 0.0), vec3(-0.40, 1.22, 0.02), 0.10), 0.06);
        d = soft(d, rod(q, vec3(-0.40, 1.22, 0.02), vec3(-0.42, 1.50, 0.02), 0.10), 0.05);
        add(d * 0.85, 13.0);
        add(ball(q - vec3(0.06, 1.82, 0.08), vec3(0.12, 0.09, 0.12)), 11.0);
    }
    q = p - vec3(-3.65, FLOOR, -0.95);
    float n = clamp(floor(q.x / 0.24 + 0.5), -3.0, 3.0);
    vec3 b = q - vec3(n * 0.24, 0.62 + 0.13 * sin(n * 2.6), 0.0);
    add(box(b, vec3(0.108, 0.62 + 0.13 * sin(n * 2.6), 0.42 + 0.05 * sin(n * 4.0)), 0.02) * 0.9, 50.0 + n + 3.0);
    return best;
}
// The normal, how closed in the place is, and the shadow of the lamp, in one loop: every call of map in the code is compiled again, and
// Direct3D takes seconds for each.
vec3 normal;
float dark;
float shadow;
void feel(vec3 p, float id) {
    vec3 l = vec3(-3.8, 3.9, 3.0) - p;
    float far = length(l);
    l /= far;
    far -= 0.1;
    normal = vec3(0.0);
    shadow = 1.0;
    float t = 0.06;
    for (int i = 0; i < 23; i++) {
        float k = float(i);
        vec3 e = vec3(k == 0.0 || k == 3.0 ? 1.0 : -1.0, k > 1.5 ? 1.0 : -1.0, k == 1.0 || k == 3.0 ? 1.0 : -1.0);
        vec3 q = p + e * 0.004;
        if (k > 4.5) q = p + normal * 0.02 + l * t;
        else if (k > 3.5) q = p + normal * 0.13;
        float d = map(q).x;
        if (k < 3.5) {
            normal += e * d;
            if (k > 2.5) normal = normalize(normal);
        }
        else if (k < 4.5) {
            dark = clamp(d / 0.13, 0.0, 1.0) * 0.65 + 0.35;
            if (id > 2.5 && id < 3.5) break;        // the screen has no shadow
        }
        else {
            shadow = min(shadow, 6.0 * d / t);
            t += clamp(d, 0.06, 0.6);
            if (shadow < 0.02 || t > far) break;
        }
    }
    shadow = clamp(shadow, 0.0, 1.0);
}
vec3 picture(vec2 s) {                  // the television's picture at a place of the screen (-1..1)
    vec2 u = s * 0.5 + 0.5;
    u.y = 1.0 - u.y;
    vec2 e = smoothstep(vec2(1.03), vec2(0.98), abs(s));
    vec3 c = vec3(texture2D(u_tv, u + vec2(0.0016, 0.0)).r, texture2D(u_tv, u).g, texture2D(u_tv, u - vec2(0.0016, 0.0)).b);
    c = c * c;
    float n = hash(floor(u * vec2(160.0, 120.0)) + fract(u_view.y * 7.0) * 91.0);
    c = mix(c, vec3(n * n), u_glow.w);
    return c * e.x * e.y;
}
vec3 on_screen(vec3 p) {
    vec2 s = (p.xy - TV.xy - vec2(-0.42, 0.04)) / SCREEN;
    vec3 c = picture(s);
    float line = 0.80 + 0.20 * cos(s.y * 120.0 * 6.2832);
    return c * line * 3.4 * (1.0 - 0.18 * dot(s, s));
}
vec3 color_of(float k) {
    if (k < 0.5) return vec3(0.85, 0.12, 0.10);
    if (k < 1.5) return vec3(0.35, 0.60, 0.12);
    if (k < 2.5) return vec3(0.12, 0.25, 0.90);
    return vec3(0.55, 0.22, 0.80);
}
vec3 shade(vec3 p, vec3 rd, float id, vec3 n) {
    vec3 col = vec3(0.5);
    vec3 glow = vec3(0.0);
    float shine = 0.25;
    float hard = 30.0;
    float metal = 0.0;
    float mirror = 0.0;
    if (id < 1.5) { vec2 w = vec2(p.x * 1.2 + 0.4 * noise(p.xy * 2.0), p.y * 14.0 + p.z * 9.0); col = mix(vec3(0.20, 0.075, 0.03), vec3(0.42, 0.18, 0.07), noise(w)); shine = 0.6; hard = 50.0; }
    else if (id < 2.5) { col = vec3(0.028, 0.028, 0.036); shine = 0.7; hard = 40.0; }
    else if (id < 3.5) { glow = on_screen(p); col = vec3(0.01); shine = 1.3; hard = 120.0; }
    else if (id < 4.5) {
        float k = floor(p.z / 0.85);
        float w = noise(vec2(p.x * 0.9 + k * 7.0, p.z * 13.0)) * 0.6 + noise(vec2(p.x * 3.0, p.z * 38.0)) * 0.4;
        col = mix(vec3(0.13, 0.055, 0.03), vec3(0.34, 0.16, 0.08), w) * smoothstep(0.0, 0.012, abs(fract(p.z / 0.85) - 0.0) * 0.85);
        shine = 0.7;
        hard = 60.0;
        mirror = 0.55 + 0.25 * w;
    }
    else if (id < 5.5) { col = vec3(0.50, 0.48, 0.44); shine = 0.4; }
    else if (id < 6.5) { col = vec3(1.0, 0.32, 0.05); }
    else if (id < 7.5) {
        vec3 q = p - vec3(2.75, FLOOR + 0.30, 0.95);
        q.xz = turn(0.32) * q.xz;
        float k = clamp(floor((q.x + 0.05) / 0.17 + 4.0), 0.0, 7.0);
        float on = k < 0.5 ? u_led1.x : (k < 1.5 ? u_led1.y : (k < 2.5 ? u_led1.z : (k < 3.5 ? u_led1.w : (k < 4.5 ? u_led2.x : (k < 5.5 ? u_led2.y : (k < 6.5 ? u_led2.z : u_led2.w))))));
        vec3 h = 0.5 + 0.5 * cos(6.2832 * (k / 8.0 + vec3(0.0, 0.67, 0.33)));
        col = h * 0.08;
        glow = h * h * on * 4.5;
    }
    else if (id < 10.5) { col = vec3(0.75, 0.68, 0.55); metal = 1.0; shine = 1.0; hard = 60.0; }
    else if (id < 11.5) { col = vec3(0.90, 0.07, 0.10); shine = 0.7; }
    else if (id < 12.5) { col = abs(p.y - FLOOR - 0.40) < 0.05 ? vec3(0.95, 0.85, 0.7) : vec3(0.62, 0.22, 0.10); }
    else if (id < 13.5) { vec3 q = p - vec3(3.55, FLOOR, -0.75); float r = cos(atan(q.z, q.x) * 12.0); col = mix(vec3(0.03, 0.16, 0.07), vec3(0.12, 0.42, 0.16), 0.5 + 0.5 * r); if (r > 0.9 && fract(q.y * 7.0) < 0.25) col = vec3(0.9, 0.9, 0.7); }
    else if (id < 14.5) {
        // wallpaper, a poster, the light of a lamp that is out of the picture
        vec2 g = fract(vec2(p.x * 0.9, p.y * 0.9 + 0.5 * mod(floor(p.x * 0.9), 2.0))) - 0.5;
        float s = max(abs(g.x) + abs(g.y) - 0.16, -(abs(g.x) + abs(g.y) - 0.10));
        col = mix(vec3(0.085, 0.065, 0.17), vec3(0.16, 0.10, 0.27), smoothstep(0.01, -0.01, s));
        shine = 0.0;
        vec2 f = p.xy - vec2(3.35, 1.95);
        if (abs(f.x) < 0.82 && abs(f.y) < 0.95) {
            col = vec3(0.06, 0.05, 0.12);
            if (abs(f.x) < 0.75 && abs(f.y) < 0.88) {
                col = mix(vec3(1.0, 0.40, 0.18), vec3(0.22, 0.06, 0.34), smoothstep(-0.2, 0.8, f.y));
                float r = length(f - vec2(0.0, 0.12));
                if (r < 0.42 && (f.y > 0.1 || fract(f.y * 9.0) > 0.35)) col = mix(vec3(1.0, 0.25, 0.35), vec3(1.0, 0.85, 0.25), smoothstep(-0.3, 0.5, f.y));
                if (f.y < -0.32) { float z = 0.10 / (-0.30 - f.y); col = vec3(0.10, 0.02, 0.18); col += vec3(0.9, 0.15, 0.7) * smoothstep(0.88, 0.97, max(abs(fract(f.x * z * 9.0) * 2.0 - 1.0), abs(fract(z * 4.0) * 2.0 - 1.0))); }
            }
        }
    }
    else if (id < 16.5) { col = vec3(0.50, 0.48, 0.44); shine = 0.4; }
    else if (id < 17.5) { col = vec3(0.85, 0.80, 0.65); }
    else if (id < 35.0) { col = mix(vec3(0.11, 0.11, 0.13), color_of(id - 30.0), 0.22); shine = 0.4; }
    else if (id < 45.0) {
        // the label: a creature of its colour on stripes
        float k = id - 40.0;
        vec3 q;
        if (abs(k - u_view.w) < 0.5) { q = p - vec3(2.75, FLOOR + 0.30, 0.95); q.xz = turn(0.32) * q.xz; q -= vec3(0.0, 0.50, -0.20); }
        else { q = p - vec3(-3.35, FLOOR + 0.39, 1.0) - vec3(-0.55 + 0.40 * k, 0.0, 0.22 * k - 0.45); q.xz = turn(-0.35 + 0.12 * k) * q.xz; q.yz = turn(0.16) * q.yz; }
        vec2 g = (q.xy - vec2(0.0, 0.05)) / 0.20;
        col = mix(color_of(k), vec3(1.0, 0.85, 0.55), step(0.5, fract((g.x + g.y) * 1.6)) * 0.55);
        g = floor(vec2(abs(g.x), g.y) * 7.0 + vec2(0.0, 0.5));
        if (g.x < 4.0 && abs(g.y) < 4.0 && !(g.x > 2.5 && abs(g.y) > 2.5)) col = vec3(0.97, 0.95, 0.90);
        if (g.x > 0.5 && g.x < 2.5 && g.y > -0.5 && g.y < 1.5) col = vec3(0.03);
        shine = 0.5;
    }
    else {
        float k = id - 50.0;
        col = 0.45 * (0.5 + 0.5 * cos(k * 1.9 + vec3(0.0, 2.0, 4.0))) + 0.05;
        float y = p.y - FLOOR;
        if (abs(y - 0.95) < 0.05 || abs(y - 0.25) < 0.03) col = vec3(0.85, 0.62, 0.25);
    }
    // a warm lamp, up on the left; the television; a little blue night
    vec3 l = vec3(-3.8, 3.9, 3.0) - p;
    float r = length(l);
    l /= r;
    vec3 warm = vec3(1.0, 0.60, 0.30) * 26.0 / (1.0 + r * r);
    float sh = shadow;
    vec3 light = warm * max(dot(n, l), 0.0) * sh;
    light += vec3(0.10, 0.11, 0.24) * (0.8 + 0.4 * n.y) * dark;
    vec3 v = vec3(TV.x - 0.42, 0.10, 1.05) - p;
    float d = length(v);
    v /= d;
    light += u_glow.rgb * 5.0 * max(dot(n, v) * 0.85 + 0.15, 0.0) * smoothstep(-0.05, 0.45, -v.z + 0.12) / (0.7 + d * d) * dark;
    vec3 gloss = warm * pow(max(dot(n, normalize(l - rd)), 0.0), hard) * sh;
    float e = 1.0 - max(dot(n, -rd), 0.0);
    vec3 m = reflect(rd, n);
    vec3 around = mix(vec3(0.03, 0.02, 0.05), vec3(0.16, 0.10, 0.14), smoothstep(-0.2, 0.9, m.y));
    vec3 c = col * light * mix(1.0, 0.3, metal) + around * mix(vec3(0.05 + 0.4 * pow(e, 4.0)), col, metal) * shine + gloss * shine * mix(vec3(0.35), col, metal) + glow;
    if (mirror > 0.0 && m.z < 0.0) {
        // the screen in the polish of the desk
        float t = (TV.z + 0.80 - p.z) / m.z;
        if (t > 0.0) {
            vec3 h = p + m * t;
            vec2 s = (h.xy - TV.xy - vec2(-0.42, 0.04)) / SCREEN;
            vec2 z = 0.04 * vec2(noise(p.xz * 40.0) - 0.5, 3.0 * (noise(p.xz * vec2(9.0, 40.0)) - 0.5));
            c += (picture(s + z) + picture(s + z + vec2(0.05, 0.05)) + picture(s + z - vec2(0.05, 0.05))) * 0.33 * smoothstep(1.05, 0.85, max(abs(s.x), abs(s.y))) * mirror * (0.10 + 0.9 * pow(e, 2.5));
        }
    }
    return c;
}
void main() {
    vec2 s = (v_uv * 2.0 - 1.0) * vec2(u_view.x, -1.0);
    vec3 ro = u_eye;
    vec3 w = normalize(u_at - ro);
    vec3 u = normalize(cross(w, vec3(0.0, 1.0, 0.0)));
    vec3 v = cross(u, w);
    vec3 rd = normalize(w * u_view.z + u * s.x + v * s.y);
    float t = 0.6;
    float id = 0.0;
    for (int i = 0; i < 90; i++) {
        vec2 h = map(ro + rd * t);
        id = h.y;
        if (h.x < 0.0010 * t || t > 20.0) break;
        t += h.x * 0.92;
    }
    vec3 p = ro + rd * t;
    feel(p, id);
    vec3 col = shade(p, rd, id, normal);
    // the glow of the screen in the air
    vec3 a = TV + vec3(-0.42, 0.0, 1.1) - ro;
    col += u_glow.rgb * 0.10 * exp(-0.9 * length(a - rd * dot(a, rd)));
    col = col / (1.0 + max(max(col.r, col.g), col.b) * 0.30);
    col = pow(max(col, 0.0), vec3(0.48));
    col *= 1.0 - 0.55 * dot(v_uv - 0.5, v_uv - 0.5);
    gl_FragColor = vec4(col + (hash(v_uv * 917.0 + fract(u_view.y)) - 0.5) / 255.0, 1.0);
}
