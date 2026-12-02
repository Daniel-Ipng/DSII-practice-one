-- AsisteUNSAAC: reconstrucción del esquema y datos de demostración.
-- EJECUCIÓN DESTRUCTIVA: elimina y vuelve a crear las tablas de la app.
-- Mantiene auth.users y el contenido del bucket Storage. Los perfiles vuelven
-- con rol estudiante; al final se indica cómo volver a promover administradores.
-- Ejecutar en Supabase > SQL Editor usando el rol postgres.

begin;

-- 1) Reiniciar únicamente las tablas públicas de la aplicación.
drop table if exists public.asistencias cascade;
drop table if exists public.qr_token_historial cascade;
drop table if exists public.charlas cascade;
drop table if exists public.perfiles cascade;

create table public.perfiles (
  id uuid primary key references auth.users(id) on delete cascade,
  codigo text unique not null,
  nombres text not null,
  apellidos text not null,
  foto_url text,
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
  horas numeric not null default 1 check (horas > 0),
  qr_activo boolean not null default false,
  qr_token text,
  qr_token_previo text,
  created_by uuid references auth.users(id) on delete set null
);

create table public.qr_token_historial (
  charla_id uuid not null references public.charlas(id) on delete cascade,
  token text not null,
  creado_en timestamptz not null default now(),
  primary key (charla_id, token)
);
alter table public.qr_token_historial enable row level security;
revoke all on public.qr_token_historial from anon, authenticated;

create table public.asistencias (
  id uuid primary key default gen_random_uuid(),
  charla_id uuid not null references public.charlas(id) on delete cascade,
  estudiante_id uuid not null references auth.users(id) on delete cascade,
  metodo text not null check (metodo in ('qr', 'comprobante')),
  comprobante_url text,
  estado text not null check (estado in ('pendiente', 'validada', 'rechazada')),
  registrada_en timestamptz not null default now(),
  constraint asistencias_charla_estudiante_key unique (charla_id, estudiante_id)
);

create index asistencias_estudiante_idx on public.asistencias(estudiante_id);
create index asistencias_charla_idx on public.asistencias(charla_id);
create index charlas_fecha_hora_idx on public.charlas(fecha, hora);

-- 2) Crear perfil estudiante automáticamente al registrarse desde la app.
create or replace function public.crear_perfil_estudiante()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  codigo_correo text := substring(
    lower(coalesce(new.email, ''))
    from '^([0-9]{6})@unsaac[.]edu[.]pe$'
  );
  codigo_metadata text := nullif(btrim(new.raw_user_meta_data ->> 'codigo'), '');
  nombre_google text := coalesce(
    new.raw_user_meta_data ->> 'full_name',
    new.raw_user_meta_data ->> 'name',
    ''
  );
begin
  if codigo_metadata is not null
     and new.raw_app_meta_data ->> 'provider' is distinct from 'google' then
    raise exception 'El registro de estudiantes solo esta disponible con Google institucional'
      using errcode = '42501';
  end if;

  if codigo_correo is not null
     and new.raw_app_meta_data ->> 'provider' is distinct from 'google' then
    raise exception 'Usa Google para registrar tu cuenta institucional'
      using errcode = '42501';
  end if;

  if new.raw_app_meta_data ->> 'provider' = 'google'
     and codigo_correo is null then
    raise exception 'Usa tu correo institucional de seis digitos @unsaac.edu.pe'
      using errcode = '42501';
  end if;

  if codigo_metadata is not null and (
    codigo_metadata !~ '^[0-9]{6}$'
    or codigo_correo is null
    or codigo_metadata <> codigo_correo
  ) then
    raise exception 'El codigo debe coincidir con tu correo institucional'
      using errcode = '42501';
  end if;

  insert into public.perfiles (id, codigo, nombres, apellidos, rol)
  values (
    new.id,
    coalesce(codigo_correo, codigo_metadata, split_part(new.email, '@', 1)),
    coalesce(new.raw_user_meta_data ->> 'nombres', nombre_google),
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

-- Rehacer perfiles para las cuentas Auth que ya existían antes del reinicio.
insert into public.perfiles (id, codigo, nombres, apellidos, rol)
select
  u.id,
  coalesce(u.raw_user_meta_data ->> 'codigo', split_part(u.email, '@', 1)),
  coalesce(u.raw_user_meta_data ->> 'nombres', ''),
  coalesce(u.raw_user_meta_data ->> 'apellidos', ''),
  'estudiante'
from auth.users u
where u.email is not null
on conflict (id) do nothing;

-- 3) Función de autorización de administradores y validación QR en servidor.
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

