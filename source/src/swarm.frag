uniform float glow;
varying vec3 tint;
varying float halo, opacity;
void main() {
    vec2 d = (gl_PointCoord - .5) * 2.;
    float r2 = dot(d,d);
    float core = 1. - smoothstep(.0,1.,r2*halo*halo);
    float aura = glow * .11 * (1. - smoothstep(0.,1.,r2));
    gl_FragColor = vec4(tint, (core + aura)*opacity);
}
