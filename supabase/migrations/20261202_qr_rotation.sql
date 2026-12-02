-- QR rotativo de 30 segundos con historial durante la charla activa.
-- Ejecutar después de 20261202_google_email_guard.sql.
-- El historial permite sincronizar escaneos offline mientras el QR siga activo.

alter table public.charlas
  add column if not exists qr_token_previo text;

create table if not exists public.qr_token_historial (
  charla_id uuid not null references public.charlas(id) on delete cascade,
  token text not null,
  creado_en timestamptz not null default now(),
  primary key (charla_id, token)
);
alter table public.qr_token_historial enable row level security;
revoke all on public.qr_token_historial from anon, authenticated;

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

drop trigger if exists limpiar_historial_qr_al_cambiar_estado on public.charlas;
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
  from public.charlas
  where id = p_charla_id and qr_activo
  for update;

  if not found or token_anterior is null then
    raise exception 'El QR no está activo' using errcode = '22023';
  end if;

  insert into public.qr_token_historial (charla_id, token)
  values (p_charla_id, token_anterior)
  on conflict (charla_id, token) do nothing;

  update public.charlas
  set qr_token_previo = token_anterior,
      qr_token = token_nuevo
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
    select 1
    from public.charlas c
    where c.id = p_charla_id
      and c.qr_activo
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
