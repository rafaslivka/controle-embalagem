/* Sessions stay in this tab; authorization is checked by the database. */
const Auth = (() => {
 const storageKey='buiatte.embalagens.session';
 let session=null,role=null,refreshing=null,generation=0;
 try{session=JSON.parse(sessionStorage.getItem(storageKey)||'null')}catch{sessionStorage.removeItem(storageKey)}
 function save(value){session=value;if(value)sessionStorage.setItem(storageKey,JSON.stringify(value));else sessionStorage.removeItem(storageKey)}
 function clear(){generation++;role=null;save(null)}
 async function request(path,body,token){
  const res=await fetch(CONEXAO.url.replace(/\/$/,'')+'/auth/v1/'+path,{method:body?'POST':'GET',headers:{apikey:CONEXAO.chave,'Content-Type':'application/json',...(token?{Authorization:'Bearer '+token}:{})},...(body?{body:JSON.stringify(body)}:{})});
  const data=await res.json().catch(()=>({}));
  if(!res.ok){const e=Error(res.status===429?'Muitas tentativas. Aguarde e tente novamente.':res.status>=500?'Serviço de acesso indisponível. Tente novamente.':'E-mail ou senha inválidos, ou sessão expirada.');e.status=res.status;throw e}
  return data;
 }
 async function token(){
  if(!session)throw Error('Entre para continuar.');
  if(session.expires_at*1000>Date.now()+60000)return session.access_token;
  if(!refreshing){const current=generation;refreshing=request('token?grant_type=refresh_token',{refresh_token:session.refresh_token}).then(s=>{if(current!==generation)throw Error('Sessão encerrada.');save(s);return s.access_token}).catch(e=>{if(current===generation&&[400,401,403].includes(e.status)){clear();window.dispatchEvent(new Event('sessionexpired'))}throw e}).finally(()=>refreshing=null)}
  return refreshing;
 }
 async function login(email,password){clear();save(await request('token?grant_type=password',{email,password}));try{await validate()}catch(e){clear();throw e}}
 async function validate(){await request('user',null,await token());role=await api('emb_perfil',{});if(!['admin','operador'].includes(role)){clear();throw Error('Conta sem acesso ao Controle de Embalagens.')}}
 async function restore(){if(!session)return false;try{await validate();return true}catch(e){if([400,401,403].includes(e.status))clear();throw e}}
 async function logout(){const old=session;clear();if(old)await fetch(CONEXAO.url.replace(/\/$/,'')+'/auth/v1/logout?scope=local',{method:'POST',headers:{apikey:CONEXAO.chave,Authorization:'Bearer '+old.access_token}}).catch(()=>{});}
 return {token,login,restore,logout,clear,isAdmin:()=>role==='admin',hasSession:()=>!!session};
})();
function requireAdmin(){if(!Auth.isAdmin())throw Error('Ação disponível apenas para o administrador.')}
