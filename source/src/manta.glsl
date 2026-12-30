// Local coordinates: x runs across the fins, y points toward the mouth,
// z is the height above the back. All dimensions are in scene units.
// Integrate the direction of the fin along its span, keeping the length
// of the leading edge even when a tip curls up during the upstroke.
vec2 mantaFin(float span, float chord, float side, float t, float beat, float glide) {
    float strength = (1.-.81*glide)*(.96+.10*side*sin(.68*t));
    // The leading edge starts the stroke. The trailing edge catches up
    // towards the tip where both edges meet.
    float lag = 1.38*chord*(1.-smoothstep(.48,1.,span));
    float drive = beat - lag - .15*side*sin(.61*t);
    vec2 fin = vec2(0.);
    for (int i=0; i<4; i++) {
        float s = span*(float(i)+.5)*.25;
        float phase = drive - 3.25*s + .48;
        float angle = strength * (1.16*sin(phase) + .10*sin(2.*phase+.3))
                    * smoothstep(.065,.87,s);
        angle += .17*s + .28*s*s*glide;
        fin += vec2(cos(angle),sin(angle));
    }
    return fin*(.25*2.85*span);
}

// One travelling bend from the snout to the end of the tail. Tilt each
// cross section along the slope of the spine, including the dorsal fin.
vec3 mantaBend(vec3 p, float beat, float glide) {
    float weight = 1.-smoothstep(.38,2.38,abs(p.x));
    const float frequency = 1.55;
    float phase = beat - 1.65 + frequency*p.y;
    float height = (.205-.145*glide)*weight;
    float slope = frequency*height*cos(phase);
    p.yz = vec2(p.y,height*sin(phase)) + p.z*normalize(vec2(-slope,1.));
    return p;
}

vec3 mantaPose(vec3 p,float t,float follow,float beat) {
    float turn = sin(.54*follow+.4);
    p.xz = rotate(.10*turn+.04*sin(.93*follow))*p.xz;
    p.xy = rotate(-.415+.10*cos(.54*follow+.4))*p.xy;
    p.yz = rotate(.87+.05*sin(.69*follow))*p.yz;
    p.x += .33+.17*sin(.54*follow);
    p.y += .215+.16*sin(beat-1.65)+.04*cos(.72*follow);
    return p * 1.15;
}

const float companionShare = .024;

// Swim above the port wing and trail it at different distances. A delayed
// response to the ray's turns lets the pair catch up independently.
vec3 mantaCompanion(float swim,out float order,out vec3 color,out float intensity) {
    float index=step(.5,position.x);
    // Map the pair's share of the swarm onto the body and fins, excluding wake.
    float seed=.84*position.z/companionShare;
    float phase=2.3*index;
    float t=swim-.17-.24*index;
    float sway=1.48*t+phase;
    float surge=2.04*t+phase;
    float rise=2.58*t+1.6*index;
    vec3 center=vec3(-1.36-.55*index+.16*sin(sway),
                     -.27-.93*index+.20*sin(surge),
                     1.34-.16*index+.12*sin(rise)+.06*sin(sway));
    vec3 forward=normalize(vec3(.42+.24*cos(sway),1.75+.41*cos(surge),-.47+.31*cos(rise)+.09*cos(sway)));
    vec3 across=normalize(cross(forward,vec3(0.,0.,1.)));
    vec3 up=cross(across,forward);
    float beat=time*(6.5+index)+phase+.43*sin(surge);
    float body;
    vec3 fish=fishBody(abs(2.*position.x-1.),seed,0.,beat,.97+.26*sin(sway),
                       vec3(.11,.48,.62),vec3(.89,.73,.32),vec3(1.,.94,.76),
                       body,color,intensity);
    vec3 p=center+(.59-.095*index)*(forward*fish.x+up*fish.y+across*fish.z);
    color*=(1.34-.38*index)*(.94+.17*sin(rise));
    order=.46+.2*index+.18*body;
    return mantaPose(p,t,t+.45*center.y,mantaBeat(t));
}

