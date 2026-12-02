-- Usa CODIGO@unsaac.edu.pe como correo común para contraseña y Google.
-- Ejecutar después de 20261202_google_email_guard.sql y antes de QR rotation.
-- Antes de ejecutar, revisa cuentas duplicadas con el SELECT descrito en README.

begin;

-- No migres silenciosamente si ya existe una cuenta institucional separada.
-- Resuelve ese caso desde Authentication > Users antes de volver a ejecutar.
do $$
begin
  if exists (
    select 1
    from auth.users u
    join public.perfiles p on p.id = u.id
    join auth.users otra
      on lower(otra.email) = lower(p.codigo || '@unsaac.edu.pe')
     and otra.id <> u.id
    where p.rol = 'estudiante'
      and p.codigo ~ '^[0-9]{6}$'
      and lower(u.email) = lower(p.codigo || '@asiste-unsaac.com')
  ) then
    raise exception
      'Hay cuentas duplicadas: revisa auth.users/perfiles y elimina o resuelve la cuenta sin perfil antes de migrar';
  end if;
end;
$$;

-- Convierte los usuarios existentes de contraseña conservando sus UUID y perfiles.
update auth.users u
set email = p.codigo || '@unsaac.edu.pe',
    email_confirmed_at = coalesce(u.email_confirmed_at, now()),
    updated_at = now()
from public.perfiles p
where p.id = u.id
  and p.rol = 'estudiante'
  and p.codigo ~ '^[0-9]{6}$'
  and lower(u.email) = lower(p.codigo || '@asiste-unsaac.com');

-- Mantiene sincronizada la identidad email de Auth con la dirección del usuario.
update auth.identities i
set identity_data = coalesce(i.identity_data, '{}'::jsonb)
      || jsonb_build_object('email', u.email),
    updated_at = now()
from auth.users u
join public.perfiles p on p.id = u.id
where i.user_id = u.id
  and i.provider = 'email'
  and p.rol = 'estudiante'
  and p.codigo ~ '^[0-9]{6}$'
  and lower(u.email) = lower(p.codigo || '@unsaac.edu.pe');

-- Las altas de estudiantes desde la app incluyen metadata.codigo. Se exige
-- que coincida con el correo. Las cuentas admin de dashboard, creadas sin ese
-- metadato, conservan su posibilidad de usar un correo de trabajo propio.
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
    raise exception 'El registro de estudiantes solo está disponible con Google institucional'
      using errcode = '42501';
  end if;

  if codigo_correo is not null
     and new.raw_app_meta_data ->> 'provider' is distinct from 'google' then
    raise exception 'Usa Google para registrar tu cuenta institucional'
      using errcode = '42501';
  end if;

  if new.raw_app_meta_data ->> 'provider' = 'google'
     and codigo_correo is null then
    raise exception 'Usa tu correo institucional de seis dígitos @unsaac.edu.pe'
      using errcode = '42501';
  end if;

  if codigo_metadata is not null and (
    codigo_metadata !~ '^[0-9]{6}$'
    or codigo_correo is null
    or codigo_metadata <> codigo_correo
  ) then
    raise exception 'El código debe coincidir con tu correo institucional'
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

commit;
