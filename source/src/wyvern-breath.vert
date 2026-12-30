uniform sampler2D mouthPath;
uniform vec3 center;
uniform float zoom, bodyScale, bodyBrightness, pointScale, breathTime, breathPhase, period;

vec3 mouthPoint(int vertex, int frame, float blend) {
    vec3 a=texelFetch(mouthPath,ivec2(vertex,frame),0).xyz;
    vec3 b=texelFetch(mouthPath,ivec2(vertex,frame+1),0).xyz;
    return (mix(a,b,blend)-center)*zoom;
}

void main() {
    // Each spark retains the jaw position and aim it had on emission.
    float u=position.x, v=position.y, w=position.z;
    float grain=fract(w*211.7);
    float lifetime=.52+.35*grain;
    float age=fract(u+breathTime/lifetime);
    float birth=breathTime-lifetime*age;
    float frame=fract(birth/period)*float(textureSize(mouthPath,0).y-1);
    int f=int(frame);
    vec3 root=mouthPoint(0,f,fract(frame));
    vec3 tongue=mouthPoint(1,f,fract(frame));
    vec3 lip=mouthPoint(2,f,fract(frame));
    vec3 source=mix(tongue,lip,.46);
    vec3 forward=normalize(tongue-root+.44*(lip-tongue));

    // Heat reaches the tip after the mouth has already closed.
    float cycle=breathPhase-lifetime*age;
    float power=smoothstep(0.,.42,cycle)*(1.-smoothstep(1.48,2.24,cycle));
    float angle=TAU*v+.83*sin(8.*birth)+2.6*age;
    float jet=.95+.09*sin(11.*birth)+.045*cos(19.*birth);
    float distanceAlong=age*(1.47+.93*grain+.2*cos(angle*3.))*jet*(.55+.45*power);
    float wave=sin(angle*3.+birth*13.+age*4.);
    float radius=.019+distanceAlong*(.045+.15*sqrt(w))*(1.+.41*wave+.2*cos(angle*5.));
    vec2 spread=radius*vec2(cos(angle),sin(angle));
    spread+=age*vec2(.18*sin(8.7*birth)+.08*cos(17.*birth),.13*cos(7.5*birth));
    spread+=.095*age*sin(spread.yx*18.+distanceAlong*7.-breathTime*12.);

    // Keep the root at the same compressed depth as the animated mouth.
    // The jet then dives toward the bottom of the lens as the camera orbits.
    vec4 view=modelViewMatrix*vec4(source*bodyScale,1.);
    view.z=-7.+(view.z+7.)*.48*7./(13.*bodyScale);
    vec2 jaw=(mat3(modelViewMatrix)*forward).xy;
    float travel=.47*distanceAlong;
    float approach=smoothstep(0.,1.16,travel);
    float range=mix(-view.z,1.35,approach);
    vec2 low=(vec2(0.,-.94)+projectionMatrix[2].xy)/vec2(projectionMatrix[0][0],projectionMatrix[1][1]);
    vec2 ray=mix(view.xy/-view.z,low,travel*(1.55-.55*travel));
    ray+=jaw*.10*travel*(1.-approach);
    view.xy=range*ray+.74*bodyScale*spread;
    view.z=-range;

    float heat=1.-age-.32*w+.16*wave;
    vec3 color=mix(vec3(1.,.026,.003),vec3(1.48,.33,.017),smoothstep(.04,.53,heat));
    color=mix(color,vec3(1.35,1.05,.48),smoothstep(.52,.93,heat));
    gl_Position=projectionMatrix*view;
    float depth=min(7./range,3.8);
    halo=1.+3.35*glow;
    tint=color*bodyBrightness*(.34+.42*grain)*min(depth,1.45);
    opacity=smoothstep(.75,.99,assembly)*power*smoothstep(0.,.05,age)
            *(1.-smoothstep(.38+.26*grain,1.,age));
    gl_PointSize=halo*max(1.,pointScale*(1.15+grain+.51*age)*depth);
}