create or replace function public.google_email_permitido()
returns boolean
language sql
stable
set search_path = ''
as $$
  select case
    when (select auth.jwt() -> 'app_metadata' ->> 'provider') = 'google'
      then coalesce((select auth.jwt() ->> 'email') ~* '^[0-9]{6}@unsaac[.]edu[.]pe$', false)
    else true
  end;
$$;
revoke all on function public.google_email_permitido() from public;
grant execute on function public.google_email_permitido() to authenticated;

create or replace function public.limpiar_historial_qr_al_cambiar_estado()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if old.qr_activo is distinct from new.qr_activo then
    delete from public.qr_token_historial where charla_id = old.id;
    new.qr_token_previo := null;
  end if;
  return new;
end;
$$;
create trigger limpiar_historial_qr_al_cambiar_estado
  before update of qr_activo on public.charlas
  for each row execute procedure public.limpiar_historial_qr_al_cambiar_estado();

create or replace function public.rotar_qr_charla(p_charla_id uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  token_anterior text;
  token_nuevo text := gen_random_uuid()::text;
begin
  if not (select public.es_admin()) then
    raise exception 'Solo administradores pueden renovar el QR' using errcode = '42501';
  end if;
  select qr_token into token_anterior
  from public.charlas where id = p_charla_id and qr_activo for update;
  if not found or token_anterior is null then
    raise exception 'El QR no está activo' using errcode = '22023';
  end if;
  insert into public.qr_token_historial (charla_id, token)
  values (p_charla_id, token_anterior)
  on conflict (charla_id, token) do nothing;
  update public.charlas
  set qr_token_previo = token_anterior, qr_token = token_nuevo
  where id = p_charla_id;
  return token_nuevo;
end;
$$;
revoke all on function public.rotar_qr_charla(uuid) from public;
grant execute on function public.rotar_qr_charla(uuid) to authenticated;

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
  if not public.google_email_permitido() then
    raise exception 'Usa un correo institucional de seis dígitos @unsaac.edu.pe'
      using errcode = '42501';
  end if;
  if not exists (
    select 1 from public.charlas c
    where c.id = p_charla_id and c.qr_activo
      and (
        c.qr_token = p_qr_token
        or exists (
          select 1 from public.qr_token_historial h
          where h.charla_id = c.id and h.token = p_qr_token
        )
      )
  ) then
    raise exception 'El QR es inválido o está inactivo' using errcode = '22023';
  end if;
  insert into public.asistencias
    (charla_id, estudiante_id, metodo, estado, registrada_en)
  values (p_charla_id, usuario_id, 'qr', 'validada', p_registrada_en);
end;
$$;
revoke all on function public.registrar_asistencia_qr(uuid, text, timestamptz) from public;
grant execute on function public.registrar_asistencia_qr(uuid, text, timestamptz) to authenticated;

-- 4) Acceso y RLS usados por la aplicación.
alter table public.perfiles enable row level security;
alter table public.charlas enable row level security;
alter table public.asistencias enable row level security;

grant select on public.perfiles, public.charlas, public.asistencias to authenticated;
grant insert, update, delete on public.charlas to authenticated;
grant insert, update on public.asistencias to authenticated;

drop policy if exists perfiles_consulta_propios on public.perfiles;
create policy perfiles_consulta_propios on public.perfiles
  for select to authenticated
  using (public.google_email_permitido() and (id = (select auth.uid()) or (select public.es_admin())));

drop policy if exists charlas_consulta_autenticados on public.charlas;
create policy charlas_consulta_autenticados on public.charlas
  for select to authenticated using (public.google_email_permitido());
drop policy if exists charlas_admin_gestion on public.charlas;
create policy charlas_admin_gestion on public.charlas
  for all to authenticated
  using (public.google_email_permitido() and (select public.es_admin()))
  with check (public.google_email_permitido() and (select public.es_admin()));

drop policy if exists asistencias_consulta_propias_admin on public.asistencias;
create policy asistencias_consulta_propias_admin on public.asistencias
  for select to authenticated
  using (public.google_email_permitido() and (estudiante_id = (select auth.uid()) or (select public.es_admin())));
drop policy if exists asistencias_comprobante_propio on public.asistencias;
create policy asistencias_comprobante_propio on public.asistencias
  for insert to authenticated
  with check (
    public.google_email_permitido()
    and
    estudiante_id = (select auth.uid())
    and metodo = 'comprobante'
    and estado = 'pendiente'
  );
drop policy if exists asistencias_admin_validacion on public.asistencias;
create policy asistencias_admin_validacion on public.asistencias
  for update to authenticated
  using (public.google_email_permitido() and (select public.es_admin()))
  with check (public.google_email_permitido() and (select public.es_admin()));

-- 5) Charlas demostrativas. Las fechas se calculan desde el día de ejecución.
insert into public.charlas
  (id, titulo, area, ponente, fecha, hora, lugar, horas, qr_activo, qr_token)
