# AsisteUNSAAC

Aplicación Flutter para gestionar charlas académicas y registrar la participación estudiantil mediante QR o comprobantes. Usa Supabase para autenticación y datos remotos, y SQLite para caché y sincronización cuando se recupera la conexión.

## Requisitos

- Flutter estable con Dart 3.13 o posterior.
- Android Studio o Visual Studio Code con las herramientas de Flutter y Android.
- Un proyecto de Supabase con Auth, Postgres y Storage.
- Android con cámara para el flujo de escaneo QR.

## Instalación y ejecución

```sh
git clone https://github.com/Daniel-Ipng/DSII-practice-one.git
cd DSII-practice-one
flutter pub get
flutter analyze
flutter test
flutter run
```

Para compilar una versión de depuración para Android:

```sh
flutter build apk --debug
```

## Paquetes principales

- `supabase_flutter`: Auth, consultas PostgREST y Supabase Storage.
- `flutter_riverpod`: estado y acceso a repositorios.
- `sqflite`, `path_provider` y `path`: caché y cola offline en SQLite.
- `connectivity_plus`: detección de cambios de conectividad para reintentar la sincronización.
- `csv`: lectura de archivos CSV.
- `qr_flutter` y `mobile_scanner`: generación y lectura de QR.
- `file_picker`: selección de comprobantes en JPG, PNG o PDF.
- `pdf` y `printing`: generación y descarga/compartición de certificados PDF.
- `url_launcher`: apertura de comprobantes con enlaces firmados.
- `intl` y `uuid`: fechas e identificadores.

Las versiones exactas están declaradas en `pubspec.yaml` y fijadas para reproducibilidad en `pubspec.lock`.

## Configuración de Supabase

Configura la URL del proyecto y su clave publicable en `lib/main.dart`. La clave publicable se puede incluir en el cliente; no pongas una `service_role` key en la aplicación.

El inicio de sesión estudiantil transforma el código en una dirección interna `CODIGO@asiste-unsaac.com`. Para este flujo de práctica, desactiva la confirmación por correo en **Authentication > Providers > Email**; de lo contrario, Supabase intentará verificar una dirección que el estudiante no controla. Las cuentas docentes pueden iniciar sesión con su correo.

El código usa estas tablas existentes: `perfiles`, `charlas` y `asistencias`. Para un proyecto vacío, sus columnas requeridas son:

```sql
create table public.perfiles (
  id uuid primary key references auth.users(id) on delete cascade,
  codigo text unique not null,
  nombres text not null,
  apellidos text not null,
  rol text not null default 'estudiante'
);

create table public.charlas (
  id uuid primary key default gen_random_uuid(),
  titulo text not null,
  area text not null,
  ponente text not null,
  fecha date not null,
  hora text not null,
  lugar text,
  horas numeric not null default 1,
  qr_activo boolean not null default false,
  qr_token text,
  created_by uuid references auth.users(id)
);

create table public.asistencias (
  id uuid primary key default gen_random_uuid(),
  charla_id uuid not null references public.charlas(id) on delete cascade,
  estudiante_id uuid not null references auth.users(id) on delete cascade,
  metodo text not null check (metodo in ('qr', 'comprobante')),
  comprobante_url text,
  estado text not null check (estado in ('pendiente', 'validada', 'rechazada')),
  registrada_en timestamptz not null default now(),
  unique(charla_id, estudiante_id)
);
```

La aplicación no ejecuta estas sentencias por sí misma. No las vuelvas a ejecutar sobre tablas ya existentes; compara las columnas y aplica sólo la configuración que falte.

### Perfil al registrarse

El registro de Auth incluye `codigo`, `nombres` y `apellidos` en los metadatos del usuario. Este trigger crea el perfil con rol de estudiante para que la aplicación pueda cargarlo después del registro:

