// The light on models made of cubes: a stage at night with eight lamps, or a sunny day with shadows
precision highp float;
varying vec3 v_pos;
varying vec3 v_ray;
varying vec3 v_normal;
varying vec4 v_color;
varying vec2 v_extra;
varying vec3 v_sun;
uniform sampler2D u_map;            // the shadows, or the picture on the wall
uniform vec4 u_job;                 // 0 on the stage, 1 in the sun, 2 depth for the shadows, 3 floor, 4 water, 5 beam of light, 6 wall of lamps, 7 sky; time; how bright; the sizes of a shadow point
uniform vec4 u_tint;                // the colour it wears, how much it glows
uniform vec4 u_lamp[8];             // on the stage: where, how strong
uniform vec4 u_lamp_color[8];
uniform vec4 u_back;                // the light of the wall; in the sun: the colour far away, and how thick the air is
uniform vec4 u_sun;                 // where the sun is, how strong
uniform vec4 u_wave;                // in the sun: the place from which the colours come back, and how far they are
uniform vec4 u_gray;                // how much colour there is beyond and within; how red; how dark

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
vec3 stage(vec3 p, vec3 n, vec3 col, float open) {
    vec3 axis = normalize(vec3(0.0, 1.0, 0.30));
    vec3 to = normalize(v_ray);
    vec3 sum = vec3(0.045, 0.035, 0.10) * (0.7 + 0.5 * n.y) * open;
    vec3 gloss = vec3(0.0);
    for (int i = 0; i < 8; i++) {
        vec3 l = normalize(u_lamp[i].xyz - p);
        float cone = smoothstep(0.935, 0.972, dot(l, axis)) * u_lamp[i].w;
        sum += u_lamp_color[i].rgb * cone * (max(dot(n, l), 0.0) * 1.5 + 0.10) * (0.35 + 0.65 * open);
        gloss += u_lamp_color[i].rgb * cone * pow(max(dot(n, normalize(l - to)), 0.0), 24.0);
    }
    // the audience's side is lit a little, the wall behind makes bright edges
    sum += vec3(0.52, 0.46, 0.58) * max(dot(n, normalize(vec3(-0.45, 0.35, 0.85))), 0.0) * open;
    float edge = pow(1.0 - max(dot(n, -to), 0.0), 2.0);
    sum += u_back.rgb * (max(-n.z, 0.0) * 1.2 + max(n.y, 0.0) * 0.35 + edge * 0.25) * open;
    return col * sum + gloss * 0.22;
}
float depth(vec2 u) { vec4 c = texture2D(u_map, u); return dot(c.rgb, vec3(1.0, 1.0 / 255.0, 1.0 / 65025.0)); }
float shadow() {
    vec2 u = vec2(v_sun.x, -v_sun.y) * 0.5 + 0.5;
    float z = v_sun.z + 0.5 - 0.0012;
    float sum = 0.0;
    for (int i = 0; i < 9; i++) {
        float k = float(i);
        float y = floor(k / 3.0);
        vec2 e = vec2(k - y * 3.0, y) - 1.0;
        sum += step(z, depth(u + e * u_job.w * 0.9));
    }
    sum /= 9.0;
    vec2 a = abs(v_sun.xy);
    return mix(sum, 1.0, smoothstep(0.90, 0.99, max(a.x, a.y)));
}
vec3 sky(vec3 d) {
    float y = max(d.y, 0.0);
    vec3 c = mix(vec3(0.86, 0.72, 0.58), vec3(0.10, 0.34, 0.86), smoothstep(-0.02, 0.36, y));
    float s = max(dot(d, u_sun.xyz), 0.0);
    c += vec3(1.0, 0.75, 0.4) * (pow(s, 900.0) * 3.0 + 0.30 * pow(s, 24.0));
    return c;
}
vec3 colors(vec3 c, vec3 p) {
    // the world is gray until its music is back
    float in_it = smoothstep(u_wave.w, u_wave.w - 2.5, length(p.xz - u_wave.xz));
    float ring = smoothstep(2.0, 0.0, abs(length(p.xz - u_wave.xz) - u_wave.w)) * step(0.01, u_wave.w) * smoothstep(60.0, 20.0, u_wave.w);
    float g = dot(c, vec3(0.30, 0.55, 0.15));
    vec3 o = mix(vec3(g * 0.80, g * 0.86, g * 1.0) * 0.85, c, mix(u_gray.x, u_gray.y, in_it));
    o += ring * vec3(1.0, 0.85, 0.5) * 0.55;
    o = mix(o, vec3(1.5, 0.35, 0.30) * dot(o, vec3(0.33)), u_gray.z);
    return o * (1.0 - u_gray.w);
}
void main()
{
    vec3 col = mix(v_color.rgb * u_tint.rgb, v_color.rgb, v_color.a);
    col *= col;
    vec3 n = normalize(v_normal);
    vec3 c = vec3(0.0);
    float a = 1.0;
    if (u_job.x < 0.5) {
        c = stage(v_pos, n, col, v_extra.x) * u_job.z + col * (v_extra.y + u_tint.a) * 2.2;
    }
    else if (u_job.x < 1.5) {
        float sun = max(dot(n, u_sun.xyz), 0.0);
        sun *= shadow();
        vec3 light = vec3(1.0, 0.84, 0.62) * sun * u_sun.w + mix(vec3(0.20, 0.17, 0.22), vec3(0.36, 0.46, 0.66), n.y * 0.5 + 0.5) * v_extra.x;
        c = col * light + col * (v_extra.y + u_tint.a) * 1.8;
        float far = length(v_ray);
        c = mix(u_back.rgb, c, exp(-far * far * u_back.a));
        c = colors(c, v_pos);
    }
    else if (u_job.x < 2.5) {
        float z = clamp(v_sun.z + 0.5, 0.0, 0.9999);
        vec3 e = fract(z * vec3(1.0, 255.0, 65025.0));
        gl_FragColor = vec4(e - vec3(e.yz, 0.0) * vec3(1.0 / 255.0, 1.0 / 255.0, 0.0), 1.0);
        return;
    }
    else if (u_job.x < 3.5) {
        vec2 g = abs(fract(v_pos.xz / 12.0) - 0.5);
        float line = smoothstep(0.485, 0.495, max(g.x, g.y));
        c = stage(v_pos, vec3(0.0, 1.0, 0.0), vec3(0.085, 0.078, 0.120) * (1.0 - 0.5 * line), 1.0);
        float e = 1.0 - max(-normalize(v_ray).y, 0.0);
        a = mix(0.80, 0.42, e * e) + 0.1 * line;
    }
    else if (u_job.x < 4.5) {
        float t = u_job.y;
        vec2 p = v_pos.xz;
        float h = noise(p * 1.3 + vec2(t * 0.7, t * 0.3)) + 0.5 * noise(p * 3.1 - vec2(t * 0.9, 0.0));
        float h2 = noise(p * 1.3 + vec2(t * 0.7 + 0.12, t * 0.3)) + 0.5 * noise(p * 3.1 - vec2(t * 0.9 - 0.12, 0.0));
        float h3 = noise(p * 1.3 + vec2(t * 0.7, t * 0.3 + 0.12)) + 0.5 * noise(p * 3.1 - vec2(t * 0.9, -0.12));
        vec3 m = normalize(vec3(h - h2, 0.55, h - h3));
        vec3 d = normalize(v_ray);
        vec3 r = reflect(d, m);
        r.y = abs(r.y);
        float f = 0.06 + 0.94 * pow(1.0 - max(dot(m, -d), 0.0), 4.0);
        c = mix(vec3(0.02, 0.22, 0.30), sky(r), f) + vec3(1.0, 0.8, 0.5) * pow(max(dot(r, u_sun.xyz), 0.0), 180.0);
        float far = length(v_ray);
        c = mix(u_back.rgb, c, exp(-far * far * u_back.a));
        c = colors(c, v_pos);
    }
    else if (u_job.x < 5.5) {
        float k = v_extra.x;
        float fog = 0.65 + 0.35 * noise(v_pos.xy * 0.11 + vec2(u_job.y * 0.35, -u_job.y * 0.2));
        gl_FragColor = vec4(u_tint.rgb * exp(-k * k * 4.5) * v_extra.y * fog * u_tint.a, 1.0);
        return;
    }
    else if (u_job.x < 6.5) {
        vec2 u = v_extra;
        vec2 dot2 = fract(u * vec2(256.0, 64.0)) - 0.5;
        vec3 m = texture2D(u_map, (floor(u * vec2(256.0, 64.0)) + 0.5) / vec2(256.0, 64.0)).rgb;
        c = (m * m * 1.5 + vec3(0.004, 0.004, 0.010)) * smoothstep(0.50, 0.28, length(dot2)) * u_job.z * 1.5;
    }
    else {
        c = colors(sky(normalize(v_ray)), u_wave.xyz + vec3(u_wave.w * 0.5 + 12.0, 0.0, 0.0));
    }
    c = c / (1.0 + max(max(c.r, c.g), c.b) * 0.30);
    gl_FragColor = vec4(pow(max(c, 0.0), vec3(0.48)), a);
}
