'use strict';
// The Reaper shares the stage, target and clock with Astra. All geometry is local.
window.buildReaper = function({T,stage,node,mesh,ball,gem,hoop,shape,align,V,mat,lit,unitRod,unitBlock}) {
  const {sin,cos,PI}=Math;
  const bone=mat(0xfff0cf,.13,.55), shadow=mat(0x09091c,.06,.87);
  const cowl=mat(0x49329a,.15,.67), velvet=mat(0x291954,.11,.87);
  const amethyst=mat(0x9568eb,.29), brass=mat(0xffb658,.61,.26);
  const iron=mat(0x382d60,.65,.27), steel=mat(0x7186a2,.71,.19);
  const jade=lit(0x56ffbe), core=lit(0xdcfff0);
  const rig=node(stage), body=node(rig), head=node(body,0,.49,0);
  const crest=node(head);
  function tube(parent,material,points,radius){
    const curve=new T.CatmullRomCurve3(points.map(p=>V(...p)));
    return mesh(parent,new T.TubeGeometry(curve,14,radius,6,false),material);
  }
  function rod(parent,material,x,y,z,length,radius){
    const part=mesh(parent,unitRod,material,x,y,z,radius,length,radius);
    part.rotation.z=PI/2;
    return part;
  }

  // A deep hood, a rolled rim, and a separate jaw give the skull real depth.
  ball(head,cowl,0,.058,-.092,.553,.545,.475);
  ball(head,shadow,0,.005,.075,.508,.484,.435);
  const rim=[];
  for(let i=0;i<=32;i++) {
    const a=-.94+ (PI+1.88)*i/32;
    rim.push([.515*cos(a),.015+.49*sin(a),.206+.10*sin(a)]);
  }
  tube(head,amethyst,rim,.047);
  for(const side of [-1,1]){
    const seam=shape(head,velvet,[[0,.26],[.18,-.25],[.10,-.51],[-.115,-.32]],.09);
    seam.position.set(side*.402,-.03,.135);
    seam.scale.x=side;
    gem(head,brass,side*.46,-.29,.249,.052,.095,.038);
  }
  ball(head,bone,0,.062,.29,.398,.336,.316);
  ball(head,bone,0,-.081,.353,.328,.196,.202);
  const jaw=node(head,0,-.237,.386);
  ball(jaw,bone,0,-.039,.036,.217,.086,.117);
  ball(head,shadow,0,-.209,.485,.193,.07,.062);
  const eyes=[];
  for(const side of [-1,1]){
    ball(head,bone,side*.258,-.107,.417,.084,.064,.095);
    const socket=ball(head,shadow,side*.164,.027,.544,.142,.121,.083);
    socket.rotation.z=side*.26;
    socket.rotation.y=side*.32;
    const fire=ball(head,jade,side*.154,.017,.622,.078,.035,.022);
    fire.rotation.z=side*.29;
    eyes.push(fire);
    gem(head,core,side*.151,.017,.644,.018,.034,.013);
    const brow=ball(head,bone,side*.17,.152,.548,.175,.037,.047);
    brow.rotation.z=side*.30;
    brow.rotation.y=side*.43;
    for(let j=0;j<2;j++){
      const x=side*(.044+j*.083);
      ball(head,bone,x,-.172,.545-j*.019,.039,.056,.039);
      ball(jaw,bone,x,.012,.146-j*.018,.039,.041,.033);
    }
  }
  gem(head,shadow,0,-.086,.569,.041,.066,.024);
  gem(head,brass,0,.464,.358,.105,.14,.04);
  gem(head,jade,0,.459,.399,.052,.084,.025);

  // A layered, ragged cloak with independently animated folds.
  const folds=[];
  for(let i=-3;i<=3;i++){
    const root=node(body,i*.077,.16,-.18);
    const length=1.05+(i%2===0?.08:0);
    const fold=shape(root,i%2?velvet:cowl,[[-.068,.04],[.068,.04],[.186,-length+.14],
      [.084,-length+.185],[.05,-length],[-.174,-length+.095]],.044);
    fold.rotation.y=-.13*i;
    folds.push(root);
  }
  ball(body,shadow,0,-.155,0,.25,.35,.171);
  mesh(body,unitRod,bone,0,-.202,.16,.033,.37,.033);
  for(const side of [-1,1]){
    for(let i=0;i<3;i++){
      const w=side*(.219-i*.023), y=-.045-i*.086;
      tube(body,bone,[[0,y-.054,.193],[w*.74,y,.166],[w,y-.012,.034]],.026);
    }
    ball(body,cowl,side*.297,.09,0,.171,.136,.21);
    ball(body,amethyst,side*.326,.061,.012,.176,.051,.22);
  }
  ball(body,velvet,0,.134,.016,.412,.12,.249);
  gem(body,brass,0,.069,.258,.106,.132,.05);
  gem(body,jade,0,.069,.313,.055,.073,.021);
  mesh(body,unitRod,iron,0,-.371,0,.224,.112,.176);
  gem(body,brass,0,-.369,.183,.078,.071,.024);
  const limbs=[-1,1].map(side=>({
    side, upper:mesh(rig,unitRod,velvet), fore:mesh(rig,unitRod,bone),
    cuff:ball(rig,brass,0,0,0,.084,.081,.084),
    elbow:ball(rig,amethyst,0,0,0,.095,.094,.093),
    thigh:mesh(rig,unitRod,velvet), shin:mesh(rig,unitRod,bone),
    knee:ball(rig,iron,0,0,0,.104,.092,.11),
    boot:ball(rig,iron,0,0,0,.139,.126,.211)
  }));

  // Both gloves close around the same staff. The lower hand follows the staff
  // through the swing and the elbows bend outwards from the moving shoulders.
  const scythe=node(rig);
  rod(scythe,iron,.198,0,0,2.24,.043);
  rod(scythe,steel,.222,.012,.03,2.11,.015);
  for(const x of [-.86,-.55,-.23,.14,.76,1.07,1.21]){
    rod(scythe,brass,x,0,0,.055,.061);
  }
  gem(scythe,amethyst,-.939,0,0,.145,.086,.086);
  gem(scythe,jade,-.963,0,.07,.052,.033,.025);
  for(const grip of [-.39,0]){
    ball(scythe,shadow,grip,0,0,.105,.09,.084);
    for(let i=-1;i<=1;i++){
      ball(scythe,bone,grip+.054*i,-.002,.064,.024,.072,.032);
    }
    ball(scythe,bone,grip+.067,.052,.038,.054,.034,.048);
  }
  // A hooked, tapering blade with a dark spine, a silver bevel and a lit edge.
  function edge(t,fraction) {
    const theta=t*1.68-.074;
    const r=.922+(.186+.065*sin(PI*t))*(1-t*t)*fraction;
    return [.28+r*cos(theta),-r*sin(theta)];
  }
  function strip(from,to,material,depth,z){
    const points=[];
    for(let i=0;i<=28;i++) points.push(edge(i/28,from));
    for(let i=27;i>=0;i--) points.push(edge(i/28,to));
    shape(scythe,material,points,depth).position.z=z;
  }
  strip(0,1,iron,.068,-.034);
  strip(.035,.78,steel,.022,.038);
  strip(0,.32,jade,.018,.064);
  tube(scythe,core,Array.from({length:20},(_,i)=>[...edge(i/19,0),.09]),.012);
  gem(scythe,brass,1.242,0,.09,.159,.13,.07);
  gem(scythe,shadow,1.242,0,.151,.102,.09,.035);
  gem(scythe,jade,1.242,0,.19,.066,.061,.025);

  const trails=[];
  for(let i=0;i<3;i++){
    const r=1.23-i*.081;
    const arc=mesh(scythe,new T.TorusGeometry(r,.012-i*.0028,5,24,.83),i===1?core:jade);
    trails.push(arc);
  }
  // Start and end at a guard pose. Each impact passes through the center of
  // the icon at the same instant as its corresponding seam opens.
  const keys=[
    [0,1.22],[.46,1.18],[.9,1.56],[1.124,.45],[1.35,-.59],
    [1.642,.45],[1.88,1.54],[2.01,1.61],[2.238,.45],[2.49,-.72],[3,1.19]
  ];
  function staffAngle(t){
    let i=1;
    while(i<keys.length-1 && t>keys[i][0])i++;
    const [t0,v0]=keys[i-1], [t1,v1]=keys[i];
    const u=(t-t0)/(t1-t0);
    // Only the contact poses keep their angular momentum through a key.
    const tangent=k=>[3,5,8].includes(k)
      ? (keys[k+1][1]-keys[k-1][1])/(keys[k+1][0]-keys[k-1][0]) : 0;
    return v0+(v1-v0)*u*u*(3-2*u)
      +(t1-t0)*u*(1-u)*((1-u)*tangent(i-1)-u*tangent(i));
  }
  function animate({t,coil,sweep,settle,ease}){
    const angle=staffAngle(t);
    const strike=Math.exp(-2.9*(angle-.45)**2);
    const charge=ease(.54,.89)-ease(.9,1.12)+ease(1.7,1.98)-ease(2,2.238);
    const lift=.023*sin(t*5.8);
    const follow=sweep-.7*settle;
    body.position.set(-.105+.17*strike+.057*follow,.137+lift-.07*charge,-.032);
    body.rotation.set(.094+.14*charge,.26+.27*strike-.36*charge,-.108*strike+.074*coil);
    head.rotation.set(-.049+.12*charge,-.14*strike-.22*settle,.054*strike);
    crest.position.y=.024*sin(t*6);
    jaw.position.y=-.238-.041*charge;
    for(const eye of eyes) eye.scale.y=.028+.019*strike;
    folds.forEach((fold,i)=>{
      fold.rotation.x=.245+.24*strike+.068*sin(6*t+i);
      fold.rotation.z=(i-3)*.175-.33*strike+.053*sin(t*5+i);
    });
    const guard=1-ease(.52,.91)+settle;
    const recovery=Math.max(0,-angle);
    scythe.position.set(.426+.169*strike-.184*guard,
      .032+.171*charge-.044*follow*(1-strike)+.39*recovery,.348-.141*strike);
    scythe.rotation.z=angle;
    scythe.rotation.y=.07*sin(2*(angle-.45));
    scythe.updateMatrix();
    body.updateMatrix();
    const local=(x,y,z)=>V(x,y,z).applyMatrix4(body.matrix);
    for(const arm of limbs) {
      const s=arm.side;
      const shoulder=local(.317*s,.064,0);
      const grip=V(s>0?0:-.39,0,0).applyMatrix4(scythe.matrix);
      const elbow=shoulder.clone().lerp(grip,.51);
      const bend=Math.sqrt(Math.max(.006,.36**2-shoulder.distanceToSquared(grip)*.25));
      elbow.add(V(s*.85,-.66,.29).normalize().multiplyScalar(bend));
      arm.elbow.position.copy(elbow);
      arm.cuff.position.lerpVectors(elbow,grip,.73);
      align(arm.upper,shoulder,elbow,.085);
      align(arm.fore,elbow,grip,.046);
      const hip=local(.125*s,-.39,0);
      const ankle=V(s*.316,-1.037,.14*s);
      const knee=hip.clone().lerp(ankle,.5);
      knee.z+=.124+.16*charge;
      knee.x+=s*.057+.057*strike;
      arm.knee.position.copy(knee);
      arm.boot.position.copy(ankle); arm.boot.position.z+=.07;
      arm.boot.rotation.y=.22+.32*s;
      align(arm.thigh,hip,knee,.095);
      align(arm.shin,knee,ankle,.058);
    }
    const reverse=t>1.35 && t<1.88;
    trails.forEach((part,i)=>{
      part.visible=strike>.24+i*.12 && t>.9 && t<2.49;
      part.rotation.z=reverse?-1.3-i*.064:-.15+i*.064;
    });
  }
  return {rig,crest,animate};
};
