const all=s=>[...document.querySelectorAll(s)],q=s=>document.querySelector(s)
all('.prompt button').forEach(b=>b.onclick=async()=>{
 const el=b.closest('.prompt').querySelector('pre')
 try{await navigator.clipboard.writeText(el.innerText); b.textContent='Kopyalandı ✓'}catch{const r=document.createRange();r.selectNodeContents(el);getSelection().removeAllRanges();getSelection().addRange(r);b.textContent=document.execCommand('copy')?'Kopyalandı ✓':'Seçildi · Ctrl+C'}
 setTimeout(()=>b.textContent='Kopyala',2400)
})
all('.pic img').forEach(i=>{i.onclick=()=>{q('dialog img').src=i.src;q('dialog img').alt=i.alt;q('dialog').showModal()};i.onkeydown=e=>{if(e.key==='Enter')i.click()}})
q('dialog').onclick=()=>q('dialog').close()
q('select').onchange=e=>location.hash=e.target.value
const boxes=all('input'),count=()=>q('#say').textContent=boxes.filter(x=>x.checked).length+' / '+boxes.length
boxes.forEach((b,i)=>{const team=location.pathname.endsWith('02-Ekip.html')
 const oldIndex=team?[0,1,null,null,2,3,4,5,6,7,8,9,null,null,10,11,12,13][i]:i
 let k='atolye-'+location.pathname+'-'+(oldIndex==null?'extra-'+i:oldIndex);try{b.checked=localStorage.getItem(k)==='1'}catch{}b.onchange=()=>{try{localStorage.setItem(k,b.checked?'1':'0')}catch{}count()}})
count()
const observer=new IntersectionObserver(es=>es.forEach(e=>{if(e.isIntersecting)q('select').value=e.target.id}),{rootMargin:'-14% 0px -70%'})
all('.sheet').forEach(s=>observer.observe(s))