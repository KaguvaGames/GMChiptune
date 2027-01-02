// The waves of the chip's voices, one row behind the other, out to a sun at the horizon. Every row is a moment of the sound: red, green and
// blue of u_rows are its colour, alpha is how high it is there.
precision highp float;
varying vec2 v_uv;
uniform sampler2D u_rows;
uniform vec4 u_view;        // aspect, seconds, how far the newest row has moved (0..1), the newest row (0..127)
uniform vec3 u_eye;
uniform vec3 u_look;        // turn, tilt, roll
uniform vec4 u_beat;        // how loud the drums and the bass are; how tall the waves are; 0

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec3 sky(vec3 d) {
    float y = d.y;
    vec3 c = mix(vec3(0.17, 0.02, 0.17), vec3(0.012, 0.010, 0.055), smoothstep(-0.02, 0.42, y));
    c += vec3(0.75, 0.14, 0.28) * exp(-max(y, 0.0) * 13.0) * 0.42;
    // stars
    vec2 g = vec2(d.x / max(-d.z, 0.1), y) * 46.0;
    vec2 i = floor(g);
    float h = hash(i);
    vec2 o = fract(g) - 0.5 - 0.3 * vec2(hash(i + 3.0) - 0.5, hash(i + 7.0) - 0.5);
    c += vec3(0.8, 0.85, 1.0) * step(0.86, h) * smoothstep(0.10, 0.0, length(o)) * (0.5 + 0.5 * sin(u_view.y * 2.0 + h * 90.0)) * smoothstep(0.08, 0.3, y);
    // the sun, cut into stripes
    vec2 s = vec2(d.x / max(-d.z, 0.1), y / max(-d.z, 0.1) - 0.135);
    float r = length(s);
    float size = 0.245 + 0.010 * u_beat.x;
    float cut = smoothstep(0.0, 0.10, fract((s.y - u_view.y * 0.012) * 21.0) - clamp(0.12 - s.y * 1.9, 0.0, 0.62));
    cut = s.y > 0.07 ? 1.0 : cut;
    vec3 sun = mix(vec3(1.0, 0.10, 0.42), vec3(1.0, 0.60, 0.10), smoothstep(-0.18, 0.24, s.y)) * 1.05;
    c = mix(c, sun, smoothstep(0.003, -0.003, r - size) * cut);
    c += vec3(1.0, 0.28, 0.30) * 0.30 * exp(-max(r - size, 0.0) * 9.0) * (0.8 + 0.5 * u_beat.x);
    return c;
}
void main()
{
    vec2 s = (v_uv * 2.0 - 1.0) * vec2(u_view.x, -1.0);
    float cr = cos(u_look.z);
    float sr = sin(u_look.z);
    s = vec2(cr * s.x - sr * s.y, sr * s.x + cr * s.y);
    vec3 d = normalize(vec3(s.x, s.y, -1.85));
    float ct = cos(u_look.y);
    float st = sin(u_look.y);
    d = vec3(d.x, ct * d.y - st * d.z, st * d.y + ct * d.z);
    float cy = cos(u_look.x);
    float sy = sin(u_look.x);
    d = vec3(cy * d.x - sy * d.z, d.y, sy * d.x + cy * d.z);
    vec3 col = vec3(0.0);
    float see = 1.0;
    float low = -0.30;                  // the floor is a mirror
    for (int i = 0; i < 72; i++) {
        float z = 0.55 + (float(i) + u_view.z) * 0.150;
        float t = z / max(-d.z, 0.05);
        vec3 p = u_eye + d * t;
        float under = step(p.y, low);
        float y = abs(p.y - low) + low;
        float u = p.x / 5.2 + 0.5;
        float on = step(0.0, u) * step(u, 1.0);
        float row = (mod(u_view.w - float(i) + 256.0, 128.0) + 0.5) / 128.0;
        vec4 a = texture2D(u_rows, vec2(u, row));
        float h2 = texture2D(u_rows, vec2(u + 0.002, row)).a;
        float h = (a.a - 0.5) * u_beat.z;
        float k = (h2 - a.a) * u_beat.z / (0.002 * 5.2);
        float e = (y - h) / sqrt(1.0 + k * k);
        float w = 0.0042 + t * 0.00095;
        float line = smoothstep(w * 1.7, w * 0.4, abs(e));
        float fade = exp(-float(i) * 0.030) * smoothstep(0.0, 1.0, float(i) + u_view.z);
        vec3 glow = a.rgb * a.rgb * (line * 4.2 + 0.20 * exp(-abs(y - h) * 20.0) + 0.26 * step(e, 0.0) * smoothstep(low, h, y)) * fade;
        col += glow * see * on * mix(1.0, 0.34, under);
        see *= 1.0 - 0.93 * on * step(e, 0.0) * smoothstep(0.0, 1.0, float(i) + u_view.z) * step(0.02, a.r + a.g + a.b) * mix(1.0, 0.75, under);
    }
    vec3 back = sky(vec3(d.x, abs(d.y), d.z));
    if (d.y < 0.0) {
        float t = (low - u_eye.y) / d.y;
        vec3 p = u_eye + d * t;
        vec2 g = abs(fract(vec2(p.x, p.z + u_view.y * 1.5) * 1.35) - 0.5);
        float w = 0.010 + t * 0.0030;
        float grid = max(smoothstep(0.5 - w * 2.2, 0.5, g.x), smoothstep(0.5 - w * 2.2, 0.5, g.y)) * exp(-t * 0.16);
        back = back * 0.32 + vec3(0.55, 0.10, 0.65) * grid * (0.35 + 0.5 * u_beat.y);
    }
    col += back * see;
    col = col / (1.0 + max(max(col.r, col.g), col.b) * 0.28);
    gl_FragColor = vec4(pow(max(col, 0.0), vec3(0.48)), 1.0);
}
