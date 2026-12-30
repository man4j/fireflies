uniform float runeSteps, bodyScale, bodyBrightness, pointScale;

void main() {
    float index=floor(position.z);
    float slot=mod(index,7.);
    float side=index<7. ? -1. : 1.;
    float t=fract(position.z);
    bool arc=gl_VertexID%384>=256;
    vec3 seed=fract(float(gl_VertexID+1)*vec3(.1031,.11369,.13787));
    seed+=dot(seed,seed.yzx+33.33);
    seed=fract((seed.xxy+seed.yzz)*seed.zyx);

    // One mirrored pair per footfall, drawn stroke by stroke from the base up.
    float elapsed=runeSteps-slot;
    float age=mod(elapsed,7.);
    float front=age-.59*t;
    float rise=smoothstep(0.,.21,front);
    float scatter=smoothstep(3.7,6.5,age+1.24*seed.x);
    float light=1.-smoothstep(.15,1.6,front);
    float angle=(slot-3.)*.342+.044*sin(.65*runeSteps+.55*slot);
    float radius=1.13+.08*smoothstep(0.,5.,age);
    vec2 glyph=.025*position.xy;
    if (arc) {
        angle+=(t-.5)*.331;
        radius-=.19+.047*step(.74,seed.x);
        glyph=vec2(0.);
    }
    vec2 center=radius*vec2(side*cos(angle),sin(angle));
    // Fit the outer strokes within the portrait frame at the runes' depth.
    float halfWidth=(7.+1.23*2.02*7./13.)/(projectionMatrix[0][0]*2.02*bodyScale);
    center.x*=min(1.13,(.94*halfWidth-.12)/1.21);
    vec3 p=vec3(center+rotate(-.27*side*angle)*glyph,-1.23);
    p+=.011*(seed-.5);
    // Lift individual flecks clear of the stroke as it fades.
    p+=scatter*vec3(.38*(seed.z-.5)+.1*side,.17+.45*seed.y,-.48*seed.x);
    p.y-=.07*(1.-rise);
    p.xz=rotate(.38)*p.xz;
    vec4 view=modelViewMatrix*vec4(p*(2.02*bodyScale),1.);
    view.z=-7.+(view.z+7.)*7./(13.*bodyScale);
    gl_Position=projectionMatrix*view;

    vec3 gold=vec3(1.,.69,.29), rose=vec3(1.,.13,.37), iris=vec3(.39,.14,1.);
    vec3 ink=mix(rose,iris,smoothstep(.72,4.,age));
    float sparkle=pow(max(0.,cos(4.*runeSteps+TAU*seed.y)),12.);
    tint=mix(ink,gold,light)*(.73+.67*seed.z+.6*sparkle)*bodyBrightness*exposure;
    opacity=step(0.,elapsed)*rise*(1.-scatter)*smoothstep(.82,1.,assembly);
    opacity*=arc ? .37+.33*light : .78+.22*light;
    halo=1.+3.6*glow;
    float size=arc ? 1.13 : 1.36+.51*seed.x+.49*light;
    gl_PointSize=halo*max(1.,pointScale*size*7./-view.z);
}
