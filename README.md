# AsisteUNSAAC

Aplicación Flutter multiplataforma para gestionar charlas académicas, asistencia por QR o comprobante, validación administrativa y persistencia offline.

## Requisitos

- Flutter estable compatible con Dart 3.13.
- Android Studio o VS Code con el SDK de Flutter.
- Proyecto de Supabase.
- Dispositivo o emulador con cámara para escanear QR.

## Instalación

1. Instala Flutter estable y un SDK compatible con Android o iOS.
2. Ejecuta `flutter doctor` y resuelve las herramientas pendientes.
3. Clona el repositorio e ingresa a la carpeta:

```sh
git clone https://github.com/Daniel-Ipng/DSII-practice-one.git
cd DSII-practice-one
flutter clean
flutter pub get
```

4. Crea o selecciona el proyecto de Supabase y aplica las tablas/SQL de esta sección.
5. Configura los permisos de Storage y las políticas RLS.
6. Ejecuta las pruebas y la aplicación:

```sh
flutter analyze
flutter test
flutter run
```

### Android

```sh
flutter build apk --debug
flutter install
```

El SDK descarga automáticamente las dependencias y el Gradle Wrapper incluido en el repositorio.

### iOS

```sh
cd ios
pod install
cd ..
flutter run
```

`Podfile.lock` y los archivos generados por CocoaPods no deben editarse manualmente.

## Configuración de Supabase

La instancia se configura en `lib/main.dart`. Las tablas mínimas son:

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

También debe existir el bucket `comprobantes` en Supabase Storage. Configure las políticas para permitir a usuarios autenticados subir archivos y leer los comprobantes que deben validar.

## Roles

- Los perfiles con `rol = 'admin'` acceden al panel administrativo.
- Los perfiles con otro rol acceden al panel estudiantil.

## Funcionalidad offline

SQLite cachea las charlas y conserva una cola local de asistencias por QR y comprobante. Al recuperar la conexión:

1. El servicio verifica la red periódicamente.
2. Sube comprobantes pendientes al bucket `comprobantes`.
3. Inserta la asistencia en Supabase.
4. Elimina el registro local solo después de sincronizarlo.

## Precarga CSV

El catálogo inicial está integrado en `assets/charlas_cc_unsaac.csv`. El administrador puede importarlo desde **Charlas > Importar CSV**.
