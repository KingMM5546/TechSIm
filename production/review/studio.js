import * as T from "three"
import {GLTFLoader} from "three/addons/loaders/GLTFLoader.js"
import {OrbitControls} from "three/addons/controls/OrbitControls.js"
import {RoomEnvironment} from "three/addons/environments/RoomEnvironment.js"
const $=s=>document.getElementById(s), pars=new URLSearchParams(location.search)
const {models,music,effects,refs}=window.techsim, buttons=[]
let active, turntable=false,wire=false, prev=0, baseRadius=1, selected=0, busy=false, pending, latest=0
function node(type,root,txt=''){let el=document.createElement(type);root.appendChild(el);el.textContent=txt;return el}
const catalog=$('catalog')
models.forEach(([id,name],idx)=>{
 if([0,4,9].includes(idx))node('small',catalog,idx===0?'Runway  /  Garage':idx===4?'Runway  /  Customers':'In-game versions')
 const btn=node('button',catalog)
 node('span',btn,String(idx+1).padStart(2,'0')).className='idx'
 node('span',btn,name);buttons.push(btn);btn.onclick=()=>pick(idx)
})
const decks=[]
for(const [id,title,subtitle] of music){
 let rec=node('div',$('music'));rec.className='record'
 node("small",rec,"Track 0"+(decks.length+1));node('h3',rec,title);node('p',rec,subtitle)
 let btn=node('button',rec,'Play original instead')
 btn.className='chip'
 btn.style.cssText='color:#1b4639;margin-top:8px;padding:7px 12px'
 let remix=true
 btn.onclick=()=>{
     remix=!remix
   a.src='audio/'+id+(remix?'-lofi.ogg':'.mp3')
   btn.textContent=remix?'Play original instead':'Play lo-fi mix instead'
   a.play().catch(()=>{})
 }
 let a=node('audio',rec);a.src='audio/'+id+'-lofi.ogg';a.preload='metadata';a.controls=true
 a.onplay=()=>decks.forEach(b=>{if(a!==b)b.pause()})
 decks.push(a)
}
let fx=new Audio(),last
fx.onended=()=>last?.classList.remove("playing")
for(const [id,title] of effects){
 const b=node('button',$('fx'),title)
 b.onclick=()=>{
    if(last===b&&!fx.paused){fx.pause();last.classList.remove("playing");return}
    last?.classList.remove("playing");last=b;b.classList.add("playing")
    fx.src='audio/'+id+'.mp3';fx.volume=.68;fx.play().catch(e=>{if(e.name!=='AbortError')b.classList.remove('playing')})
 }
}
for (const [id,name] of refs){
 let a=node('a',$('refsdiv'));a.href='imagegen/'+id+'.png';a.target='_blank'
 let im=node('img',a);im.loading='lazy';im.alt=name;im.src=a.href
 node('h3',a,name)
}
if(pars.has('shot'))document.body.classList.add('shot')
let canvas=$('model'), renderer
try{renderer=new T.WebGLRenderer({antialias:true,alpha:true,canvas,preserveDrawingBuffer:false})}
catch(e){$('loading').textContent='3D requires WebGL 2. Use the GLB download or open the review in another browser.'}
const camera=new T.PerspectiveCamera(32,1,.01,80)
const scene=new T.Scene(), space=new T.Group()
const loader=new GLTFLoader()
scene.add(space)
const controls=new OrbitControls(camera,canvas)
controls.enableDamping=true
controls.dampingFactor=.115
controls.minDistance=.45
controls.maxDistance=12
let dirty=true,auto=false
function render(){dirty=true}
controls.addEventListener('change',render)
function toggle(state){turntable=state;$('spin').setAttribute('aria-pressed',String(turntable))}
function flat(on){
 wire=on;$('surface').setAttribute('aria-pressed',String(wire))
 active?.traverse(n=>{if(n.isMesh)n.material.wireframe=on})
 render()
}
function pose(yaw=.30,el=.22){
 toggle(false);controls.reset()
 const z=baseRadius*Math.cos(el)
 camera.position.set(Math.sin(yaw)*z,baseRadius*Math.sin(el),Math.cos(yaw)*z)
 controls.target.set(0,0,0)
 camera.lookAt(0,0,0);controls.update();render()
}
$('front').onclick=()=>pose(0,.05)
$('back').onclick=()=>pose(Math.PI,.08)
$('spin').onclick=()=>toggle(!turntable)
$('reset').onclick=()=>{flat(false);pose()}
$('surface').onclick=()=>flat(!wire)
controls.addEventListener('start',()=>toggle(false))
function lights(){
 renderer.toneMapping=T.ACESFilmicToneMapping;renderer.toneMappingExposure=1.1
 renderer.setPixelRatio(Math.min(2,window.devicePixelRatio))
 renderer.outputColorSpace=T.SRGBColorSpace
 const pmrem=new T.PMREMGenerator(renderer),room=new RoomEnvironment()
 scene.environment=pmrem.fromScene(room,.035).texture
 scene.environmentIntensity=.60
 room.dispose();pmrem.dispose()
 const key=new T.DirectionalLight(0xffedda,1.4)
 key.position.set(-4,5,4);scene.add(key)
 const rim=new T.DirectionalLight(0xffefce,1.85)
 rim.position.set(5,3,-4);scene.add(rim)
 const ground=document.createElement("canvas");ground.width=ground.height=192
 const ctx=ground.getContext("2d"),gradient=ctx.createRadialGradient(96,96,4,96,96,96)
 gradient.addColorStop(0,"rgba(50,36,24,.28)");gradient.addColorStop(.44,"rgba(50,36,24,.14)");gradient.addColorStop(1,"rgba(50,36,24,0)")
 ctx.fillStyle=gradient;ctx.fillRect(0,0,192,192)
 const shadow=new T.Mesh(new T.PlaneGeometry(1,1),new T.MeshBasicMaterial({map:new T.CanvasTexture(ground),transparent:true,depthWrite:false}))
 shadow.rotation.x=-Math.PI/2;shadow.name='ground';scene.add(shadow)
 new ResizeObserver(resize).observe(canvas.parentElement)
 resize()
}
function resize(){
 let w=canvas.clientWidth,h=canvas.clientHeight
 renderer.setSize(w,h,false);camera.aspect=w/h;camera.updateProjectionMatrix();render()
}
function dispose(obj){
 if(!obj)return
 space.remove(obj)
 let seen=new Set()
 obj.traverse(n=>{if(n.isMesh){
    n.geometry.dispose()
    if(!seen.has(n.material)){for(let t of Object.values(n.material))if(t?.isTexture){t.dispose();t.image?.close?.()} n.material.dispose();seen.add(n.material)}
 }})
}
function pick(idx){
 if(idx<0||idx>=models.length)return
 const [id,name,desc,path,theta]=models[idx]
 selected=idx
 toggle(false)
 buttons.forEach((el,n)=>el.setAttribute('aria-pressed',String(n===idx)))
 $('tag').textContent=idx<9?'Runway  /  Original  GLB':'TechSim  /  Adapted  GLB'
 $('title').textContent=name;$('notes').textContent=desc
 $('file').href=path;$('file').textContent=idx<9?'Original GLB':'Game GLB'
 if(!renderer)return
 document.body.dataset.loaded=''
 $('loading').textContent="Opening the model…";$('info').textContent=''
 pending=idx
 work()
}
function work(){
 if(busy||pending==null)return
 busy=true
 let idx=pending;pending=null
 const [id,name,desc,path,theta]=models[idx]
 dispose(active);active=null;render()
 let script=document.createElement("script")
 function failed(e){console.warn(e);$('loading').textContent='Could not display this model. The GLB is available below.';script.remove();busy=false;work()}
 script.onerror=failed
 script.onload=()=>{
    let data=window.techsimModel;window.techsimModel=null;script.remove()
    const bin=atob(data);data=null
    const bytes=new Uint8Array(bin.length)
    for(let n=0;n<bin.length;n++)bytes[n]=bin.charCodeAt(n)
    loader.parse(bytes.buffer,'',gltf=>{
      busy=false
      if(idx!==selected){dispose(gltf.scene);work();return}
      active=new T.Group();active.add(gltf.scene);space.add(active)
      gltf.scene.rotateY(theta*Math.PI/180)
      let box=new T.Box3().setFromObject(gltf.scene,true)
      let sz=box.getSize(new T.Vector3()),mid=box.getCenter(new T.Vector3())
      let scale=2/Math.max(sz.y,sz.x,sz.z)
      active.scale.setScalar(scale)
      active.position.copy(mid).multiplyScalar(-scale)
      let shade=scene.getObjectByName("ground")
      shade.scale.set(1.42*sz.x*scale,Math.max(.67,1.45*sz.z*scale),1)
      shade.position.y=-sz.y*.5*scale-.002
      let tris=0
      active.traverse(n=>{if(n.isMesh){tris+=(n.geometry.index?.count||n.geometry.attributes.position.count)/3
       if(n.material.map)n.material.map.anisotropy=Math.min(8,renderer.capabilities.getMaxAnisotropy())}})
      $('info').textContent=tris.toLocaleString('en-US')+' triangles  /  '+(bin.length/1e6).toFixed(1)+' MB'
      $('loading').textContent=''
      baseRadius=(pars.has('shot')?4.02:4.68)*Math.max(.85,Math.min(2.15,Math.max(sz.y,sz.x/camera.aspect,sz.z*.63)*scale/2))
      flat(false);pose(pars.has('yaw')?Number(pars.get('yaw')):.32,idx>=4&&idx<9?.077:.25)
      document.body.dataset.loaded=id
      work()
    },failed)
 }
 script.src='library/'+id+'.js'
 document.head.appendChild(script)
}
function animate(t){
 let dt=Math.min(.075,(t-prev)/1000);prev=t
 if(turntable){controls.autoRotate=true;controls.autoRotateSpeed=2.4}else controls.autoRotate=false
 controls.update(dt)
 if(dirty&&renderer){renderer.render(scene,camera);dirty=false}
 requestAnimationFrame(animate)
}
if(renderer)lights()
pick(Math.max(0,models.findIndex(e=>e[0]===pars.get('model'))))
if(renderer)requestAnimationFrame(animate)
window.addEventListener("keydown",e=>{
 if(e.key==="ArrowRight"||e.key==="ArrowLeft"){pick((selected+(e.key==="ArrowLeft"?-1:1)+models.length)%models.length);buttons[selected].focus()}
})
