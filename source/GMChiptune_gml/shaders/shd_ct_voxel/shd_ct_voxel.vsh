// Models made of cubes, with a camera of their own (scr_ct_scenes)
attribute vec3 in_Position;
attribute vec3 in_Normal;
attribute vec4 in_Colour;           // alpha 0: takes the colour of the one who wears it
attribute vec2 in_TextureCoord;     // how open the place is, how much it glows
uniform vec4 u_place;               // where, how large
uniform vec4 u_turn;                // cosine and sine of its turn, how flat, how far it leans
uniform vec4 u_eye;                 // the camera, 1 = looks straight without getting smaller (for the shadows)
uniform vec3 u_right;
uniform vec3 u_up;
uniform vec3 u_ahead;
uniform vec4 u_lens;                // across, up, near, far
uniform vec4 u_mirror;              // 1, or -1 for the picture in the floor
uniform vec3 u_sun_at;              // what the shadow picture looks at
uniform vec3 u_sun_right;
uniform vec3 u_sun_up;
uniform vec3 u_sun_ahead;
uniform vec3 u_sun_lens;
varying vec3 v_pos;
varying vec3 v_ray;
varying vec3 v_normal;
varying vec4 v_color;
varying vec2 v_extra;
varying vec3 v_sun;
void main()
{
    float wide = 1.0 / sqrt(max(u_turn.z, 0.1));
    vec3 p = in_Position * vec3(wide, u_turn.z, wide) * u_place.w;
    p.x += p.y * u_turn.w;
    p = vec3(u_turn.x * p.x + u_turn.y * p.z, p.y, u_turn.x * p.z - u_turn.y * p.x) + u_place.xyz;
    vec3 n = in_Normal;
    n = vec3(u_turn.x * n.x + u_turn.y * n.z, n.y, u_turn.x * n.z - u_turn.y * n.x);
    v_pos = p;
    v_normal = n;
    v_color = in_Colour;
    v_extra = in_TextureCoord;
    vec3 s = p + n * 0.05 - u_sun_at;
    v_sun = vec3(dot(s, u_sun_right) * u_sun_lens.x, dot(s, u_sun_up) * u_sun_lens.y, dot(s, u_sun_ahead) * u_sun_lens.z);
    p.y *= u_mirror.x;
    vec3 q = p - u_eye.xyz;
    v_ray = q;
    vec3 c = vec3(dot(q, u_right), dot(q, u_up), dot(q, u_ahead));
    if (u_eye.w > 0.5) gl_Position = vec4(c.x * u_lens.x, c.y * u_lens.y, c.z * u_lens.z + 0.5, 1.0);
    else gl_Position = vec4(c.x * u_lens.x, c.y * u_lens.y, (c.z - u_lens.z) * u_lens.w / (u_lens.w - u_lens.z), c.z);
}