vec3 mantaPoint(out float order, out vec3 color, out float intensity) {
    float side = position.x < .5 ? -1. : 1.;
    float u = abs(2.*position.x-1.);
    float v = position.y;
    float seed = position.z;
    float grain = fract(127.73*seed);
    float azimuth = TAU*fract(51.83*seed);
    bool wake = seed > .84;
    float swim = .48*time;
    if (seed < companionShare) return mantaCompanion(swim,order,color,intensity);
    // Evaluate the wing at the moment this particle left the trailing edge.
    float lifetime = 1.13 + .65*grain;
    float age = wake ? fract(v + swim/lifetime) : 0.;
    float t = swim - lifetime*age;
    float beat = mantaBeat(t);
    float glide = smoothstep(.32,.96,sin(.58*t+.8));
    vec3 ice = vec3(.42,.95,1.);
    vec3 blue = vec3(.09,.37,1.);
    vec3 purple = vec3(.56,.21,1.);
    vec3 p;
    intensity = 1.;

    if (seed < .784 || wake) {
        // Broad shoulders taper to swept tips and a concave trailing edge.
        float span = 1. - sqrt(1.-u);
        if (wake) span = .14+.85*u;
        float chord = wake ? 1. : v;
        // The short cephalic fins blend into the head along the leading edge.
        float lobe = smoothstep(.045,.095,span)*(1.-smoothstep(.12,.189,span));
        float front = 1.12 + .16*lobe - .25*smoothstep(.145,.295,span) - 1.24*pow(span,1.52);
        float back = -1.09 + .74*(1.-exp(-5.*span)) + .23*sin(3.14159*span);
        back = mix(back,front,smoothstep(.83,1.,span));
        float y = mix(front,back,chord);
        vec2 fin = mantaFin(span,chord,side,t,beat,glide);
        float profile = sqrt(max(0.,4.*chord*(1.-chord)));
        float thickness = (.075*(1.-span) + .235*exp(-28.*span*span))*profile;
        float surface = grain < .63 ? 1. : -1.;
        p = vec3(side*fin.x,y,fin.y + thickness*(.22+.78*surface));
        p.z += .018*sin(azimuth) - .07*lobe*(1.-smoothstep(0.,.14,chord));
        order = .46*span + .32*chord*(1.-.6*span);

        // Symmetric shoulder markings, luminous borders and travelling veins.
        float mark = abs(chord - (.14+.27*exp(-9.*span)));
        float chevron = (1.-smoothstep(.03,.11,mark))*smoothstep(.01,.06,span)*(1.-smoothstep(.28,.65,span));
        float edge = 1. - smoothstep(.005,.062,min(chord,1.-chord));
        float ray = pow(.5+.5*cos(68.*span + 4.*chord + 1.4*sin(8.*span)),9.);
        float wave = pow(.5+.5*cos(beat-5.*span-3.*chord),5.);
        color = mix(blue,purple,smoothstep(.1,.94,span));
        color = mix(color,ice,max(chevron,edge)*.87);
        color += ray*ice*(.20+.50*wave);
        // Rows of paired spots trace the arch of the back.
        vec2 dots = vec2(17.*span, 8.*chord + 1.8*span + .6*sin(14.*span));
        float spot = 1.-smoothstep(.08,.24,length(fract(dots)-.5));
        color += spot*ice*1.65*smoothstep(.34,.53,chord)*(1.-smoothstep(.6,.9,span));
        color *= (.62+.42*wave+.39*edge+.34*chevron)*(1.-.5*smoothstep(.81,1.,span));
        color += ice*(1.-smoothstep(.012,.06,chord))*(1.-smoothstep(.14,.25,span))*.6;
        // A dark lateral eye lies flush with the skin.
        float eye = length(vec2(span-.162, chord-.055)*vec2(57.,36.));
        color *= .17 + .83*smoothstep(.54,1.,eye);
    } else if (seed < .798) {
        // Dorsal fin at the base of the tail.
        p = vec3(.024*side*grain, -.58-.53*u, .12+.27*v*sin(3.14*u)-.11*u);
        order = .35+.21*u;
        color = ice*.65;
    } else {
        float radius = .048*(1.-u)+.009;
        p = vec3(.22*u*sin(.80*t-2.22*u)+radius*cos(azimuth),
                 -.99-2.2*u, radius*sin(azimuth));
        order = .59+.41*u;
        color = mix(ice,purple,u)*(.73-.27*u);
    }

    // Use the rest position so that a turn travels down the body and
    // detached particles retain the pose they had at the trailing edge.
    float follow = t + .45*p.y;
    p = mantaBend(p,beat,glide);
    if (wake) {
        float spread = .05+.45*age;
        p.y -= age*(1.33+1.36*grain);
        p.x += spread*cos(azimuth+3.*age);
        p.z += spread*sin(azimuth+4.*age);
        intensity = smoothstep(0.,.065,age)*(1.-smoothstep(.25,1.,age));
        color = mix(ice,purple,grain)*1.23;
    }

    return mantaPose(p,t,follow,beat);
}
