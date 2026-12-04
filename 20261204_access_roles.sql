-- Only applies to the dedicated Controle de Embalagens project.
create table embalagens_app.acessos (
 email text primary key,
 perfil text not null check (perfil in ('admin','operador'))
);
alter table embalagens_app.acessos enable row level security;
revoke all on embalagens_app.acessos from public,anon,authenticated;
insert into embalagens_app.acessos(email,perfil) values
 ('adm@controle.com.br','admin'),('operador@buiatte.com.br','operador');

create function public.emb_perfil() returns text language sql stable security definer set search_path='' as $$
 select a.perfil from embalagens_app.acessos a join auth.users u on lower(u.email)=a.email
 where u.id=auth.uid() and u.email_confirmed_at is not null and u.deleted_at is null
 and (u.banned_until is null or u.banned_until < now())
$$;
revoke all on function public.emb_perfil() from public,anon;
grant execute on function public.emb_perfil() to authenticated;

create function embalagens_app.exigir_acesso(escrita boolean default false) returns void
 language plpgsql stable security definer set search_path='' as $$
declare perfil text;
begin
 perfil=public.emb_perfil();
 if perfil is null or (escrita and perfil<>'admin') then
   raise exception 'Acesso negado' using errcode='42501';
 end if;
end $$;
revoke all on function embalagens_app.exigir_acesso(boolean) from public,anon,authenticated;

-- Preserve the existing business rules in the private schema.
alter function public.emb_ler() set schema embalagens_app;
alter function public.emb_salvar(integer,jsonb) set schema embalagens_app;
alter function public.emb_listar(text) set schema embalagens_app;
alter function public.emb_arquivo(uuid) set schema embalagens_app;
alter function public.emb_anexar(uuid,text,text,text,text) set schema embalagens_app;
alter function public.emb_editar_foto(uuid,text,text,text,text,text) set schema embalagens_app;
revoke all on all functions in schema embalagens_app from public,anon,authenticated;
revoke all on schema embalagens_app from public,anon,authenticated;

create function public.emb_ler() returns jsonb language plpgsql stable security definer set search_path='' as $$
declare payload jsonb; data jsonb; filtered jsonb;
begin
 perform embalagens_app.exigir_acesso();
 payload=embalagens_app.emb_ler();
 if public.emb_perfil()='admin' then return payload; end if;
 data=payload->'dados';
 if data is null or data='null'::jsonb then return payload; end if;
 select coalesce(jsonb_object_agg(key,value),'{}'::jsonb) into filtered
 from jsonb_each(data) where key=any(array['aliases','links','manuals','kits','serialBoxes','packingGuides','materialEdits']);
 filtered=filtered || jsonb_build_object('orders','[]'::jsonb,'pending','[]'::jsonb,'config','[0,0,0]'::jsonb,
 'boxes',(select coalesce(jsonb_agg(jsonb_build_array(b->0,b->1,b->2,b->3,b->4,b->5)),'[]'::jsonb) from jsonb_array_elements(data->'boxes') b),
 'history',(select coalesce(jsonb_agg(jsonb_build_array(h->0,h->1,h->2)),'[]'::jsonb) from jsonb_array_elements(data->'history') h));
 return jsonb_build_object('rev',payload->'rev','dados',filtered);
end $$;
create function public.emb_salvar(anterior integer,novo jsonb) returns integer language plpgsql security definer set search_path='' as $$
begin perform embalagens_app.exigir_acesso(true);return embalagens_app.emb_salvar(anterior,novo);end $$;
create function public.emb_listar(codigo text) returns jsonb language plpgsql stable security definer set search_path='' as $$
begin perform embalagens_app.exigir_acesso();return embalagens_app.emb_listar(codigo);end $$;
create function public.emb_arquivo(uid uuid) returns text language plpgsql stable security definer set search_path='' as $$
begin perform embalagens_app.exigir_acesso();return embalagens_app.emb_arquivo(uid);end $$;
create function public.emb_anexar(uid uuid,codigo text,titulo text,mime text,conteudo text) returns boolean language plpgsql security definer set search_path='' as $$
begin perform embalagens_app.exigir_acesso(true);return embalagens_app.emb_anexar(uid,codigo,titulo,mime,conteudo);end $$;
create function public.emb_editar_foto(uid uuid,codigo text,titulo text,mime text,conteudo text,anterior text) returns boolean language plpgsql security definer set search_path='' as $$
begin perform embalagens_app.exigir_acesso(true);return embalagens_app.emb_editar_foto(uid,codigo,titulo,mime,conteudo,anterior);end $$;
revoke all on function public.emb_ler(),public.emb_salvar(integer,jsonb),public.emb_listar(text),public.emb_arquivo(uuid),public.emb_anexar(uuid,text,text,text,text),public.emb_editar_foto(uuid,text,text,text,text,text) from public,anon;
grant execute on function public.emb_ler(),public.emb_salvar(integer,jsonb),public.emb_listar(text),public.emb_arquivo(uuid),public.emb_anexar(uuid,text,text,text,text),public.emb_editar_foto(uuid,text,text,text,text,text) to authenticated;
