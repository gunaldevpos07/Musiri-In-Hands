-- Run this once in Supabase SQL Editor when upgrading an existing Musiri app DB.
alter table public.businesses
  add column if not exists image_urls text[] not null default '{}',
  add column if not exists rating_count integer not null default 0;

alter table public.businesses
  alter column rating set default 0;

update public.businesses
set image_urls = array[image_url]
where coalesce(image_url, '') <> ''
  and coalesce(cardinality(image_urls), 0) = 0;

create table if not exists public.business_ratings (
  business_id uuid not null references public.businesses(id) on delete cascade,
  reviewer_id uuid not null,
  rating smallint not null check (rating between 1 and 5),
  created_at timestamptz not null default now(),
  primary key (business_id, reviewer_id)
);

alter table public.business_ratings enable row level security;

drop policy if exists "Anyone can read business ratings"
  on public.business_ratings;
drop policy if exists "Admins can read business ratings"
  on public.business_ratings;
create policy "Admins can read business ratings"
on public.business_ratings for select
to authenticated
using (public.current_user_is_admin());

drop policy if exists "Visitors can submit business ratings"
  on public.business_ratings;
revoke insert on public.business_ratings from anon, authenticated;

create or replace function public.get_business_rating_for_reviewer(
  p_business_id uuid,
  p_reviewer_id uuid
)
returns integer
language sql
stable
security definer
set search_path = public
as $$
  select rating::integer
  from public.business_ratings
  where business_id = p_business_id and reviewer_id = p_reviewer_id;
$$;

revoke all on function public.get_business_rating_for_reviewer(uuid, uuid)
  from public;
grant execute on function public.get_business_rating_for_reviewer(uuid, uuid)
  to anon, authenticated;

create or replace function public.submit_business_rating(
  p_business_id uuid,
  p_reviewer_id uuid,
  p_rating integer
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if p_rating < 1 or p_rating > 5 then
    raise exception 'Rating must be between 1 and 5'
      using errcode = '22023';
  end if;

  if not exists (
    select 1 from public.businesses
    where id = p_business_id and is_active = true
  ) then
    raise exception 'Business not found or inactive'
      using errcode = 'P0002';
  end if;

  insert into public.business_ratings (business_id, reviewer_id, rating)
  values (p_business_id, p_reviewer_id, p_rating);
  return true;
end;
$$;

revoke all on function public.submit_business_rating(uuid, uuid, integer)
  from public;
grant execute on function public.submit_business_rating(uuid, uuid, integer)
  to anon, authenticated;

create or replace function public.refresh_business_rating()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.businesses
  set rating = coalesce(
        (select avg(rating)::numeric(2, 1)
         from public.business_ratings
         where business_id = new.business_id),
        0
      ),
      rating_count = (
        select count(*)::integer
        from public.business_ratings
        where business_id = new.business_id
      )
  where id = new.business_id;
  return new;
end;
$$;

drop trigger if exists business_ratings_refresh
  on public.business_ratings;
create trigger business_ratings_refresh
after insert on public.business_ratings
for each row execute function public.refresh_business_rating();

update public.businesses b
set rating = coalesce(ratings.average_rating, 0),
    rating_count = coalesce(ratings.rating_count, 0)
from (
  select business_id,
         avg(rating)::numeric(2, 1) as average_rating,
         count(*)::integer as rating_count
  from public.business_ratings
  group by business_id
) ratings
where b.id = ratings.business_id;

update public.businesses b
set rating = 0, rating_count = 0
where not exists (
  select 1
  from public.business_ratings r
  where r.business_id = b.id
);

grant select on public.business_ratings to authenticated;