```sql
create or replace function public.crear_perfil_estudiante()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.perfiles (id, codigo, nombres, apellidos, rol)
  values (
    new.id,
    new.raw_user_meta_data ->> 'codigo',
    coalesce(new.raw_user_meta_data ->> 'nombres', ''),
    coalesce(new.raw_user_meta_data ->> 'apellidos', ''),
    'estudiante'
  )
  on conflict (id) do update set
    codigo = excluded.codigo,
    nombres = excluded.nombres,
    apellidos = excluded.apellidos;
  return new;
end;
$$;

drop trigger if exists asisteunsaac_create_student_profile on auth.users;
create trigger asisteunsaac_create_student_profile
  after insert on auth.users
  for each row execute procedure public.crear_perfil_estudiante();
```

Promueve manualmente la cuenta docente de confianza después de registrarla:

```sql
update public.perfiles set rol = 'admin' where codigo = 'CODIGO_DOCENTE';
```

### RLS para Postgres y validación QR

Este ejemplo corresponde a las consultas de la app. Revísalo junto con las políticas existentes antes de aplicarlo en un proyecto que ya esté en uso. No cambia las tablas ni sus relaciones. La versión lista para ejecutar está en `supabase/migrations/20261202_security_and_qr.sql`; se puede correr en el SQL Editor después de verificar que las tablas base ya existen.

```sql
create or replace function public.es_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.perfiles
    where id = (select auth.uid()) and rol = 'admin'
  );
$$;
revoke all on function public.es_admin() from public;
grant execute on function public.es_admin() to authenticated;

alter table public.perfiles enable row level security;
alter table public.charlas enable row level security;
alter table public.asistencias enable row level security;

grant select on public.perfiles, public.charlas, public.asistencias to authenticated;
grant insert, update, delete on public.charlas to authenticated;
grant insert, update on public.asistencias to authenticated;

drop policy if exists perfiles_consulta_propios on public.perfiles;
create policy perfiles_consulta_propios on public.perfiles
  for select to authenticated
  using (id = (select auth.uid()) or (select public.es_admin()));

drop policy if exists charlas_consulta_autenticados on public.charlas;
create policy charlas_consulta_autenticados on public.charlas
  for select to authenticated using (true);
drop policy if exists charlas_admin_gestion on public.charlas;
create policy charlas_admin_gestion on public.charlas
  for all to authenticated
  using ((select public.es_admin()))
  with check ((select public.es_admin()));

drop policy if exists asistencias_consulta_propias_admin on public.asistencias;
create policy asistencias_consulta_propias_admin on public.asistencias
  for select to authenticated
  using (estudiante_id = (select auth.uid()) or (select public.es_admin()));
drop policy if exists asistencias_comprobante_propio on public.asistencias;
create policy asistencias_comprobante_propio on public.asistencias
  for insert to authenticated
  with check (
    estudiante_id = (select auth.uid())
    and metodo = 'comprobante'
    and estado = 'pendiente'
  );
drop policy if exists asistencias_admin_validacion on public.asistencias;
create policy asistencias_admin_validacion on public.asistencias
  for update to authenticated
  using ((select public.es_admin()))
  with check ((select public.es_admin()));

create or replace function public.registrar_asistencia_qr(
  p_charla_id uuid,
  p_qr_token text,
  p_registrada_en timestamptz
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  usuario_id uuid := (select auth.uid());
begin
  if usuario_id is null then
    raise exception 'Se requiere una sesión activa' using errcode = '42501';
  end if;

  if not exists (
    select 1 from public.charlas
    where id = p_charla_id and qr_activo and qr_token = p_qr_token
  ) then
    raise exception 'El QR es inválido o está inactivo' using errcode = '22023';
  end if;

  insert into public.asistencias
    (charla_id, estudiante_id, metodo, estado, registrada_en)
  values
    (p_charla_id, usuario_id, 'qr', 'validada', p_registrada_en);
end;
$$;
revoke all on function public.registrar_asistencia_qr(uuid, text, timestamptz) from public;
grant execute on function public.registrar_asistencia_qr(uuid, text, timestamptz) to authenticated;
```

