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

alter table public.businesses
  add column if not exists latitude double precision,
  add column if not exists longitude double precision;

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
