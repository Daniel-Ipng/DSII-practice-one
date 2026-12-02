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

El código estudiantil se usa como identidad compartida para contraseña y Google: `CODIGO@unsaac.edu.pe`. En Supabase, desactiva **Confirm email** en **Authentication > Providers > Email**; los estudiantes no reciben mensajes en esa dirección. Con esa opción desactivada, Supabase confirma las direcciones al crear la cuenta. Las cuentas admin creadas desde el dashboard pueden conservar su correo propio y entrar escribiéndolo completo. El registro nuevo de estudiantes se realiza solo con Google institucional; las cuentas anteriores conservan el inicio de sesión con contraseña.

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

El trigger definitivo exige Google institucional para las altas de estudiantes y crea el perfil desde el correo verificado. En una base nueva, aplica las migraciones `20261202_security_and_qr.sql`, `20261202_google_email_guard.sql` y `20261202_codigo_como_identidad.sql` despues de crear las tablas. El alta manual de administradores con correo propio se conserva.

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

### Migrar el codigo como identidad de estudiante

Antes de aplicar `supabase/migrations/20261202_codigo_como_identidad.sql`, revisa posibles cuentas duplicadas en SQL Editor:

```sql
select u.id, u.email, p.codigo
from auth.users u
left join public.perfiles p on p.id = u.id
where u.email ilike '%@asiste-unsaac.com'
   or u.email ilike '%@unsaac.edu.pe'
order by p.codigo;
```

Si dos IDs comparten codigo, conserva la cuenta con perfil e historial de asistencias y resuelve la cuenta duplicada sin perfil desde **Authentication > Users**. La migracion se detiene si el correo institucional ya pertenece a otra cuenta. Actualiza el correo de Auth sin cambiar UUID, perfil ni asistencias. Si no existe cuenta, el primer acceso con Google crea el usuario y su perfil.

### Inicio de sesion Google institucional (Android)

El registro nuevo y el acceso con Google requieren el formato exacto `123456@unsaac.edu.pe`. El registro de estudiantes solo esta disponible con Google; las cuentas existentes pueden seguir iniciando sesion con codigo y contrasena. En Supabase, desactiva **Confirm email** en **Authentication > Providers > Email** porque los estudiantes no reciben mensajes en la direccion institucional usada en este proyecto de practica. Al desactivarlo, Supabase confirma las direcciones al registrarse.

1. En Google Cloud Console, crea un OAuth Client ID de tipo **Web application** y agrega `https://syltfcljcnexlqasunqf.supabase.co/auth/v1/callback` como URI de redireccion autorizada.
2. En Supabase, habilita Google en **Authentication > Providers > Google** e ingresa el Client ID y Client Secret web.
3. Agrega `asisteunsaac://login-callback` en **Authentication > URL Configuration > Additional Redirect URLs**.
4. Ejecuta `supabase/migrations/20261202_google_email_guard.sql` despues de la migracion de seguridad existente y luego `supabase/migrations/20261202_codigo_como_identidad.sql` para convertir las cuentas antiguas y conservar el mismo perfil.
5. Ejecuta `supabase/migrations/20261202_qr_rotation.sql` despues de la validacion del correo institucional.

Si el correo institucional coincide con una cuenta existente, Supabase puede vincular Google con ese usuario. Si no existe, el primer acceso crea el usuario y su perfil. Si una cuenta existente no se vincula automaticamente, inicia sesion con su codigo y contrasena y usa **Vincular Google institucional** en el perfil.
