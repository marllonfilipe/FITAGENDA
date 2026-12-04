-- Executar no SQL Editor do Supabase.
create table if not exists public.perfis (
 id_perfil bigint generated always as identity primary key,
 user_id uuid not null unique references auth.users(id) on delete cascade,
 nome text not null,
 perfil text not null default 'user' check (perfil in ('admin','user','professor')),
 created_at timestamptz not null default now()
);
create table if not exists public.modalidades (
 id_modalidade bigint generated always as identity primary key,
 nome text not null unique,
 descricao text not null default '',
 ativo boolean not null default true
);
create table if not exists public.treinos (
 id_treino bigint generated always as identity primary key,
 id_modalidade bigint not null references public.modalidades(id_modalidade) on delete restrict,
 nome text not null,
 descricao text not null default '',
 duracao integer not null check(duracao between 10 and 300),
 nivel text not null,
 professor text not null default ''
);
create table if not exists public.horarios (
 id_horario bigint generated always as identity primary key,
 id_treino bigint not null references public.treinos(id_treino) on delete restrict,
 data date not null,
 horario time not null,
 vaga integer not null check(vaga>0),
 status text not null default 'disponível' check(status in ('disponível','cancelado')),
 unique(id_treino,data,horario)
);
create table if not exists public.agendamentos (
 id_agendamento bigint generated always as identity primary key,
 id_horario bigint not null references public.horarios(id_horario) on delete restrict,
 user_id uuid not null references auth.users(id) on delete cascade,
 data_agendamento timestamptz not null default now(),
 status text not null default 'confirmado' check(status in ('confirmado','cancelado'))
);
create unique index if not exists uniq_reserva_ativa on public.agendamentos(id_horario,user_id) where status='confirmado';

-- SECURITY DEFINER evita recursão da política de leitura de perfis.
create or replace function public.is_admin() returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.perfis p where p.user_id=(select auth.uid()) and p.perfil in ('admin','professor'));
$$;
revoke all on function public.is_admin() from public;
grant execute on function public.is_admin() to authenticated;

alter table public.perfis enable row level security;
alter table public.modalidades enable row level security;
alter table public.treinos enable row level security;
alter table public.horarios enable row level security;
alter table public.agendamentos enable row level security;

create policy "Perfil próprio ou admin lê" on public.perfis for select to authenticated using (user_id=(select auth.uid()) or public.is_admin());
create policy "Admin cadastra perfis" on public.perfis for insert to authenticated with check (public.is_admin());
create policy "Admin edita perfis" on public.perfis for update to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "Admin exclui perfis" on public.perfis for delete to authenticated using (public.is_admin());

create policy "Todos autenticados veem modalidades" on public.modalidades for select to authenticated using (ativo or public.is_admin());
create policy "Admin cria modalidades" on public.modalidades for insert to authenticated with check (public.is_admin());
create policy "Admin edita modalidades" on public.modalidades for update to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "Admin exclui modalidades" on public.modalidades for delete to authenticated using (public.is_admin());

create policy "Todos autenticados veem treinos" on public.treinos for select to authenticated using (public.is_admin() or exists(select 1 from public.modalidades m where m.id_modalidade=id_modalidade and m.ativo));
create policy "Admin cria treinos" on public.treinos for insert to authenticated with check (public.is_admin());
create policy "Admin edita treinos" on public.treinos for update to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "Admin exclui treinos" on public.treinos for delete to authenticated using (public.is_admin());

create policy "Todos autenticados veem horários" on public.horarios for select to authenticated using (public.is_admin() or status='disponível');
create policy "Admin cria horários" on public.horarios for insert to authenticated with check (public.is_admin());
create policy "Admin edita horários" on public.horarios for update to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "Admin exclui horários" on public.horarios for delete to authenticated using (public.is_admin());

create policy "Aluno vê próprias reservas e admin todas" on public.agendamentos for select to authenticated using(user_id=(select auth.uid()) or public.is_admin());
create policy "Aluno cria própria reserva" on public.agendamentos for insert to authenticated with check (user_id=(select auth.uid()) and status='confirmado');
create policy "Admin ou titular cancela" on public.agendamentos for update to authenticated using(user_id=(select auth.uid()) or public.is_admin()) with check(status='cancelado' and (user_id=(select auth.uid()) or public.is_admin()));
create policy "Admin exclui reservas" on public.agendamentos for delete to authenticated using(public.is_admin());


