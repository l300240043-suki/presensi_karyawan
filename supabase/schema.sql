-- Jalankan SEKALI di Supabase > SQL Editor (database masih kosong).
create table users (
  id uuid primary key references auth.users on delete cascade,
  role text not null default 'karyawan' check (role in ('admin','karyawan')),
  created_at timestamptz not null default now()
);
create table divisions (id bigint generated always as identity primary key, name text not null unique);
create table employees (
  id bigint generated always as identity primary key,
  user_id uuid not null unique references users on delete cascade,
  division_id bigint references divisions,
  full_name text not null,
  email text not null
);
create table shifts (
  id bigint generated always as identity primary key,
  name text not null, start_time time not null, end_time time not null
);
create table office_locations (
  id bigint generated always as identity primary key,
  name text not null, latitude double precision not null check (latitude between -90 and 90),
  longitude double precision not null check (longitude between -180 and 180),
  radius_m int not null default 15 check (radius_m between 1 and 15)
);
create table daily_attendances (
  id bigint generated always as identity primary key,
  employee_id bigint not null references employees on delete cascade,
  shift_id bigint not null references shifts,
  date date not null,
  status text not null default 'belum_lengkap'
    check (status in ('belum_lengkap','menunggu','disetujui','ditolak')),
  rejection_reason text,
  verified_by uuid references users,
  verified_at timestamptz,
  unique (employee_id, date)
);
create table attendance_records (
  id bigint generated always as identity primary key,
  daily_attendance_id bigint not null references daily_attendances on delete cascade,
  office_location_id bigint not null references office_locations,
  type text not null check (type in ('masuk','pulang')),
  time timestamptz not null default now(),
  latitude double precision not null, longitude double precision not null,
  accuracy double precision not null, is_mocked boolean not null default false,
  unique (daily_attendance_id, type)
);
insert into divisions (name) values ('Human Resource (HR)'),('Marketing'),('Keuangan'),('Operasional'),('Teknologi Informasi (IT)');

create function is_admin() returns boolean language sql stable security definer set search_path = public as
$$ select exists(select 1 from users where id = auth.uid() and role = 'admin') $$;

-- Register dari aplikasi selalu menjadi karyawan
create function handle_new_user() returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into users (id) values (new.id);
  insert into employees (user_id, division_id, full_name, email)
  values (new.id, (new.raw_user_meta_data->>'division_id')::bigint,
          coalesce(new.raw_user_meta_data->>'full_name', new.email), new.email);
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users for each row execute function handle_new_user();

-- Presensi Masuk/Pulang: waktu server, jarak dan akurasi dicek di sini
create function presensi(p_type text, p_shift bigint, p_office bigint,
  p_lat double precision, p_lng double precision, p_accuracy double precision, p_mocked boolean)
returns void language plpgsql security definer set search_path = public as $$
declare
  v_emp bigint; v_day bigint; o office_locations; v_dist double precision;
  v_date date := (now() at time zone 'Asia/Jakarta')::date;
begin
  select e.id into v_emp from employees e join users u on u.id = e.user_id
    where u.id = auth.uid() and u.role = 'karyawan';
  if v_emp is null then raise exception 'Hanya karyawan yang bisa presensi'; end if;
  if p_mocked then raise exception 'GPS tiruan ditolak'; end if;
  if p_accuracy > 15 then raise exception 'Akurasi GPS lebih dari 15 m'; end if;
  select * into o from office_locations where id = p_office;
  if not found then raise exception 'Lokasi kantor tidak ditemukan'; end if;
  v_dist := 2 * 6371000 * asin(sqrt(
    power(sin(radians(p_lat - o.latitude)/2), 2) +
    cos(radians(o.latitude)) * cos(radians(p_lat)) * power(sin(radians(p_lng - o.longitude)/2), 2)));
  if v_dist > o.radius_m then raise exception 'Di luar area kantor (% m)', round(v_dist); end if;

  if p_type = 'masuk' then
    if exists(select 1 from daily_attendances where employee_id = v_emp and date = v_date) then
      raise exception 'Sudah presensi masuk hari ini'; end if;
    insert into daily_attendances (employee_id, shift_id, date) values (v_emp, p_shift, v_date) returning id into v_day;
  elsif p_type = 'pulang' then
    select id into v_day from daily_attendances
      where employee_id = v_emp and date = v_date and status = 'belum_lengkap' for update;
    if v_day is null then raise exception 'Belum presensi masuk atau sudah pulang'; end if;
    update daily_attendances set status = 'menunggu' where id = v_day;
  else raise exception 'Tipe tidak valid';
  end if;
  insert into attendance_records (daily_attendance_id, office_location_id, type, latitude, longitude, accuracy, is_mocked)
  values (v_day, p_office, p_type, p_lat, p_lng, p_accuracy, p_mocked);
end $$;

create function verifikasi(p_id bigint, p_setuju boolean, p_alasan text default null)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'Hanya admin'; end if;
  if not p_setuju and coalesce(trim(p_alasan),'') = '' then raise exception 'Alasan wajib diisi'; end if;
  update daily_attendances set
    status = case when p_setuju then 'disetujui' else 'ditolak' end,
    rejection_reason = case when p_setuju then null else trim(p_alasan) end,
    verified_by = auth.uid(), verified_at = now()
  where id = p_id and status = 'menunggu';
  if not found then raise exception 'Presensi tidak menunggu verifikasi'; end if;
end $$;

alter table users enable row level security;
alter table divisions enable row level security;
alter table employees enable row level security;
alter table shifts enable row level security;
alter table office_locations enable row level security;
alter table daily_attendances enable row level security;
alter table attendance_records enable row level security;

create policy r on users for select using (id = auth.uid() or is_admin());
create policy r on divisions for select using (true);
create policy r on employees for select using (user_id = auth.uid() or is_admin());
create policy r on shifts for select to authenticated using (true);
create policy w on shifts for all to authenticated using (is_admin()) with check (is_admin());
create policy r on office_locations for select to authenticated using (true);
create policy w on office_locations for all to authenticated using (is_admin()) with check (is_admin());
create policy r on daily_attendances for select using (
  is_admin() or employee_id in (select id from employees where user_id = auth.uid()));
create policy r on attendance_records for select using (
  daily_attendance_id in (select id from daily_attendances));

grant select on divisions to anon;
grant select on users, divisions, employees, daily_attendances, attendance_records to authenticated;
grant select, insert, update, delete on shifts, office_locations to authenticated;
grant execute on function presensi, verifikasi, is_admin to authenticated;

-- ADMIN: buat user di Authentication > Users > Add user, lalu jalankan:
-- update users set role = 'admin' where id = (select id from auth.users where email = 'admin@email.com');
-- delete from employees where email = 'admin@email.com';
