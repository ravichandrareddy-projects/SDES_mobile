'use strict';
// Shared joints, separate silhouettes and attacks. Only the equipped guardian is built.
window.buildCompanion = function(id,{T,stage,node,mesh,ball,gem,hoop,shape,align,V,mat,lit,unitRod,unitBlock}) {
  const {sin,cos,PI}=Math, tau=2*PI;
  const fox=id==='kitsune',volt=id==='volt';
  const ink=mat(0x101029,.22),gold=mat(0xffb34b,.48),pearl=mat(0xfff1dc,.16);
  const coat=mat(fox?0xda4430:volt?0x2857cf:0x7034ad,.3);
  const deep=mat(fox?0x822441:volt?0x162a64:0x361858);
  const light=lit(fox?0xffad51:volt?0x58ecff:0xff81cb),white=lit(0xfffafd);
  const rig=node(stage), body=node(rig), head=node(body,0,.51,0),crest=node(head);
  const hooks=[];
  const block=(p,m,...args)=>mesh(p,unitBlock,m,...args);
  function curve(p,m,points,w){
    const line=new T.CatmullRomCurve3(points.map(v=>V(...v)));
    return mesh(p,new T.TubeGeometry(line,16,w,6,false),m);
  }
  function star(p,m,r,n=4){
    const points=Array.from({length:n*2},(_,i)=>{
      const a=i*PI/n,d=i%2?.34*r:r;
      return [d*cos(a),d*sin(a)];
    });
    return shape(p,m,points,.025);
  }
  // Segmented legs, elbows and swivelling gauntlets.
  const arms=[-1,1].map(s=>{
    const hand=node(rig);
    ball(hand,deep,0,0,0,.125,.123,.134);
    ball(hand,volt?light:pearl,0,0,.082,.094,.085,.092);
    if(volt) {
      hoop(hand,gold,.133,.022,0,0,.035);
      hoop(hand,light,.104,.012,0,0,.12);
    }
    const foot=ball(rig,deep,s*.27,-1.04,s*.08,.144,.118,.21);
    foot.rotation.y=s*.33;
    return {s,hand,foot,arm:mesh(rig,unitRod,deep),bracer:mesh(rig,unitRod,coat),
      thigh:mesh(rig,unitRod,deep),leg:mesh(rig,unitRod,coat),
      knee:ball(rig,gold,0,0,0,.093,.079,.087),elbow:ball(rig,gold,0,0,0,.077,.079,.08)};
  });
  ball(body,coat,0,-.156,0,.276,.36,.198);
  mesh(body,unitRod,deep,0,-.31,0,.266,.096,.19);
  gem(body,gold,0,-.308,.195,.077,.076,.033);
  ball(body,deep,0,.086,0,.365,.119,.238);
  if(fox){
    // Porcelain fox mask, vermilion cheek marks and five articulated flame tails.
    ball(head,coat,0,.034,-.031,.469,.425,.391);
    ball(head,pearl,0,0,.086,.456,.374,.352);
    for(const s of [-1,1]){
      const ear=node(head,s*.308,.235,0);
      ear.rotation.z=-s*.33;
      shape(ear,coat,[[-.174,0],[0,.442],[.175,0]],.125);
      shape(ear,deep,[[-.112,.052],[0,.337],[.112,.052]],.018).position.z=.087;
      ball(head,pearl,s*.205,-.11,.193,.231,.154,.182);
      curve(head,ink,[[s*.075,.012,.445],[s*.161,.043,.424],[s*.285,.114,.354]],.028);
      ball(head,light,s*.164,.018,.423,.04,.043,.023);
      for(let j=0;j<2;j++){
        const mark=gem(head,coat,s*(.28+j*.018),-.068-j*.07,.365-j*.032,.082,.019,.019);
        mark.rotation.z=s*.35;mark.rotation.y=s*.51;
      }
    }
    ball(head,pearl,0,-.133,.358,.149,.104,.121);
    ball(head,ink,0,-.11,.467,.061,.039,.037);
    gem(head,coat,0,.183,.398,.052,.101,.02);
    gem(head,gold,0,.189,.419,.024,.047,.018);
    for(let i=0;i<5;i++){
      const tail=node(body,0,-.37,-.21);
      const length=1.11-i*.08;
      const spine=[V(),V(-.23*length,.06,-.083),V(-.66*length,.295,-.039),V(-length,.2,0)];
      const path=new T.CatmullRomCurve3(spine);
      const geo=new T.TubeGeometry(path,20,1,9,false);
      const pos=geo.attributes.position;
      for(let k=0;k<=20;k++){
        const u=k/20,base=path.getPointAt(u);
        for(let j=0;j<=9;j++){
          const v=k*10+j;
          const p=V().fromBufferAttribute(pos,v).sub(base).multiplyScalar(.012+.133*sin(PI*u)**.74).add(base);
          pos.setXYZ(v,p.x,p.y,p.z);
        }
      }
      geo.computeVertexNormals();
      geo.addGroup(0,14*54,0);geo.addGroup(14*54,6*54,1);
      mesh(tail,geo,[i%2?gold:coat,pearl]);
      hooks.push(({t,attack})=>{tail.rotation.z=-.86+i*.41+.097*sin(t*5+i)+attack*.135;});
    }
    ball(body,coat,0,.066,.072,.36,.11,.224);
    gem(body,gold,0,.017,.288,.083,.115,.053);
  }else if(volt){
    // Rounded power armour, inset visor, antenna and an exposed reactor.
    ball(head,coat,0,.018,0,.494,.418,.388);
    ball(head,ink,0,-.009,.12,.459,.326,.354);
    for(const s of [-1,1]){
      ball(head,gold,s*.456,0,0,.118,.169,.162);
      ball(head,light,s*.49,0,.073,.089,.119,.109);
      const eye=ball(head,light,s*.167,.028,.448,.101,.047,.025);
      eye.rotation.y=s*.32;eye.rotation.z=s*.29;
      const pauldron=block(body,coat,s*.32,.031,0,.23,.236,.297);
      pauldron.rotation.z=-s*.29;
      block(body,light,s*.345,.029,.153,.111,.047,.014);
    }
    for(let i=-1;i<=1;i++)block(head,pearl,i*.054,-.147,.421,.027,.063,.025);
    mesh(head,unitRod,gold,0,.477,0,.022,.189,.022);
    const beacon=ball(head,light,0,.573,0,.083,.083,.083);
    const reactor=hoop(body,light,.123,.022,0,-.103,.205);
    ball(body,ink,0,-.103,.168,.157,.164,.072);
    gem(body,white,0,-.102,.248,.057,.096,.021);
    hooks.push(({t,charge})=>{
      beacon.scale.setScalar(.083+.037*charge);
      reactor.scale.setScalar(1+.081*sin(t*13)+charge*.11);
    });
  }else{
    // Nova's bowed hat and a constellation embroidered on the robe.
    ball(head,deep,0,.019,0,.45,.412,.36);
    ball(head,ink,0,-.01,.109,.407,.354,.364);
    for(const s of [-1,1]){
      const eye=star(head,light,.078);eye.position.set(s*.163,-.04,.451);
      eye.rotation.y=s*.34;
    }
    const hat=node(head,0,.201,0);hat.rotation.z=.118;
    ball(hat,coat,0,0,0,.624,.084,.497);
    hoop(hat,light,.597,.014,0,0,0).rotation.x=PI/2;
    const cap=shape(hat,coat,[[-.405,0],[-.19,.351],[.108,.535],[.394,.503],[.195,.356],[.414,0]],.35);
    cap.scale.z=1.07;
    ball(hat,deep,0,.092,0,.379,.102,.27);
    const pin=star(hat,gold,.113);pin.position.set(.077,.113,.287);
    const tip=star(hat,light,.068);tip.position.set(.389,.408,.07);
    mesh(body,new T.CylinderGeometry(.195,.417,.602,18),coat,0,-.335,0);
    hoop(body,gold,.413,.026,0,-.61,0).rotation.x=PI/2;
    for(let i=0;i<5;i++){
      const pin=star(body,i%2?gold:light,.045);
      pin.position.set(.208*cos(i*2),-.15-i*.096,.27+i*.028);
    }
    hooks.push(({t,attack})=>{hat.rotation.z=.13+.065*sin(5*t)-attack*.17;tip.rotation.z=3*t;});
  }
  // Flight and impact are sampled from the same clock as the icon seams.
  const fx=node(stage);
  const shots=[];
  if(fox){
    for(let i=0;i<3;i++){
      const blade=node(fx);
      star(blade,gold,.216);
      star(blade,pearl,.173).position.z=.043;
      hoop(blade,coat,.047,.021,0,0,.073);
      shots.push({blade,trail:Array.from({length:7},()=>gem(fx,light))});
    }
  }else if(volt){
    for(let i=0;i<3;i++){
      shots.push(Array.from({length:10},()=>mesh(fx,unitRod,i===0?white:light)));
    }
  }else{
    for(let i=0;i<3;i++){
      const planet=node(fx);
      ball(planet,i===1?gold:light,0,0,0,.11,.11,.11);
      hoop(planet,white,.165,.013,0,0,0).rotation.x=1.19;
      shots.push(planet);
    }
  }
  const vortex=hoop(fx,light,1,.024,1,.04,.34);
  function ease(a,b,t){
    const u=Math.min(1,Math.max(0,(t-a)/(b-a)));
    return u*u*(3-2*u);
  }
  const impact=[1.124,1.642,2.238];
  function animate({t,settle}){
    const index=t<1.315?0:t<1.89?1:2;
    const d=t-impact[index];
    const charge=ease(-.32,-.146,d)*(1-ease(-.146,0,d));
    const attack=ease(-.171,0,d)*(1-ease(0,.184,d));
    const s=index===1?-1:1;
    const lift=fox||volt ? .025*sin(6*t):.088*sin(4*t);
    body.position.set(-.05+.211*attack,.139+lift-.064*charge,0);
    body.rotation.set(.1*charge,.32-s*(charge*.35-attack*.37),-.16*attack);
    head.rotation.set(.091*charge,-.07-.23*settle,.05*sin(5*t));
    crest.position.y=(fox ? .133:volt ? .135:.182)+.019*sin(6*t);
    for(const hook of hooks)hook({t,charge,attack});
    body.updateMatrix();
    const local=(x,y,z)=>V(x,y,z).applyMatrix4(body.matrix);
    for(const p of arms){
      const active=volt||p.s===s||index===2;
      const extension=active?attack:0;
      const shoulder=local(.276*p.s,.065,0);
      const wrist=local(p.s*(.469+.092*charge),-.214+.195*charge,.211+.093*charge);
      if(active)wrist.lerp(V(p.s===1 ? .793:.314,-.057+p.s*.132,.354),extension);
      const elbow=shoulder.clone().lerp(wrist,.55);
      elbow.y-=.195-.142*extension;elbow.x+=.108*p.s;
      align(p.arm,shoulder,elbow,.08);
      align(p.bracer,elbow,wrist,volt ? .117:.086);
      p.elbow.position.copy(elbow);p.hand.position.copy(wrist);
      const hip=local(.119*p.s,-.346,0);
      p.foot.position.y=-1.04+(!volt&&!fox ? .118+lift:0);
      const knee=hip.clone().lerp(p.foot.position,.53);
      knee.z+=.122+.133*charge;knee.x+=.067*p.s+.05*attack;
      p.knee.position.copy(knee);
      align(p.thigh,hip,knee,.093);align(p.leg,knee,p.foot.position,volt ? .122:.093);
    }
    fx.visible=t>.43 && t<2.84;
    const target=V(1.005,.04,.36);
    const hand=i=>arms[i].hand.position.clone().add(rig.position);
    vortex.visible=false;
    if(fox){
      shots.forEach(({blade,trail},i)=>{
        const u=(t-impact[i]+.34)/.34;
        const from=hand(i===1?0:1);
        function point(f){
          const p=from.clone().lerp(target,f);
          p.y+=sin(f*PI)*[.59,-.47,.265][i];
          p.z+=.365*sin(PI*f);
          return p;
        }
        blade.visible=u>=0 && u<1.22;
        blade.position.copy(point(Math.min(1,Math.max(0,u))));
        blade.rotation.set(.4*sin(t*12),.29,18*t);
        blade.scale.setScalar((.27+.73*ease(0,.33,u))*(1-ease(1,1.22,u)));
        trail.forEach((p,j)=>{
          const f=u-.038*(j+1);
          p.visible=f>0 && f<1;
          p.position.copy(point(f));p.scale.setScalar(.042-.004*j);
        });
      });
    }else if(volt){
      const flash=ease(-.129,-.015,d)*(1-ease(.045,.177,d));
      vortex.visible=charge>0;vortex.position.copy(hand(1));
      vortex.scale.setScalar(.279*charge);
      for(const [j,arc] of shots.entries()){
        let last=hand(j===1?0:1);
        const start=last;
        for(const [i,segment] of arc.entries()){
          const f=(i+1)/arc.length;
          const end=start.clone().lerp(target,f);
          const noise=Math.floor(t*32)+i*67+j*127;
          end.y+=sin(noise)*sin(f*PI)*.194;
          end.z+=cos(noise)*sin(f*PI)*.116;
          if(j===2)end.y+=.37*sin(PI*f);
          segment.visible=flash>.02;
          align(segment,last,end,flash*(j===0 ? .024:.014));
          last=end;
        }
      }
    }else{
      const collapse=ease(2.239,2.83);
      vortex.visible=t>.6;
      vortex.rotation.set(.45,.38,t*4);
      vortex.scale.setScalar(ease(.6,1,t)*(.572+.15*charge)*(1-collapse));
      shots.forEach((orb,i)=>{
        const a=t*4.27+i*tau/3;
        const u=ease(impact[i]-.394,impact[i],t);
        const p=V(-.73+cos(a)*.705,.27+sin(a)*.65,.39+.27*cos(a));
        p.lerp(target,u);p.y+=.62*sin(u*PI);
        orb.position.copy(p);
        orb.rotation.set(.36,.17,4*t+i);
        orb.scale.setScalar(ease(.44,.74,t)*(1+.8*u)*(1-ease(impact[i],impact[i]+.12,t)));
      });
    }
  }
  return {rig,crest,animate};
};
