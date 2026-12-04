(() => {
 const key='buiatte.embalagens.theme';
 let theme='light';
 try{if(localStorage.getItem(key)==='dark')theme='dark'}catch{}
 const apply=()=>{
  document.documentElement.dataset.theme=theme;
  const button=document.getElementById('themeToggle');
  if(button){const label=theme==='dark'?'Tema claro':'Tema escuro';button.textContent=label;button.setAttribute('aria-label','Ativar '+label.toLowerCase());button.setAttribute('aria-pressed',String(theme==='dark'))}
 };
 apply();
 document.addEventListener('DOMContentLoaded',()=>{
  apply();document.getElementById('themeToggle').addEventListener('click',()=>{
   theme=theme==='dark'?'light':'dark';apply();try{localStorage.setItem(key,theme)}catch{}
  });
 });
 window.addEventListener('storage',event=>{if(event.key===key){theme=event.newValue==='dark'?'dark':'light';apply()}});
})();
