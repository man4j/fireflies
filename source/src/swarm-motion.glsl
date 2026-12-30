uniform float brightness, time, twist, glow, scale, exposure;
varying vec3 tint;
varying float halo, opacity;

mat2 rotate(float a) {
    float c = cos(a), s = sin(a);
    return mat2(c,s,-s,c);
}

uniform float assembly;
uniform int pathMode;

const float TAU = 6.2831853;

// Use the same path in reverse when scrubbing toward the fully formed creature.
vec3 orderedFlight(vec3 swarm, vec3 anchor, float order, out float arrival) {
    // The tail leaves first and travels longest. Neighbouring particles overlap
    // in flight, so the detached points form a continuous wake.
    float delay = .43*order + .04*fract(position.z*71.37);
    float duration = .24 + .29*order;
    arrival = smoothstep(delay, delay + duration, assembly);
    if (arrival >= 1.) return anchor;
    if (arrival <= 0.) return swarm;

    float loose = 1. - arrival;
    float arc = 4.*arrival*loose;
    float phase = TAU*position.x + time*.56;
    vec3 p = mix(anchor,swarm,loose);
    // Bend the particle's own trajectory without collecting it at a remote hub.
    if (pathMode == 0) {
        p.xy = rotate(arc*.92)*p.xy;
        p.z += arc*.46*sin(phase);
    } else if (pathMode == 1) {
        p.yz += arc*.62*vec2(cos(phase),sin(phase));
    } else {
        float angle = TAU*floor(position.x*6.)/6. + time*.48 + 1.7*loose;
        p += arc*vec3(.58*cos(angle)-.55,.47*sin(angle)-.18,.4*sin(angle*2.));
    }
    return p;
}


vec3 freeSwarm(float t, float id, float dust) {
    float phase = position.x * 6.2831853;
    float r = sqrt(-2. * log(max(.00001, position.y)));
    float a = phase + t * (.43 + .12 * id);
    float u = r * cos(a);
    float v = r * sin(a);
    float w = sin(6.2831853 * id + t * .7);
    vec3 p = vec3(1.46 * u, .54 * v, .13 * w);
    p += dust * vec3(w, 1.6 * sin(phase + id*373.), 1.2 * cos(id*187.));

    // Fold a ribbon into a moving volume with a sequence of smooth twists.
    float k = twist * 1.54;
    p.yz = rotate(k * (1.55*p.x + 1.8*sin(p.x*1.35-t)) + .6*t) * p.yz;
    p.y += .48 * sin(1.9*p.x + 1.3*t + p.z) + .25*sin(2.4*p.z-t);
    p.z += .63 * cos(p.x - t*.9 + p.y);
    p.xy = rotate(k * (1.45*exp(-.65*dot(p.xy,p.xy)) - .5 + .32*sin(t+p.z))) * p.xy;
    p.yz = rotate(.5*sin(t*.71+p.x)) * p.yz;
    p.y += .28 * sin(2.*p.x - t*1.6) + .24*p.x;
    p += .029 * sin(vec3(id*178., id*199., id*349.) + t*2. + p.zxy);

    return p;
}

// Both scenes use the same light and point size while the particles are free.
void swarmLight(vec3 p,float t,float id,float dust,float depth,out float light,out float size) {
    float h = smoothstep(-2.6,2.4,p.x + .55*p.y + .68*p.z + .5*sin(t));
    vec3 cold = mix(vec3(.12,.54,1.),vec3(.47,.28,1.),smoothstep(.0,.45,h));
    vec3 warm = mix(vec3(1.,.28,.6),vec3(1.,.64,.42),smoothstep(.66,1.,h));
    light = fract(id*59.13);
    size = .74 + .97 * light + 1.28 * pow(light,16.);
    tint = mix(cold, warm, smoothstep(.45,.86,h));
    tint = mix(tint, vec3(1.),.36*pow(light,6.));
    tint *= brightness * exposure * (.42 + .48*light) * depth * (1. - .62*dust);
}
