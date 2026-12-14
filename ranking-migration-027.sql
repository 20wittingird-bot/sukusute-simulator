begin;
create table if not exists public.sukusute_runs (
 player uuid not null references auth.users(id) on delete cascade,
 era text not null check (era in ('103','104','105')),
 ticket uuid not null default gen_random_uuid(),
 started_at timestamptz not null default clock_timestamp(),
 primary key(player,era)
);
alter table public.sukusute_runs enable row level security;
revoke all on public.sukusute_runs from public,anon,authenticated;
create or replace function public.begin_rank_run(p_era text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare v_ticket uuid;
begin
 if auth.uid() is null or p_era is null or p_era not in ('103','104','105') then raise exception 'invalid run'; end if;
 insert into public.sukusute_runs(player,era) values(auth.uid(),p_era)
 on conflict(player,era) do update set ticket=gen_random_uuid(),started_at=clock_timestamp()
 returning ticket into v_ticket;
 return jsonb_build_object('ticket',v_ticket);
end $$;
create or replace function public.submit_rank_run(p_era text,p_name text,p_score text,p_ticket uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare v_start timestamptz; v_duration integer;
begin
 if auth.uid() is null or p_era is null or p_era not in ('103','104','105') or p_name is null or char_length(trim(p_name)) not between 1 and 20 or p_score is null or p_score !~ '^[0-9]{1,40}$' or p_ticket is null then raise exception 'invalid submission'; end if;
 v_duration := case p_era when '103' then 80 when '104' then 128 else 103 end;
 select started_at into v_start from public.sukusute_runs where player=auth.uid() and era=p_era and ticket=p_ticket for update;
 if not found or clock_timestamp()-v_start < make_interval(secs=>v_duration-2) or clock_timestamp()-v_start > interval '24 hours' then raise exception 'invalid or expired run'; end if;
 delete from public.sukusute_runs where player=auth.uid() and era=p_era and ticket=p_ticket;
 insert into public.sukusute_scores as s(season,era,player,name,score) values('0.24.5',p_era,auth.uid(),trim(p_name),p_score::numeric)
 on conflict(season,era,player) do update set score=excluded.score,name=excluded.name,updated_at=now() where excluded.score>s.score;
 return jsonb_build_object('ok',true);
end $$;
revoke all on function public.begin_rank_run(text),public.submit_rank_run(text,text,text,uuid) from public,anon,authenticated;
grant execute on function public.begin_rank_run(text),public.submit_rank_run(text,text,text,uuid) to authenticated;
revoke all on function public.submit_score(text,text,text) from public,anon,authenticated;
commit;
