-- Google OAuth: reject non-institutional Google accounts and deny their data access.
-- Run after 20261202_security_and_qr.sql in Supabase SQL Editor.

create or replace function public.crear_perfil_estudiante()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  nombre_google text := coalesce(
    new.raw_user_meta_data ->> 'full_name',
    new.raw_user_meta_data ->> 'name',
    ''
  );
begin
  if new.raw_app_meta_data ->> 'provider' = 'google'
     and coalesce(new.email, '') !~* '^[0-9]{6}@unsaac[.]edu[.]pe$' then
    raise exception 'Usa un correo institucional de seis dígitos @unsaac.edu.pe'
      using errcode = '42501';
  end if;

  insert into public.perfiles (id, codigo, nombres, apellidos, rol)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'codigo', split_part(new.email, '@', 1)),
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

-- Defense in depth for Google accounts created before this trigger was installed.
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

-- Require the institutional-email rule for every application data policy.
drop policy if exists perfiles_consulta_propios on public.perfiles;
create policy perfiles_consulta_propios on public.perfiles
  for select to authenticated
  using (public.google_email_permitido() and (id = (select auth.uid()) or (select public.es_admin())));

drop policy if exists charlas_consulta_autenticados on public.charlas;
create policy charlas_consulta_autenticados on public.charlas
  for select to authenticated
  using (public.google_email_permitido());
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
    and estudiante_id = (select auth.uid())
    and metodo = 'comprobante'
    and estado = 'pendiente'
  );
drop policy if exists asistencias_admin_validacion on public.asistencias;
create policy asistencias_admin_validacion on public.asistencias
  for update to authenticated
  using (public.google_email_permitido() and (select public.es_admin()))
  with check (public.google_email_permitido() and (select public.es_admin()));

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
    select 1 from public.charlas
    where id = p_charla_id and qr_activo and qr_token = p_qr_token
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

-- Keep private receipt access behind the same institutional-email guard.
drop policy if exists comprobantes_subir_propio on storage.objects;
create policy comprobantes_subir_propio on storage.objects
  for insert to authenticated
  with check (
    public.google_email_permitido()
    and bucket_id = 'comprobantes'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
drop policy if exists comprobantes_admin_consultar on storage.objects;
create policy comprobantes_admin_consultar on storage.objects
  for select to authenticated
  using (public.google_email_permitido() and bucket_id = 'comprobantes' and (select public.es_admin()));
drop policy if exists comprobantes_propios_eliminar on storage.objects;
create policy comprobantes_propios_eliminar on storage.objects
  for delete to authenticated
  using (
    public.google_email_permitido()
    and bucket_id = 'comprobantes'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
