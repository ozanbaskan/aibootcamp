const all=s=>[...document.querySelectorAll(s)],q=s=>document.querySelector(s)
all('.prompt button').forEach(b=>b.onclick=async()=>{
 const el=b.closest('.prompt').querySelector('pre')
 try{await navigator.clipboard.writeText(el.innerText); b.textContent='Kopyalandı ✓'}catch{const r=document.createRange();r.selectNodeContents(el);getSelection().removeAllRanges();getSelection().addRange(r);b.textContent=document.execCommand('copy')?'Kopyalandı ✓':'Seçildi · Ctrl+C'}
 setTimeout(()=>b.textContent='Kopyala',2400)
})
all('.pic img').forEach(i=>{i.onclick=()=>{q('dialog img').src=i.src;q('dialog img').alt=i.alt;q('dialog').showModal()};i.onkeydown=e=>{if(e.key==='Enter')i.click()}})
q('dialog').onclick=()=>q('dialog').close()
q('select').onchange=e=>location.hash=e.target.value
const boxes=all('input[type=checkbox]'),count=()=>q('#say').textContent=boxes.filter(x=>x.checked).length+' / '+boxes.length
boxes.forEach((b,i)=>{const team=location.pathname.endsWith('02-Ekip.html')
 const oldIndex=team?[0,1,null,null,2,3,4,5,6,7,8,9,null,null,10,11,12,13][i]:i
 let k=(document.body.classList.contains('game')?'oyun1-':'atolye-')+location.pathname+'-'+(oldIndex==null?'extra-'+i:oldIndex);try{b.checked=localStorage.getItem(k)==='1'}catch{}b.onchange=()=>{try{localStorage.setItem(k,b.checked?'1':'0')}catch{}count()}})
count()
const observer=new IntersectionObserver(es=>es.forEach(e=>{if(e.isIntersecting)q('select').value=e.target.id}),{rootMargin:'-14% 0px -70%'})
all('.sheet').forEach(s=>observer.observe(s))
const address=document.querySelector('.repo')
if(address){
 const fields=[...document.querySelectorAll('.prompt pre')].map(el=>[el,el.textContent]).filter(([,s])=>s.includes('[DEPO'))
 function refresh(){
  const m=/^(?:(?:https:\/\/)?github\.com\/)?([a-zA-Z0-9-]{1,39})\/([A-Za-z0-9_-]{1,100})(?:\.git)?\/?$/.exec(address.value.trim())
  const repo=m?m[1]+'/'+m[2]:''
  for(const [el,s] of fields){
   el.textContent=repo?s.replace('[DEPO ADRESİ]','https://github.com/'+repo).replace('[DEPO]',repo):s
   const btn=el.closest('.prompt').querySelector('button')
   btn.disabled=!repo
   btn.textContent=repo?'Kopyala':'Önce depo adresini yaz'
  }
  document.querySelector('#hint').textContent=repo?'Gönderilecek depo → '+repo:'Sadece depo adresini gir. Örnek biçim → github.com/adim/oyunum'
 }
 address.addEventListener('input',refresh)
 refresh()
}