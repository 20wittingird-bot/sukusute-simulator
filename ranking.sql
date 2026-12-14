-- Run once in Supabase SQL editor. Enable anonymous sign-ins separately.
create table public.sukusute_scores (
  season text not null, era text not null check (era in ('103','104','105')),
  player uuid not null references auth.users(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 20),
  score numeric(40,0) not null check (score >= 0),
  updated_at timestamptz not null default now(), primary key(season,era,player)
);
alter table public.sukusute_scores enable row level security;
revoke all on public.sukusute_scores from anon,authenticated;
create function public.submit_score(p_era text,p_name text,p_score text) returns jsonb
language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null or p_era not in ('103','104','105') or p_era is null or p_name is null or char_length(trim(p_name)) not between 1 and 20 or p_score is null or p_score !~ '^[0-9]{1,40}$' then raise exception 'invalid submission'; end if;
 insert into public.sukusute_scores as s(season,era,player,name,score) values('0.24.5',p_era,auth.uid(),trim(p_name),p_score::numeric)
 on conflict(season,era,player) do update set score=excluded.score,name=excluded.name,updated_at=now() where excluded.score>s.score;
 return jsonb_build_object('ok',true);
end $$;
create function public.get_ranking(p_era text) returns jsonb
language sql stable security definer set search_path='' as $$
 with ranked as (select player,name,score, row_number() over(order by score desc,updated_at asc,player) as rank from public.sukusute_scores where season='0.24.5' and era=p_era),
 top_rows as (select rank,name,score::text as score from ranked order by rank limit 100)
 select jsonb_build_object('top',coalesce((select jsonb_agg(to_jsonb(t) order by rank) from top_rows t),'[]'::jsonb),'mine',(select jsonb_build_object('rank',rank,'score',score::text) from ranked where player=auth.uid()));
$$;
revoke all on function public.submit_score(text,text,text), public.get_ranking(text) from public,anon;
grant execute on function public.submit_score(text,text,text), public.get_ranking(text) to authenticated;