-- Segurança efetiva: reservas exclusivamente por RPC.
alter table public.modalidades add column if not exists icon text not null default '💪';
drop policy "Aluno cria própria reserva" on public.agendamentos;
drop policy "Admin ou titular cancela" on public.agendamentos;
drop policy "Admin exclui reservas" on public.agendamentos;
revoke insert,update,delete on public.agendamentos from authenticated,anon;
revoke insert,update,delete on public.perfis from authenticated,anon;
create or replace function public.criar_perfil() returns trigger language plpgsql security definer set search_path='' as $
declare v_perfil text;
begin
  v_perfil := case when new.raw_user_meta_data->>'perfil' = 'professor' then 'professor' else 'user' end;
  insert into public.perfis(user_id,nome,perfil)
  values(new.id,coalesce(nullif(new.raw_user_meta_data->>'nome',''),new.email,'Aluno'),v_perfil)
  on conflict (user_id) do update set nome=excluded.nome, perfil=excluded.perfil;
  return new;
end;
$;
create trigger criar_perfil_auth after insert on auth.users for each row execute function public.criar_perfil();
insert into public.perfis(user_id,nome) select id,coalesce(email,'Aluno') from auth.users on conflict(user_id) do nothing;
create function public.reservar_horario(p_horario bigint) returns void language plpgsql security definer set search_path='' as $$
declare h public.horarios%rowtype; begin
if auth.uid() is null or not exists(select 1 from public.perfis where user_id=auth.uid() and perfil='user') then raise exception 'Acesso restrito a alunos'; end if;
select * into h from public.horarios where id_horario=p_horario for update;
if not found or h.status<>'disponível' or (h.data+h.horario) <= (now() at time zone 'America/Sao_Paulo') or not exists(select 1 from public.treinos t join public.modalidades m using(id_modalidade) where t.id_treino=h.id_treino and m.ativo) then raise exception 'Horário indisponível'; end if;
if (select count(*) from public.agendamentos where id_horario=p_horario and status='confirmado')>=h.vaga then raise exception 'Sem vagas'; end if;
insert into public.agendamentos(id_horario,user_id) values(p_horario,auth.uid()); end; $$;
create function public.cancelar_reserva(p_agendamento bigint) returns void language plpgsql security definer set search_path='' as $$ begin
if auth.uid() is null then raise exception 'Não autenticado'; end if;
update public.agendamentos set status='cancelado' where id_agendamento=p_agendamento and status='confirmado' and (user_id=auth.uid() or public.is_admin()); if not found then raise exception 'Reserva indisponível'; end if; end; $$;
create function public.ocupacao_horarios() returns table(id_horario bigint,total bigint) language sql stable security definer set search_path='' as $$ select a.id_horario,count(*) from public.agendamentos a where auth.uid() is not null and a.status='confirmado' group by a.id_horario $$;
revoke all on function public.reservar_horario(bigint),public.cancelar_reserva(bigint),public.ocupacao_horarios() from public,anon;
grant execute on function public.reservar_horario(bigint),public.cancelar_reserva(bigint),public.ocupacao_horarios() to authenticated;
-- Corrige a referência correlacionada e preserva histórico de reservas próprias.
drop policy "Todos autenticados veem treinos" on public.treinos;
create policy treino_leitura on public.treinos for select to authenticated using(public.is_admin() or exists(select 1 from public.modalidades m where m.id_modalidade=treinos.id_modalidade and m.ativo) or exists(select 1 from public.horarios h join public.agendamentos a using(id_horario) where h.id_treino=treinos.id_treino and a.user_id=auth.uid()));
drop policy "Todos autenticados veem horários" on public.horarios;
create policy horario_leitura on public.horarios for select to authenticated using(public.is_admin() or status='disponível' or exists(select 1 from public.agendamentos a where a.id_horario=horarios.id_horario and a.user_id=auth.uid()));
create function public.validar_capacidade() returns trigger language plpgsql security definer set search_path='' as $$ begin if new.vaga < (select count(*) from public.agendamentos where id_horario=old.id_horario and status='confirmado') then raise exception 'Capacidade inferior às reservas confirmadas'; end if; return new; end; $$;
create trigger validar_capacidade before update on public.horarios for each row execute function public.validar_capacidade();


-- Permissões necessárias para o PostgREST e para gravações autenticadas.
alter table public.perfis drop constraint if exists perfis_perfil_check;
alter table public.perfis add constraint perfis_perfil_check check (perfil in ('admin','user','professor'));
grant usage on schema public to authenticated;
grant select, insert, update, delete on table public.perfis, public.modalidades, public.treinos, public.horarios, public.agendamentos to authenticated;
grant usage, select on all sequences in schema public to authenticated;
grant execute on all functions in schema public to authenticated;
