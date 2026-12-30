// Each fish owns a stable slice of the seed range. Only the local
// coordinates vary between particles in a slice.
const float fishCount = 60.;

vec3 schoolPath(float t, float rank, vec2 lane, float phase) {
    // Stretch a travelling shoal into a ring, then fork around the centre.
    float ring = smoothstep(-.82,.82,cos(.35*t+.40));
    float split = smoothstep(-.1,.95,sin(.35*t-.65));
    float a = schoolSpeed*t + 2.92 - (rank-.5)*(4.58+1.56*ring);
    a += .038*sin(1.37*t+phase) - .08*sin(2.*a);
    float x = sin(a), z = cos(a);
    float width = .73+.27*sin(3.14159*rank);
    float spread = .66*width*(1.-.39*split);
    float r = 2.64 + spread*lane.x;
    float wave = .59*sin(2.*a-.4*t)+.18*cos(3.*a+.55*t);
    float y = mix(wave,1.02*z+.11*sin(2.*a+.63*t),ring);
    y += spread*lane.y + .063*sin(1.63*t+phase);
    y += .72*split*sign(lane.y)*z*z;
    y -= .12*ring*z*z;
    y *= 1.-.13*smoothstep(.95,1.95,abs(y));
    return vec3(r*x,y,(1.03+.72*lane.x+.08*sin(.63*t+phase))*z);
}

// Local fish frame shared by the shoal and the manta's companions.
// +X is the swimming direction and +Y points toward the dorsal fin.
vec3 fishBody(float u,float seed,float age,float beat,float roll,
              vec3 back,vec3 flank,vec3 silver,
              out float body,out vec3 color,out float intensity) {
    float v = position.y;
    float grain = fract(127.73*seed);
    bool wake = seed > .84;
    float side = v < .5 ? -1. : 1.;
    float h = abs(v*2.-1.);
    float s;
    vec3 p;
    intensity = 1.;

    if (seed < .57) {
        // Deep, laterally compressed body with an iridescent stripe.
        s = .685*u;
        float a = 3.14159*(h-.5);
        float y = sin(a);
        float r = sqrt(max(0.,4.*u*(1.-u)))*(1.19-.74*u)+.14*u;
        p = vec3(.46-s,.130*r*y,.066*side*r*cos(a));
        float stripe = abs(y-.14*sin(5.*u));
        color = mix(flank,back,smoothstep(.04,.65,y));
        color = mix(color,silver,.54*smoothstep(.25,1.,-y));
        color += 1.2*silver*(1.-smoothstep(.045,.22,stripe));
        color *= .53+.40*smoothstep(.18,.92,grain);
        float eye = length(vec2((u-.17)*5.,y-.15));
        color *= .05+.95*smoothstep(.17,.30,eye);
    } else if (seed < .735) {
        // The two lobes of the forked tail sweep back from a narrow joint.
        s = .664+u*(.14+.24*h);
        p = vec3(.46-s,side*(.018+.199*u)*h,.014*(grain-.5));
        color = mix(back,flank,.23+.77*h)*(.58+.42*grain+.93*smoothstep(.73,1.,h));
    } else if (!wake) {
        float rise = 1.-sqrt(u);
        s = .20+.21*rise+.24*(1.-rise)*h;
        p = vec3(.46-s,side*(.084+.095*rise)*(side < 0. ? .81 : 1.),.015*(grain-.5));
        color = mix(back,flank,rise)*.44;
    } else {
        // Drifting sparks stream off the flanks and linger behind the tail.
        float angle = TAU*v + 1.8*age;
        s = .23+.74*age;
        float spread = .17+.25*age*grain;
        p = vec3(.46-s,spread*sin(angle),spread*cos(angle));
        intensity = smoothstep(0.,.11,age)*(1.-smoothstep(.27,1.,age));
        color = mix(flank,back,grain)*1.12;
    }

    body = min(s,1.);
    p.z += (.011+.123*body*body)*sin(beat-4.68*body);
    p.yz = rotate(roll+.13*sin(beat-2.*body))*p.yz;
    return p;
}

vec3 schoolPoint(out float order, out vec3 color, out float intensity) {
    float index = min(floor(position.x*fishCount),fishCount-1.);
    float rank = index/(fishCount-1.);
    float u = fract(position.x*fishCount);
    float seed = position.z;
    float grain = fract(127.73*seed);
    float phase = TAU*fract(index*.75487766+.17);
    float size = fract(index*.41421356+.92);
    // Widen the size range while keeping the mean length near .66.
    float fishScale = .44+.40*size+.105*smoothstep(.78,.99,size);
    float theta = 2.454*index;
    vec2 lane = sqrt(fract(index*.791+.27))*vec2(cos(theta),sin(theta));
    // Evaluate the wake on the path the fish has already travelled.
    bool wake = seed > .84;
    float age = wake ? fract(u + time/(.78+.68*grain)) : 0.;
    float t = time - .59*age;
    vec3 center = schoolPath(t,rank,lane,phase);
    vec3 forward = normalize(schoolPath(t+.10,rank,lane,phase)-center);
    vec3 across = normalize(cross(forward,vec3(0.,1.,0.)));
    vec3 up = cross(across,forward);

    float beat = t*(7.35-2.20*size)+phase;
    // Keep the colours stable as the shoal changes formation.
    float hue = fract(index*.29017+.89);
    float warm = smoothstep(.73,.85,hue);
    float pearl = smoothstep(.11,.72,hue);
    vec3 back = mix(vec3(.05,.49,.43),vec3(.38,.31,.53),pearl);
    vec3 flank = mix(vec3(.23,.96,.72),vec3(.81,.77,.94),pearl);
    back = mix(back,vec3(.97,.27,.11),warm);
    flank = mix(flank,vec3(1.,.57+.24*phase/TAU,.21),warm);
    vec3 silver = mix(vec3(.85,1.,.95),vec3(1.,.89,.63),warm);
    float body;
    vec3 p = fishBody(u,seed,age,beat,.25*sin(.89*t-4.*rank),back,flank,silver,body,color,intensity);
    float flash = pow(.5+.5*cos(1.64*time-14.*rank+phase*.18),6.);
    // Smaller fish concentrate the same number of particles into less area.
    color *= (.78+.46*flash)*(1.18-.32*center.z)*fishScale/.66;
    order = .80*rank+.20*body;
    if (wake) order = mix(.34,order,intensity);
    return center + fishScale*(forward*p.x+up*p.y+across*p.z);
}
