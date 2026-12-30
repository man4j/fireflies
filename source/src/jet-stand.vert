uniform float running, mechScale, mechSize, mechLight;
#include <jetAxis>

// A calibrated rim, 120 ticks and a segmented load bar at either end.
vec3 gauge(int n, bool hot, float load, out float strength) {
    float r=hot ? 1.49 : 2.37;
    float turn;
    if (n<1080) {
        turn=float(n)/1080.;
        strength=fract(12.*turn)<.94 ? .67 : 0.;
    } else if (n<1920) {
        int mark=(n-1080)/7;
        turn=float(mark)/120.;
        float size=mark%10==0 ? .19 : mark%5==0 ? .125 : .061;
        r+=.043+size*float((n-1080)%7)/6.;
        strength=.39+3.*size;
    } else {
        float t=float(n-1920)/960.;
        turn=(hot ? .025 : .525)+.45*t;
        r+=.302+.038*position.y;
        float fill=.23+.77*load;
        float tip=1.-smoothstep(.0,.018,abs(t-fill));
        strength=(.13+.92*(1.-smoothstep(fill-.007,fill+.007,t))+tip)
                 *step(.22,fract(t*60.));
    }
    float a=turn*TAU;
    // Keep the inward-facing portion subtle over the blades.
    strength*=hot ? .66 : 1.;
    strength*=mix(.24,1.,smoothstep(-.38,.26,(hot ? 1. : -1.)*sin(a)));
    return vec3(hot ? 3.04 : -4.19,r*cos(a),r*sin(a));
}

void main() {
    int id=gl_VertexID;
    float load=jetThrust();
    vec2 plane=jetScan(jetMotor());
    float scan=plane.x;
    float pulse=plane.y;
    vec3 cyan=vec3(.06,.83,1.), amber=vec3(1.,.51,.12);
    vec3 beam=mix(cyan,amber,smoothstep(-.4,1.1,scan));
    vec3 p, ink;
    float strength, size=1.28;

    if (id<5760) {
        bool hot=id>=2880;
        p=gauge(id%2880,hot,load,strength);
        ink=hot ? amber : cyan;
        if (id%2880>=1920) size=1.69;
    } else if (id<7680) {
        // A thin scanning hoop with a fading, broken echo follows the casing.
        int n=id-5760;
        bool echo=n>=1280;
        float u=echo ? float(n-1280)/640. : float(n)/1280.;
        float a=TAU*u;
        float r=2.41-.72*smoothstep(-3.2,.53,scan)-.36*smoothstep(1.12,3.,scan);
        p=vec3(scan-(echo ? .23 : 0.),r*cos(a),r*sin(a));
        float highlight=pow(.5+.5*cos(3.*a-jetMotor()*4.),14.);
        ink=mix(beam,frost,.65*highlight);
        strength=pulse*(.74+.93*highlight);
        if (echo) strength*=.44*step(.41,fract(36.*u));
        size=1.62+1.03*highlight;
    } else {
        // Graduated rails and moving chevrons track the two edges of the scan.
        float side=id<8640 ? -1. : 1.;
        int n=id%960;
        ink=mix(steel,aqua,.23);
        float x, y=2.55;
        size=1.52;
        if (n<560) {
            x=mix(-4.,4.875,float(n)/559.);
            strength=.64;
        } else if (n<920) {
            int tick=(n-560)/5;
            bool major=tick%8==0 || tick==71;
            x=-4.+float(tick)*.125;
            y+=(major ? .142 : .065)*float(n%5)/4.;
            strength=major ? 1.15 : .55;
        } else {
            float t=float(n-920)/20.-1.;
            x=scan+.12*t;
            y-=.23-.13*abs(t);
            strength=pulse;
            ink=beam;
        }
        p=vec3(x,y*side,0.);
        float flash=pulse*(1.-smoothstep(.0,.68,abs(scan-x)));
        ink=mix(ink,beam,flash);
        strength*=.7+.61*flash;
    }

    vec4 view=modelViewMatrix*vec4(jetPose(p)*mechScale,1.);
    view.z=-7.+(view.z+7.)*.32;
    gl_Position=projectionMatrix*view;
    float depth=clamp(7./-view.z,.45,1.8);
    halo=1.+3.*glow;
    tint=ink*mechLight*(.54+.29*position.z)*depth;
    opacity=strength*smoothstep(.71,.99,assembly);
    gl_PointSize=halo*max(1.,mechSize*size*depth);
}