El QR se valida en el servidor en línea y también se vuelve a validar al sincronizar una marca offline. La restricción `unique(charla_id, estudiante_id)` evita registrar dos veces la misma charla.

### Storage privado para comprobantes

Los archivos se guardan en un bucket privado llamado `comprobantes`. La base almacena su ruta; el administrador obtiene un enlace firmado temporal para revisarlos.

```sql
insert into storage.buckets (id, name, public)
values ('comprobantes', 'comprobantes', false)
on conflict (id) do update set public = false;

drop policy if exists comprobantes_subir_propio on storage.objects;
create policy comprobantes_subir_propio on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'comprobantes'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists comprobantes_admin_consultar on storage.objects;
create policy comprobantes_admin_consultar on storage.objects
  for select to authenticated
  using (bucket_id = 'comprobantes' and (select public.es_admin()));

drop policy if exists comprobantes_propios_eliminar on storage.objects;
create policy comprobantes_propios_eliminar on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'comprobantes'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
```

Las filas antiguas que guardaban una URL pública siguen siendo compatibles: el panel extrae la ruta del objeto y solicita un enlace firmado.

## Roles y funciones

- `rol = 'admin'`: administra charlas, activa QR, consulta asistentes y valida comprobantes.
- Otros roles: exploran el catálogo, registran asistencia y consultan el historial.
- El certificado PDF sólo se genera para asistencias con estado `validada`. Se puede guardar o compartir desde el menú del dispositivo.

## Modo offline

SQLite conserva la caché de charlas y una cola de registros QR o comprobantes. El historial muestra los registros locales como pendientes de sincronización. Al recuperar conexión, la app reintenta cada 30 segundos y cuando cambia la conectividad; sólo elimina un registro local cuando se sincroniza o el servidor confirma que ya existía. La cola se sincroniza únicamente con la cuenta estudiante que la creó.

## Catálogo CSV

El archivo `assets/charlas_cc_unsaac.csv` está integrado en el proyecto. El administrador puede importarlo desde la pantalla **Charlas**. El parser admite CSV delimitado por coma o punto y coma, con encabezados `titulo`, `area`, `ponente`, `fecha` y `hora`; también acepta `lugar` y `horas`.

### Inicio de sesi?n con Google institucional (Android)

El acceso con Google acepta ?nicamente direcciones con el formato `123456@unsaac.edu.pe` (seis d?gitos exactos). La app env?a `hd=unsaac.edu.pe` como sugerencia al selector de Google y valida el correo; la base de datos bloquea las cuentas Google que no cumplen el formato.

1. En Google Cloud Console, crea un OAuth Client ID de tipo **Web application**. A?ade como redirect URI `https://syltfcljcnexlqasunqf.supabase.co/auth/v1/callback`.
2. En Supabase, abre **Authentication > Providers > Google**, habil?talo y registra el Client ID y Client Secret de Google.
3. En **Authentication > URL Configuration > Additional Redirect URLs**, agrega `asisteunsaac://login-callback`.
4. Ejecuta `supabase/migrations/20261202_google_email_guard.sql` en el SQL Editor despu?s de la migraci?n de seguridad existente.
5. Ejecuta `supabase/migrations/20261202_qr_rotation.sql` despu?s de la validaci?n institucional. El QR cambia cada 30 segundos; el servidor conserva los tokens anteriores mientras el QR de la charla siga activo para que se puedan sincronizar escaneos offline.

No guardes el Client Secret dentro de Flutter. Las cuentas actuales conservan el acceso por c?digo y contrase?a. Para usar Google con una cuenta existente, habilita **Enable Manual Linking** en Supabase Auth, inicia sesi?n con c?digo y contrase?a y usa **Vincular Google institucional** desde el perfil. Despu?s podr?s entrar con Google a la misma cuenta. Los nuevos usuarios pueden entrar directamente con Google.