values
  ('10000000-0000-4000-8000-000000000001', 'Inteligencia artificial aplicada a la educación', 'IA', 'Dra. Valeria Quispe', current_date + 3, '09:00', 'Auditorio de Ingeniería', 2, true, 'demo-qr-ia-unsaac-001'),
  ('10000000-0000-4000-8000-000000000002', 'Desarrollo de aplicaciones móviles con Flutter', 'Software', 'Ing. Diego Huamán', current_date + 5, '15:30', 'Laboratorio de Cómputo 2', 2, false, null),
  ('10000000-0000-4000-8000-000000000003', 'Ciberseguridad y protección de datos', 'Seguridad', 'Mg. Andrea Cárdenas', current_date + 7, '10:00', 'Aula Magna', 1.5, false, null),
  ('10000000-0000-4000-8000-000000000004', 'Analítica de datos para la toma de decisiones', 'Datos', 'Dr. Luis Paredes', current_date + 10, '08:30', 'Facultad de Ingeniería', 2, false, null),
  ('10000000-0000-4000-8000-000000000005', 'Redes y servicios en la nube', 'Redes', 'Ing. Mariana Soto', current_date + 12, '16:00', 'Laboratorio de Redes', 1.5, false, null),
  ('10000000-0000-4000-8000-000000000006', 'Diseño UX para productos digitales', 'Diseño', 'Lic. Camila Rojas', current_date + 14, '11:00', 'Auditorio de Arquitectura', 1, false, null),
  ('10000000-0000-4000-8000-000000000007', 'Buenas prácticas de ingeniería de software', 'Software', 'Mg. José Alarcón', current_date + 17, '14:00', 'Aula 301', 2, false, null),
  ('10000000-0000-4000-8000-000000000008', 'Introducción a la investigación científica', 'Investigación', 'Dra. Elena Sarmiento', current_date + 20, '09:30', 'Aula Magna', 2, false, null);

-- 6) Asistencias demo solo para cuentas DEMO001, DEMO002 y DEMO003.
-- Crea esas cuentas por Auth/app antes del reset y mantenlas en Supabase Auth;
-- no se insertan asistencias ficticias para estudiantes reales.
with estudiantes as (
  select id, codigo
  from public.perfiles
  where rol = 'estudiante' and codigo in ('DEMO001', 'DEMO002', 'DEMO003')
), demos as (
  select * from (values
    ('10000000-0000-4000-8000-000000000001'::uuid, 'qr'::text, 'validada'::text, 1),
    ('10000000-0000-4000-8000-000000000002'::uuid, 'comprobante'::text, 'pendiente'::text, 2),
    ('10000000-0000-4000-8000-000000000003'::uuid, 'qr'::text, 'rechazada'::text, 3)
  ) as d(charla_id, metodo, estado, n)
)
insert into public.asistencias (charla_id, estudiante_id, metodo, estado, registrada_en)
select d.charla_id, e.id, d.metodo, d.estado, now() - (interval '1 day' * d.n)
from estudiantes e
cross join demos d
on conflict (charla_id, estudiante_id) do nothing;

-- 7) Bucket privado usado para cargar comprobantes.
insert into storage.buckets (id, name, public)
values ('comprobantes', 'comprobantes', false)
on conflict (id) do update set public = false;

drop policy if exists comprobantes_subir_propio on storage.objects;
create policy comprobantes_subir_propio on storage.objects
  for insert to authenticated
  with check (public.google_email_permitido() and bucket_id = 'comprobantes' and (storage.foldername(name))[1] = (select auth.uid())::text);
drop policy if exists comprobantes_admin_consultar on storage.objects;
create policy comprobantes_admin_consultar on storage.objects
  for select to authenticated
  using (public.google_email_permitido() and bucket_id = 'comprobantes' and (select public.es_admin()));
drop policy if exists comprobantes_propios_eliminar on storage.objects;
create policy comprobantes_propios_eliminar on storage.objects
  for delete to authenticated
  using (public.google_email_permitido() and bucket_id = 'comprobantes' and (storage.foldername(name))[1] = (select auth.uid())::text);

commit;

-- Al recrear perfiles, todas las cuentas existentes quedan como estudiantes.
-- Para obtener 9 asistencias demostrativas, registra DEMO001, DEMO002 y
-- DEMO003 antes del reset y conserva esas cuentas en Supabase Auth.
-- Promueve la cuenta docente de confianza manualmente:
-- update public.perfiles set rol = 'admin' where codigo = 'CODIGO_DOCENTE';
-- El QR demo de la primera charla está activo solo para probar el escáner;
-- desactívalo o genera uno nuevo desde la app antes de un evento real.



