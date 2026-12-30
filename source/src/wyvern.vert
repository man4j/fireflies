uniform sampler2D pose;
uniform vec3 center;
uniform float breathPhase;
uniform float transparency,zoom;
attribute vec4 face;

vec4 vertexAt(float index) {
    int i=int(index);
    return texelFetch(pose,ivec2(i%256,i/256),0);
}

void main() {
    float u=position.x, v=position.y, id=position.z;
    vec4 a=vertexAt(face.x), b=vertexAt(face.y), c=vertexAt(face.z);
    vec4 samplePoint=mix(a,mix(b,c,anchor.y),sqrt(anchor.x));
    float pointSize=pointScale;
    float gain=bodyBrightness*exposure;
    const float distanceToCenter=7.;
    vec3 p=(samplePoint.xyz-center)*zoom;
    vec3 n=normalize(cross(b.xyz-a.xyz,c.xyz-a.xyz));
    vec3 normal=normalMatrix*n;
    float rim=1.-abs(normal.z);
    float key=max(0.,dot(normal,vec3(-.57,.79,.24)));
    int word=int(face.w);
    vec3 rgb=vec3(word>>11,(word>>5)&63,word&31)/vec3(31.,63.,31.);
    float light=fract(id*251.73);
    vec3 color;
    vec3 ice=mix(vec3(.18,.65,1.),vec3(.56,.32,1.),smoothstep(-.8,.7,normal.x));
    float ember=smoothstep(.03,.24,rgb.r-rgb.b);
    color=ice*(.35+.64*key+.56*rim*rim+.42*rgb.b);
    color=mix(color,vec3(1.,.32,.08)*(.62+rgb.r),ember);
    color=mix(color,vec3(1.,.095,.26)*1.24,smoothstep(.02,.22,rgb.r-rgb.g)*(1.-ember));
    color*=.61;
    if(rgb.r>.83) color=vec3(2.5,1.34,.4);
    // Warm reflection below the wings and a brief glow on the jaw.
    float firelight=max(0.,-n.y)*(.105+.03*sin(5.3*time+3.*p.x));
    float exhale=smoothstep(-.16,.35,breathPhase)*(1.-smoothstep(1.48,2.4,breathPhase));
    vec3 lip=(vertexAt(4120.).xyz-center)*zoom;
    color+=vec3(1.,.28,.045)*(firelight+1.25*exhale*(1.-smoothstep(.03,.27,length(p-lip))));
    color*=mix(.035+.34*transparency,1.,smoothstep(-.12,.14,normal.z));
    bool loose=id<.06;
    if(loose) {
        float phase=TAU*u+time*1.6;
        p+=n*(.04+.3*v)+vec3(.12*cos(phase),.15*sin(phase),-.1*v);
        vec3 mote=vec3(.32,.68,1.);
        color=mote*(.21+.13*cos(phase));
    }
    p*=bodyScale;
    float arrival=1.;
    if(assembly<1.) {
        vec3 start=freeSwarm(time*.32+.75,id,smoothstep(.83,1.,id));
        p=orderedFlight(start,p,samplePoint.w,arrival);
    }
    vec4 view=modelViewMatrix*vec4(p,1.);
    view.z=mix(view.z,-7.+(view.z+7.)*.48*7./(13.*bodyScale),arrival);
    gl_Position=projectionMatrix*view;
    float depth=clamp(distanceToCenter/-view.z,.45,1.8);
#ifdef DEPTH_PASS
    if(loose || arrival<.97) gl_Position=vec4(2.,2.,2.,1.);
    else {
        float z=view.z-.026*distanceToCenter/13.;
        gl_Position.z=(projectionMatrix*vec4(view.xy,z,1.)).z*view.z/z;
    }
    gl_PointSize=max(2.,pointSize*6.*depth);
    return;
#endif
    tint=color*gain*(.32+.54*light)*depth;
    halo=1.+2.75*glow;
    opacity=1.;
#ifdef BEHIND_SURFACE
    opacity=transparency;
#endif
    float size=max(1.,pointSize*(1.12+.92*light)*depth*.89);
    blendFreeLight(p,arrival,depth,size);
    gl_PointSize=halo*size;
}
