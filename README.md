# Musiri in Hands

A Flutter app for the Musiri local business directory, backed by Supabase.

## Features

- User view of shops, gyms, stores, workshops, hotels, restaurants, and services
- Search and category filters
- Admin-only email/password login, hidden from the public browse screen
- Add, edit, and delete business entries from the admin dashboard
- Add a gallery of up to eight photos for each business
- View business details, browse photos, and submit one rating per app installation
- Open business locations in Google Maps and call owners from listing cards
- Supabase PostgreSQL storage with Row Level Security
- Supabase email/password authentication for administrators
- Android project included for mobile builds

## Run the app

1. Install Flutter SDK on your machine.
2. Open the project folder.
3. Run:

```bash
flutter pub get
flutter run
```

## Supabase setup

1. Open the Supabase project SQL Editor.
2. For a new project, copy and run [`supabase_schema.sql`](supabase_schema.sql). For an existing app database, copy and run [`supabase_ratings_and_images_setup.sql`](supabase_ratings_and_images_setup.sql) to add photo-gallery and rating support. This upgrade script is safe to rerun after app updates.
3. In **Authentication > Users**, create the administrator with an email and password.
4. Copy that user's UUID.
5. Run this SQL, replacing the placeholder:

```sql
insert into public.user_roles (user_id, is_admin)
values ('PASTE_AUTH_USER_UUID_HERE', true)
on conflict (user_id) do update set is_admin = excluded.is_admin;
```

The Flutter app is configured for the supplied Supabase project in
[`lib/supabase_config.dart`](lib/supabase_config.dart). Only the publishable
key is included in the app. Never put a service-role key in Flutter code.

### Admin login troubleshooting

- Use the exact email and password for the account in **Authentication > Users**.
- If Supabase rejects the email/password, verify the account exists and reset its password in the Supabase dashboard.
- If sign-in succeeds but admin access is denied, assign that account's UUID `is_admin = true` in `public.user_roles` using the SQL above.
- Do not share the account password. The app displays separate messages for authentication and admin-role failures.
- Admin login is not shown on the public screen. Open it by pressing and holding the **Musiri in Hands** app-bar title; only a valid Supabase admin account can open the dashboard.
- Regular visitors can browse without an account or phone verification.

### Business photos and Cloudinary setup

Image files are stored in Cloudinary; only their public URLs are saved in the
Supabase `businesses` table. Create a free Cloudinary account, find its **Cloud
name**, then create an **unsigned upload preset** restricted to images, the
`musiri-in-hands/businesses` folder, and a 10 MB limit. Do not put a Cloudinary
API secret in the app. Unsigned presets are public, so keep their allowed file
types, size, and upload limits restrictive.

Pass the cloud name and preset when building or running the app:

```bash
flutter run \
  --dart-define=CLOUDINARY_CLOUD_NAME=your_cloud_name \
  --dart-define=CLOUDINARY_UPLOAD_PRESET=your_unsigned_preset
```

For an Android debug APK:

```bash
flutter build apk --debug \
  --dart-define=CLOUDINARY_CLOUD_NAME=your_cloud_name \
  --dart-define=CLOUDINARY_UPLOAD_PRESET=your_unsigned_preset
```

Sign in as admin, then choose photos when creating or managing a business.
JPEG, PNG, and WebP files are supported, up to eight photos per business and
10 MB per photo. Removing photos from a listing removes their URLs from
Supabase; Cloudinary files remain online until deleted in the Cloudinary
console. Automated deletion requires a trusted signed backend and must not use
a Cloudinary API secret embedded in the app.

For older databases, [`supabase_storage_setup.sql`](supabase_storage_setup.sql)
is only needed if you still need the legacy Supabase photo bucket or want to add
optional map-coordinate columns separately. The current app uploads new photos
to Cloudinary.

### Customer ratings

Visitors can open a listing for its details and photo gallery, then submit one
1–5 star rating per app installation without creating an account. The app saves
only a random installation UUID with the rating, not a customer profile.
This local identifier discourages repeat votes but is not strong protection
against abuse because app data can be reset. Average ratings and counts are
maintained in Supabase. Ratings are not editable after submission.

### Maps and calls

When adding a listing, admins can optionally enter both latitude and longitude
to link its exact pin in Google Maps. If coordinates are not supplied, tapping
the address opens a Google Maps search for the business name, address, and
location. **Call Now** opens the phone dialer with the listed number ready to
call.

## Mobile build

After installing the Android SDK and accepting licenses:

```bash
flutter doctor --android-licenses
flutter build apk --release \
  --dart-define=CLOUDINARY_CLOUD_NAME=your_cloud_name \
  --dart-define=CLOUDINARY_UPLOAD_PRESET=your_unsigned_preset
```

The release APK will be written to `build/app/outputs/flutter-apk/app-release.apk`.
The Android launcher label is **Musiri in Hands**, and the launcher uses the
custom storefront vector icon in `android/app/src/main/res/drawable/ic_launcher.xml`.

### Android release signing

Release APKs must be signed with a private release key. Keep
`android/key.properties` and its referenced keystore backed up securely; never
share or commit either file. Always use the same keystore to sign future
updates, or Android will not install them over this release.

For a new development computer or cloned checkout, create a persistent upload
keystore and configure the ignored `android/key.properties` file with
`storeFile`, `storePassword`, `keyAlias`, and `keyPassword` before running the
release build. The Gradle build refuses to produce a release APK when that key
configuration is missing.

Run the app on a connected Android phone with:

```bash
flutter devices
flutter run
```
