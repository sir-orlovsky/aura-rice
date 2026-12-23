#version 320 es
// @duration 0.95
precision highp float;
in vec2 v_texcoord;
out vec4 fragColor;
uniform sampler2D tex;
uniform vec2 surface_size;
uniform vec4 window_rect;
uniform float progress;
uniform float seed;
float hash(vec2 p) {
    return fract(sin(dot(p,vec2(127.1,311.7))+seed*29.0)*43758.5453);
}
void main() {
    float t=clamp(progress,0.0,1.0);
    if(t>=0.999) { fragColor=vec4(0); return; }
    vec2 rect=max(window_rect.zw,vec2(0.0001));
    vec2 local=(v_texcoord-window_rect.xy)/rect;
    vec2 pixels=max(surface_size*rect,vec2(1));
    vec2 cells=max(pixels/13.0,vec2(4));
    vec2 pitch=pixels/cells;
    // Invert only the broad upward lift and outward expansion. Each flake
    // then has its own velocity, flutter, rotation and lifetime.
    float lift=t*0.16+t*t*0.22;
    float expansion=1.0+0.85*t;
    vec2 base=vec2(0.5+(local.x-0.5)/expansion,local.y+lift);
    vec2 origin=floor(base*cells);
    vec4 cloud=vec4(0);
    for(int y=-1;y<=1;y++) {
        for(int x=-4;x<=4;x++) {
            vec2 cell=origin+vec2(float(x),float(y));
            vec2 center=(cell+0.5)/cells;
            if(any(lessThan(center,vec2(0))) || any(greaterThan(center,vec2(1)))) continue;
            float r=hash(cell), r2=hash(cell+7.3), r3=hash(cell+23.8);
            vec2 destination=center;
            destination.x=0.5+(center.x-0.5)*expansion;
            destination.y-=lift;
            destination+=vec2((r-0.5)*84.0*t + sin(t*9.0+r2*6.283)*6.0*t,
                              (r2-0.5)*10.0*t)/pixels;
            vec2 delta=(local-destination)*pixels;
            float angle=(r3-0.5)*t*11.0;
            delta=mat2(cos(angle),-sin(angle),sin(angle),cos(angle))*delta;
            float radius=mix(2.5,5.5,r3)*(1.0-smoothstep(0.35+r*0.2,0.95,t));
            // Uneven angular silhouettes: broad tears plus smaller edge chips.
            vec2 torn=delta*vec2(1.0,1.0+r2);
            float theta=atan(torn.y,torn.x);
            float phase=r*6.283;
            float edge=0.78
                +0.17*sin(theta*3.0+phase)
                +0.13*sin(theta*5.0+r2*9.0)
                +0.10*sin(theta*9.0+r3*13.0)
                +0.06*sin(theta*15.0+phase*2.0);
            float boundary=radius*max(0.30,edge);
            float shape=1.0-smoothstep(max(0.0,boundary-0.55),boundary,length(torn));
            float fade=1.0-smoothstep(0.22+r*0.25,0.65+r*0.34,t);
            float coverage=shape*fade;
            if(coverage<0.001) continue;
            vec4 color=texture(tex,window_rect.xy+center*rect);
            vec4 particle=color*coverage;
            cloud=particle+cloud*(1.0-particle.a);
        }
    }
    vec4 original=texture(tex,v_texcoord);
    fragColor=mix(original,cloud,smoothstep(0.0,0.055,t));
}
