create table if not exists public.businesses (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(trim(name)) > 0),
  category text not null,
  location text not null,
  address text not null,
  phone text not null,
  description text not null,
  items text[] not null default '{}',
  image_url text not null default '',
  image_urls text[] not null default '{}',
  rating numeric(2,1) not null default 0 check (rating >= 0 and rating <= 5),
  rating_count integer not null default 0 check (rating_count >= 0),
  latitude double precision,
  longitude double precision,
  is_active boolean not null default true,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.businesses
  add column if not exists latitude double precision,
  add column if not exists longitude double precision,
  add column if not exists image_urls text[] not null default '{}',
  add column if not exists rating_count integer not null default 0;

update public.businesses
set image_urls = array[image_url]
where coalesce(image_url, '') <> ''
  and coalesce(cardinality(image_urls), 0) = 0;

create table if not exists public.user_roles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  is_admin boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.business_ratings (
  business_id uuid not null references public.businesses(id) on delete cascade,
  reviewer_id uuid not null,
  rating smallint not null check (rating between 1 and 5),
  created_at timestamptz not null default now(),
  primary key (business_id, reviewer_id)
);

alter table public.businesses enable row level security;
alter table public.user_roles enable row level security;
alter table public.business_ratings enable row level security;

create or replace function public.current_user_is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.user_roles
    where user_id = auth.uid() and is_admin = true
  );
$$;

drop policy if exists "Anyone can read business ratings" on public.business_ratings;
drop policy if exists "Admins can read business ratings" on public.business_ratings;
create policy "Admins can read business ratings"
on public.business_ratings for select
to authenticated
using (public.current_user_is_admin());

drop policy if exists "Visitors can submit business ratings" on public.business_ratings;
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

drop trigger if exists business_ratings_refresh on public.business_ratings;
create trigger business_ratings_refresh
after insert on public.business_ratings
for each row execute function public.refresh_business_rating();
grant select on public.business_ratings to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'business-images',
  'business-images',
  true,
  10485760,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Admins can upload business images" on storage.objects;
create policy "Admins can upload business images"
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'business-images'
  and public.current_user_is_admin()
);

drop policy if exists "Admins can update business images" on storage.objects;
create policy "Admins can update business images"
on storage.objects for update
to authenticated
using (
  bucket_id = 'business-images'
  and public.current_user_is_admin()
)
with check (
  bucket_id = 'business-images'
  and public.current_user_is_admin()
);

drop policy if exists "Admins can delete business images" on storage.objects;
create policy "Admins can delete business images"
on storage.objects for delete
to authenticated
using (
  bucket_id = 'business-images'
  and public.current_user_is_admin()
);

drop policy if exists "Anyone can read active businesses" on public.businesses;
create policy "Anyone can read active businesses"
on public.businesses for select
to anon, authenticated
using (is_active = true);

drop policy if exists "Admins can create businesses" on public.businesses;
create policy "Admins can create businesses"
on public.businesses for insert
to authenticated
with check (public.current_user_is_admin() and created_by = auth.uid());

drop policy if exists "Admins can update businesses" on public.businesses;
create policy "Admins can update businesses"
on public.businesses for update
to authenticated
using (public.current_user_is_admin())
with check (public.current_user_is_admin());

drop policy if exists "Admins can delete businesses" on public.businesses;
create policy "Admins can delete businesses"
on public.businesses for delete
to authenticated
using (public.current_user_is_admin());

drop policy if exists "Users can read their own role" on public.user_roles;
create policy "Users can read their own role"
on public.user_roles for select
to authenticated
using (user_id = auth.uid());

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists businesses_set_updated_at on public.businesses;
create trigger businesses_set_updated_at
before update on public.businesses
for each row execute function public.set_updated_at();

-- After creating an admin account in Authentication > Users, run:
-- insert into public.user_roles (user_id, is_admin)
-- values ('PASTE_AUTH_USER_UUID_HERE', true)
-- on conflict (user_id) do update set is_admin = excluded.is_admin;
