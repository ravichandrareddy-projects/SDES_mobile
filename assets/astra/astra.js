// Shared guardian stage. Only the selected rig is built. One unit is roughly a metre.
(() => {
  'use strict';
  const send = value => window.Stage?.postMessage(value);
  const T = window.THREE;
  if (!T) { send('failed'); return; }
  const { sin, cos, PI } = Math;
  const tau = PI*2;
  const V = (x=0,y=0,z=0) => new T.Vector3(x,y,z);
  const renderer = new T.WebGLRenderer({alpha:true, antialias:true, powerPreference:'low-power'});
  renderer.setPixelRatio(Math.min(devicePixelRatio,1.65));
  const canvas = renderer.domElement;
  document.body.appendChild(canvas);
  canvas.addEventListener('webglcontextlost',()=>send('failed'));
  const scene = new T.Scene();
  const camera = new T.PerspectiveCamera(34,1,.1,32);
  const stage = new T.Group();
  scene.add(stage);
  const mat = (color,metalness=.22,roughness=.34) =>
    new T.MeshStandardMaterial({color,metalness,roughness});
  const lit = color => new T.MeshBasicMaterial({color});
  const pearl = mat(0xf0efff,.30), navy = mat(0x262451), armor = mat(0x6862bb,.46);
  const gold = mat(0xffbc58,.52,.25), midnight = mat(0x090c23,.28,.16);
  const cyan = lit(({kitsune:0xffad51,volt:0x58ecff,nova:0xff81cb})[location.hash.slice(1)] || 0x76fff2), lilac=lit(0xb096ff), amber=lit(0xffde95);
  const cloth=mat(0x5935ba,.09,.56), teal=mat(0x28cfc2,.35);
  const unitBall = new T.SphereGeometry(1,20,14);
  const unitBlock = new T.BoxGeometry();
  const unitGem = new T.OctahedronGeometry(1);
  const unitRod = new T.CylinderGeometry(1,1,1,12);
  function node(parent,x=0,y=0,z=0) {
    const part=new T.Group();
    part.position.set(x,y,z);
    parent.add(part);
    return part;
  }
  function mesh(parent,g,m,x=0,y=0,z=0,sx=1,sy=1,sz=1) {
    const part=new T.Mesh(g,m);
    part.position.set(x,y,z);
    part.scale.set(sx,sy,sz);
    parent.add(part);
    return part;
  }
  function ball(p,m,...args){return mesh(p,unitBall,m,...args);}
  function gem(p,m,...args){return mesh(p,unitGem,m,...args);}
  function hoop(p,m,r,w,x,y,z){
    return mesh(p,new T.TorusGeometry(r,w,6,64),m,x,y,z);
  }
  function shape(p,m,edges,depth=.045) {
    const path=new T.Shape(edges.map(([x,y])=>new T.Vector2(x,y)));
    const geo=new T.ExtrudeGeometry(path,{depth,bevelThickness:.009,bevelSize:.008,bevelSegments:1});
    return mesh(p,geo,m,0,0,-depth/2);
  }
  const up=V(0,1,0);
  function align(part,a,b,r) {
    const delta=b.clone().sub(a);
    part.position.lerpVectors(a,b,.5);
    part.scale.set(r,delta.length(),r);
    part.quaternion.setFromUnitVectors(up,delta.normalize());
  }
  function light(color,intensity,x,y,z) {
    const l = new T.DirectionalLight(color,intensity);
    l.position.set(x,y,z);scene.add(l);
  }
  scene.add(new T.HemisphereLight(0xfff6ff,0x5447a9,1.6));
  light(0xffe6c8,2.2,-3,5,4);
  light(0x56edff,3.4,4,1,-2);
  light(0xba87ff,3.0,-2,2,-4);
  const impactLight=new T.PointLight(0x64ffee,0,2.6);
  impactLight.position.set(.92,.16,.68);
  stage.add(impactLight);

  // Sparse stars, compass marks and a contact shadow beneath the planted boots.
  const dust=[];
  for(let i=0;i<116;i++)dust.push(5*sin(i*12.26),3*cos(i*4.2),-1.7-(i%9)/4);
  const space=new T.BufferGeometry();
  space.setAttribute('position',new T.Float32BufferAttribute(dust,3));
  scene.add(new T.Points(space,new T.PointsMaterial({color:0xc7befd,size:.017,transparent:true,opacity:.62})));
  const pad=node(stage,0,-1.17,0);
  mesh(pad,new T.CylinderGeometry(1.78,1.66,.08,72),mat(0x191937),0,-.045,0);
  for(const [r,w,m] of [[1.77,.014,armor],[1.7,.007,lilac],[1.44,.006,armor]]) {
    hoop(pad,m,r,w,0,.005,0).rotation.x=PI/2;
  }
  for(let i=0;i<24;i++){
    const tick=node(pad);tick.rotation.y=i*PI/12;
    mesh(tick,unitBlock,i%6===0?cyan:armor,0,.012,1.57,.013,.006,i%6===0?.17:.075);
  }
  const shadow=ball(pad,lit(0x0d0c24),-.72,.006,0,.66,.008,.29);
  function buildAstra(){
    const rig=node(stage);
    const body=node(rig);
    const head=node(body,0,.82,0);
    const crest=node(head);
    const mantle=[];
    // A segmented cape follows the hips, with extra phase lag at its trailing edge.
    for(let i=0;i<5;i++) {
      const strip=node(body,(i-2)*.092,.55,-.13);
      strip.rotation.z=(i-2)*.135;
      shape(strip,i%2?cloth:armor,[[-.056,0],[.056,0],[.115,-.87],[0,-1.06],[-.115,-.91]],.024);
      mantle.push(strip);
    }
    ball(body,navy,0,.23,0,.26,.37,.18);
    mesh(body,new T.CylinderGeometry(.28,.18,.34,8),pearl,0,.4,0,1,1,.76);
    mesh(body,new T.CylinderGeometry(.23,.24,.088,12),gold,0,.16,0,1,1,.86);
    gem(body,armor,0,.41,.188,.195,.229,.057);
    gem(body,gold,0,.42,.23,.11,.136,.04);
    gem(body,cyan,0,.42,.265,.069,.09,.024);
    ball(body,cloth,0,.588,0,.302,.107,.249);

    // Ceramic helmet, recessed visor, gold brow and winged ear guards.
    ball(head,pearl,0,.125,0,.451,.431,.39);
    ball(head,midnight,0,.07,.153,.428,.355,.315);
    ball(head,navy,0,-.178,.256,.295,.13,.175);
    gem(head,gold,0,.438,.268,.093,.15,.059);
    gem(head,cyan,0,.433,.315,.042,.074,.024);
    for (const s of [-1,1]) {
      const side=node(head);
      side.scale.x=s;
      const eye=ball(side,cyan,.176,.079,.438,.099,.03,.024);
      eye.rotation.z=.26;eye.rotation.y=.44;
      const ridge=gem(side,pearl,.308,.315,.249,.18,.064,.095);
      ridge.rotation.z=-.56;
      const ear=node(side,.405,.091,-.015);
      ball(ear,gold,0,0,0,.106,.152,.153);
      ball(ear,teal,.048,0,.05,.083,.093,.096);
      const wing=shape(ear,pearl,[[-.049,.06],[.02,.25],[.23,.485],[.151,.09],[.013,-.036]],.073);
      wing.rotation.y=.26;
      const small=shape(ear,gold,[[.015,.0],[.24,.21],[.145,-.05],[.042,-.113]],.03);
      small.position.z=-.056;
      const cheek=gem(side,pearl,.333,-.116,.244,.081,.165,.116);
      cheek.rotation.z=-.42;
    }
    const halo=hoop(crest,amber,.351,.012,0,.661,-.053);
    halo.rotation.x=1.4;
    gem(crest,cyan,0,.657,.29,.044,.078,.044);
    const limbs=[];
    for(const side of [-1,1]){
      const limb={side};
      for(const name of ['thigh','shin','arm','sleeve'])limb[name]=mesh(rig,unitRod,name==='shin'||name==='sleeve'?armor:navy);
      limb.knee=ball(rig,pearl,0,0,0,.118,.123,.127);
      limb.foot=ball(rig,midnight,0,0,0,.145,.127,.225);
      limb.trim=ball(rig,gold,0,0,0,.127,.05,.118);
      limb.shoulder=ball(rig,pearl,0,0,0,.162,.156,.18);
      limb.elbow=ball(rig,gold,0,0,0,.094,.096,.091);
      limb.hand=ball(rig,midnight,0,0,0,.122,.134,.123);
      limbs.push(limb);
    }

    // Crescent polearm. Local +X runs from the wrist to the blade.
    const weapon=node(rig);
    mesh(weapon,unitRod,gold,.156,0,0,.031,1.28,.031).rotation.z=PI/2;
    mesh(weapon,unitRod,midnight,-.038,0,0,.044,.405,.044).rotation.z=PI/2;
    gem(weapon,cyan,-.49,0,0,.099,.055,.055);
    for(const x of [.19,.48,.65])mesh(weapon,unitRod,armor,x,0,0,.054,.042,.054).rotation.z=PI/2;
    const edge=[];
    for(let i=0;i<=24;i++){
      const a=1.95-3.9*i/24;
      edge.push([.59+.495*cos(a),.675*sin(a)]);
    }
    for(let i=24;i>=0;i--){
      const a=1.95-3.9*i/24;
      edge.push([.59+.495*cos(a)-.238*sin(PI*i/24),.675*sin(a)]);
    }
    shape(weapon,teal,edge,.065);
    const line=edge.slice(0,25).map(([x,y])=>V(x,y,.039));
    mesh(weapon,new T.TubeGeometry(new T.CatmullRomCurve3(line),30,.018,6,false),cyan);
    hoop(weapon,gold,.141,.029,.787,0,0);
    gem(weapon,cyan,.787,0,.044,.1,.134,.044);
    function animate({t,sweep,coil,lean,lunge,wind,a,b,c,settle}){
      body.position.set(lunge,-.31-.083*coil-.038*sin(sweep*PI),.03*lean);
      body.rotation.set(.046+.12*coil,.32-.44*coil+.24*sweep,-.115*lean);
      head.rotation.set(.02+.09*coil,-.09+.26*coil-.29*settle,.058*lean);
      crest.position.y=.023*sin(5*t);
      mantle.forEach((strip,i)=>{
        strip.rotation.x=.26+.36*sweep+.11*sin(5*t+.46*i);
        strip.rotation.z=(i-2)*.135-.18*lean+.075*sin(6*t+i);
      });
      body.updateMatrix();
      const local=(x,y,z)=>V(x,y,z).applyMatrix4(body.matrix);
      for(const part of limbs){
        const s=part.side;
        const hip=local(s*.135,.055,0);
        const ankle=V(s*.315,-1.03,s*.125);
        const knee=hip.clone().lerp(ankle,.51);
        knee.z+=.13+.13*coil;
        knee.x+=.074*s+.05*lean;
        align(part.thigh,hip,knee,.103);
        align(part.shin,knee,ankle,.11);
        part.knee.position.copy(knee);
        part.foot.position.copy(ankle);part.foot.position.z+=.055;
        part.foot.rotation.y=s*.26+.18;
        part.trim.position.lerpVectors(knee,ankle,.76);
        const shoulder=local(s*.298,.46,0);
        const wrist=s===1 ? V(.50+.15*lean, .04+.24*coil-.155*sweep+.09*settle,.415-.10*coil)
          : local(-.50-.18*lean,.152+.137*coil,.17-.22*lean);
        const elbow=shoulder.clone().lerp(wrist,.48);
        const bend=Math.sqrt(Math.max(.005,.31*.31-shoulder.distanceToSquared(wrist)*.25));
        elbow.add(V(s*.50,-.85,-.16).normalize().multiplyScalar(bend));
        part.shoulder.position.copy(shoulder);
        part.elbow.position.copy(elbow);
        part.hand.position.copy(wrist);
        align(part.arm,shoulder,elbow,.082);
        align(part.sleeve,elbow,wrist,.101);
        if(s===1)weapon.position.copy(wrist);
      }
      weapon.rotation.order='ZXY';
      weapon.rotation.set(.35-.55*sweep,-.20+.4*coil,.52+.64*wind-2.04*a+2.05*b-2.08*c+.39*settle);
    }
    return {rig,crest,animate};
  }
  const id=location.hash.slice(1);
  const tools={T,stage,node,mesh,ball,gem,hoop,shape,align,V,mat,lit,unitRod,unitBlock};
  const companion=['kitsune','volt','nova'].includes(id);
  const {rig,crest,animate}=companion ? window.buildCompanion(id,tools)
    : id==='reaper' ? window.buildReaper(tools) : buildAstra();

  // Each plate shares the original tile's UVs. The two cuts light up in the
  // same order as the blade sweeps before the third strike releases the pieces.
  const target=node(stage,1.005,.04,.18);
  const screen=lit(0xffffff);
  const badge=document.createElement('canvas');
  badge.width=badge.height=256;
  const paint=badge.getContext('2d');
  function backing(){
    paint.fillStyle='#171431';paint.fillRect(0,0,256,256);
  }
  backing();
  paint.fillStyle='#83fff3';paint.font='bold 150px sans-serif';
  paint.textAlign='center'; paint.fillText('S',128,180);
  screen.map=new T.CanvasTexture(badge);screen.map.colorSpace=T.SRGBColorSpace;
  const parts=[];
  const rimMaterial=new T.LineBasicMaterial({color:0xb6afff});
  const perimeter=[
    [[.42,-.26],[.42,.26]],
    [[.42,.26],[.42,.35],[.35,.42],[-.35,.42],[-.42,.35],[-.42,.26]],
    [[-.42,.26],[-.42,-.26]],
    [[-.42,-.26],[-.42,-.35],[-.35,-.42],[.35,-.42],[.42,-.35],[.42,-.26]],
  ];
  for(const [i,edge] of perimeter.entries()){
    const points=[[0,0],...edge];
    const part=node(target);
    const dx=cos(i*PI/2),dy=sin(i*PI/2);
    const plate=node(part,-.22*dx,-.22*dy);
    shape(plate,armor,points,.144);
    const g=new T.ShapeGeometry(new T.Shape(points.map(([x,y])=>new T.Vector2(x,y))));
    const {uv,position}=g.attributes;
    for(let j=0;j<uv.count;j++)uv.setXY(j,position.getX(j)/.84+.5,position.getY(j)/.84+.5);
    mesh(plate,g,screen,0,0,.087);
    const rim=edge.map(([x,y])=>V(x,y,.091));
    plate.add(new T.Line(new T.BufferGeometry().setFromPoints(rim),rimMaterial));
    parts.push({part,dx,dy,i});
  }
  const seams=[.554,-.554].map(angle=>{
    const seam=mesh(target,unitBlock,cyan,0,0,.096,.98,.017,.006);
    seam.rotation.z=angle;
    return seam;
  });
  const seal=node(stage,1.26,.19,.18);
  hoop(seal,cyan,.312,.022,0,0,0);
  hoop(seal,lilac,.365,.007,0,0,-.015);
  const left=V(-.158,.005,0),mid=V(-.045,-.106,0),right=V(.176,.112,0);
  align(mesh(seal,unitRod,cyan),left,mid,.033);
  align(mesh(seal,unitRod,cyan),mid,right,.033);
  ball(seal,cyan,mid.x,mid.y,0,.033,.033,.033);
  const crown=node(crest,0,.686,0);
  for(let i=0;i<5;i++){
    const a=i*tau/5;
    gem(crown,amber,.27*cos(a),.04,.27*sin(a),.065,.13,.065);
  }
  crown.visible=false;
  const stars=Array.from({length:9},()=>gem(stage,amber));
  const rift=gem(stage,lilac,1,.04,.69);
  let starTrail=false,riftStrike=false;
  const shards=[];
  for(let i=0;i<24;i++) shards.push(gem(stage,[cyan,amber,lilac][i%3]));
  const slash=gem(stage,cyan);
  const haloHit=hoop(stage,cyan,1,.016,1,.04,.47);
  const smooth=(a,b,t)=>{const f=Math.max(0,Math.min(1,(t-a)/(b-a)));return f*f*(3-2*f);};
  const duration=3.0;
  let time=0, rate=1, playing=false, frame=0, previous=0, reportTime=0;
  let yaw=0,pitch=.135;
  function view(){
    const aspect=canvas.clientWidth/Math.max(1,canvas.clientHeight);
    const distance=Math.max(6.41,6.75/aspect);
    camera.aspect=aspect;
    camera.position.set(distance*sin(yaw)*cos(pitch),distance*sin(pitch)+.08,distance*cos(yaw)*cos(pitch));
    camera.lookAt(0,.08,0);
    camera.updateProjectionMatrix();
  }
  function pose(t) {
    const ease=(a,b)=>smooth(a,b,t);
    const rise=ease(0,.44), wind=ease(.46,.92);
    const a=ease(.92,1.32), b=ease(1.45,1.86), c=ease(2.01,2.46), settle=ease(2.46,3);
    const sweep=a-b+c;
    const coil=(wind-a)+(b-c);
    const lean=sweep-.68*coil-.75*settle;
    const lunge=.25*sweep-.1*coil-.17*settle;
    const scale=.27+.73*rise+.036*sin(rise*PI);
    rig.scale.setScalar(scale);
    rig.position.set(-.74,-1.16+1.16*scale,0);
    // Fade the model independently. The page behind it remains opaque.
    for(const material of characterMaterials){
      if(material.transparent !== (rise<1)){
        material.transparent=rise<1;material.needsUpdate=true;
      }
      material.opacity=rise;
    }
    shadow.scale.x=.66*scale;
    animate({t,sweep,coil,lean,lunge,wind,a,b,c,settle,ease});
    const impactTimes=[1.124,1.642,2.238];
    const index=t>=impactTimes[2]?2:t>=impactTimes[1]?1:0;
    const elapsed=t-impactTimes[index];
    const f=Math.min(1,Math.max(0,elapsed/.405));
    const hit=elapsed>=0?(1-f)**2:0;
    const split=ease(2.238,2.83);
    target.visible=split<1;
    target.position.set(1.005+.155*hit,.04+.032*sin(3*t),.18-.12*hit);
    target.rotation.set(-.085-hit*.33,-.18+hit*.58,-.045+hit*.28);
    if(id==="nova")target.rotation.z+=5*split;
    seams.forEach((line,i)=>{
      line.visible=t>=impactTimes[i] && split<.005;
      line.scale.y=.012+.028*hit;
    });
    for(const {part,dx,dy,i} of parts){
      const side=i%2?1:-1;
      const push=id==='nova' ? (.22+.27*sin(split*PI))*(1-split) : .22+split*(.37+.04*i);
      part.position.set(dx*push,dy*push+.16*sin(split*PI)-.34*split*split,side*.43*split);
      part.rotation.set(-dy*split*1.98,dx*split*1.67,side*split*.93);
      part.scale.setScalar(1-smooth(.38,1,split));
    }
    const lock=ease(2.64,2.98);
    seal.visible=lock>0;
    seal.scale.setScalar(lock+.21*sin(lock*PI));
    seal.rotation.y=(1-lock)*PI;
    rift.visible=riftStrike && index===2 && hit>0;
    rift.rotation.z=-.67;
    rift.scale.set(.94,.042*hit,.02*hit);
    stars.forEach((star,i)=>{
      star.visible=starTrail && hit>0;
      const angle=(i-4)*.195+index*.33-.28;
      star.position.set(.03+.84*cos(angle),.12+.88*sin(angle),.73);
      star.rotation.z=t*5+i;
      star.scale.set(.035*hit,.085*hit,.026*hit);
    });
    impactLight.intensity=hit*2.7;
    slash.visible=!companion && hit>.12;
    slash.position.set(1,.04,.63);
    slash.scale.set(.86,.045*hit,.045*hit);
    slash.rotation.z=index===1?-.64:.55;
    haloHit.visible=hit>0;haloHit.scale.setScalar(.13+f*.98);
    haloHit.material=wave;
    wave.opacity=hit;
    shards.forEach((shard,i)=>{
      shard.visible=hit>0;
      const angle=i*2.4+index;
      const d=.25+f*(.58+(i%4)*.14);
      shard.position.set(1+cos(angle)*d,.04+sin(angle)*d-.35*f*f,.43+.4*f*cos(i));
      shard.rotation.z=angle;
      shard.scale.set(.08*hit,.027*hit,.018*hit);
    });
    renderer.render(scene,camera);
  }
  const wave=new T.MeshBasicMaterial({color:0x8af9ff,transparent:true,depthWrite:false});
  const characterMaterials=new Set();
  rig.traverse(o=>{
    if(o.material)for(const m of [o.material].flat())characterMaterials.add(m);
  });
  function resize(){
    renderer.setSize(Math.max(1,innerWidth),Math.max(1,innerHeight),false);
    view();pose(time);
  }
  function stop(){
    playing=false; cancelAnimationFrame(frame); previous=0;
    send('paused:'+time.toFixed(3));
  }
  function tick(stamp){
    if(!playing)return;
    if(previous) time=Math.min(duration,time+Math.min(.055,(stamp-previous)/1000)*rate);
    previous=stamp;
    pose(time);
    if(time>=duration){stop();send('finished');return;}
    if(stamp-reportTime>75){send('playing:'+time.toFixed(3));reportTime=stamp;}
    frame=requestAnimationFrame(tick);
  }
  function play(reset=false){
    if(reset||time>=duration)time=0;
    if(playing)return;
    playing=true;
    frame=requestAnimationFrame(tick);
  }
  let drag;
  canvas.addEventListener('pointerdown',e=>{
    canvas.setPointerCapture(e.pointerId);
    drag={x:e.clientX,y:e.clientY,yaw,pitch};
  });
  canvas.addEventListener('pointermove',e=>{
    if(!drag)return;
    yaw=drag.yaw+(drag.x-e.clientX)*.011;
    pitch=Math.min(.85,Math.max(.015,drag.pitch+(e.clientY-drag.y)*.006));
    view();if(!playing)pose(time);
  });
  canvas.addEventListener('lostpointercapture',()=>{drag=null;});
  window.astra={
    play, stop,
    speed(next){rate=next;},
    reset(){yaw=0;pitch=.135;view();pose(time);},
    seek(seconds){stop();time=Math.max(0,Math.min(duration,seconds));pose(time);send('paused:'+time.toFixed(3));},
    logo(url,loaded){
      const image=new Image();
      image.onload=()=>{
        backing();
        paint.drawImage(image,0,0,256,256);
        screen.map.needsUpdate=true;
        pose(time);
        loaded?.();
      };
      image.onerror=()=>send('failed');
      image.src=url;
    },
    equip(url,withCrown,withSparks,withRift){
      document.body.classList.add('shield');
      crown.visible=withCrown;
      starTrail=withSparks;
      riftStrike=withRift;
      this.logo(url,()=>send('equipped'));
    },
  };
  addEventListener('resize',resize);
  document.addEventListener('visibilitychange',()=>{if(document.hidden) stop();});
  addEventListener('pagehide',()=>{ stop();renderer.dispose(); });
  resize();
  window.astra.seek(.46);
  send('ready');
})();
