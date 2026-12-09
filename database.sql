-- SISTEM INFORMASI KAS JIMPITAN KARTERO
-- Jalankan seluruh SQL ini di Supabase > SQL Editor.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  role text not null default 'petugas' check (role in ('anggota','petugas','bendahara','admin')),
  created_at timestamptz not null default now()
);

create table if not exists public.households (
  id uuid primary key default gen_random_uuid(),
  house_no integer not null unique,
  house_name text,
  address text,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.collections (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id),
  collected_on date not null default current_date,
  amount numeric(12,2) not null check (amount > 0),
  collector_id uuid not null references public.profiles(id),
  note text,
  created_at timestamptz not null default now(),
  unique(household_id, collected_on)
);

create table if not exists public.expenses (
  id uuid primary key default gen_random_uuid(),
  expense_date date not null default current_date,
  category text not null,
  amount numeric(12,2) not null check (amount > 0),
  description text,
  created_by uuid not null references public.profiles(id),
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;
alter table public.households enable row level security;
alter table public.collections enable row level security;
alter table public.expenses enable row level security;

-- Fungsi pemeriksa peran agar kebijakan RLS tidak berulang.
create or replace function public.is_treasurer()
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.profiles where id=auth.uid() and role in ('bendahara','admin')) $$;

-- Profil: semua anggota login dapat melihat daftar nama; hanya bendahara/admin mengubah.
create policy "profiles read authenticated" on public.profiles for select to authenticated using (true);
create policy "profiles manage treasurer" on public.profiles for all to authenticated using (public.is_treasurer()) with check (public.is_treasurer());

-- Rumah: semua pengguna login dapat melihat; hanya bendahara/admin mengelola.
create policy "households read authenticated" on public.households for select to authenticated using (true);
create policy "households manage treasurer" on public.households for all to authenticated using (public.is_treasurer()) with check (public.is_treasurer());

-- Setoran: semua anggota dapat melihat dan petugas dapat mencatat atas nama dirinya.
create policy "collections read authenticated" on public.collections for select to authenticated using (true);
create policy "collections insert own" on public.collections for insert to authenticated with check (collector_id=auth.uid());
create policy "collections update treasurer" on public.collections for update to authenticated using (public.is_treasurer()) with check (public.is_treasurer());
create policy "collections delete treasurer" on public.collections for delete to authenticated using (public.is_treasurer());

-- Pengeluaran hanya dapat ditambahkan/diubah bendahara atau admin; semua anggota dapat melihat.
create policy "expenses read authenticated" on public.expenses for select to authenticated using (true);
create policy "expenses insert treasurer" on public.expenses for insert to authenticated with check (public.is_treasurer() and created_by=auth.uid());
create policy "expenses update treasurer" on public.expenses for update to authenticated using (public.is_treasurer()) with check (public.is_treasurer());
create policy "expenses delete treasurer" on public.expenses for delete to authenticated using (public.is_treasurer());

-- Membuat 44 rumah awal. Ganti house_name/address setelah daftar rumah tersedia.
insert into public.households(house_no,house_name)
select n, 'Rumah ' || n from generate_series(1,44) as n
on conflict (house_no) do nothing;

-- PENTING:
-- Buat akun anggota melalui Supabase Authentication > Users > Add user.
-- Setelah akun dibuat, masukkan profil dengan UUID user tersebut:
-- insert into public.profiles(id,full_name,role)
-- values ('UUID_DARI_AUTH_USERS','Nama Anggota','petugas');
-- Set role bendahara untuk akun bendahara; admin untuk pengelola utama.


-- Pengaturan pusat aplikasi: nominal resmi jimpitan.
create table if not exists public.app_settings (
  key text primary key,
  value text not null,
  updated_by uuid references public.profiles(id),
  updated_at timestamptz not null default now()
);
alter table public.app_settings enable row level security;
drop policy if exists "settings read authenticated" on public.app_settings;
drop policy if exists "settings manage treasurer" on public.app_settings;
create policy "settings read authenticated" on public.app_settings
  for select to authenticated using (true);
create policy "settings manage treasurer" on public.app_settings
  for all to authenticated using (public.is_treasurer())
  with check (public.is_treasurer());

insert into public.app_settings(key,value)
values ('fixed_amount','500')
on conflict (key) do nothing;

-- Memastikan setiap transaksi memakai nominal resmi yang sama.
create or replace function public.enforce_fixed_collection_amount()
returns trigger language plpgsql security definer set search_path=public
as $$
declare expected numeric;
begin
  select value::numeric into expected from public.app_settings where key='fixed_amount';
  if expected is null then expected := 500; end if;
  if new.amount <> expected then
    raise exception 'Nominal jimpitan harus sesuai pengaturan resmi: Rp %', expected;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_fixed_collection_amount on public.collections;
create trigger trg_fixed_collection_amount
before insert or update of amount on public.collections
for each row execute function public.enforce_fixed_collection_amount();
