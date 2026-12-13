-- =====================================================================
--  S-Tec-Business-Site-Overview v1.9.1 — 관리자 전화번호 (로그인한 사람만 보기)
--  · 공개 웹(깃허브)에는 번호 뒷자리를 가리고, 전체 번호는 이 표에만 둡니다.
--  · 표는 직접 읽을 수 없고(RLS · 권한 없음), 승인된 사용 중 계정(can_use)이
--    stso_phones() 로 부를 때만 번호를 돌려줍니다.
--  · 수파베이스 SQL Editor 에 붙여넣고 Run 한 번. 여러 번 실행해도 안전합니다.
--  Designed & Developed by Rat Rae Choi
-- =====================================================================
create table if not exists public.stso_phones (
  k text primary key,            -- s:<사업장 id>:mtel · b:<지사>:tel · h:<지사>:tel
  phone text not null,
  updated_at timestamptz not null default now()
);
alter table public.stso_phones enable row level security;
revoke all on public.stso_phones from anon, authenticated;

create or replace function public.stso_phones() returns json
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.can_use() then return null; end if;
  return (select coalesce(json_object_agg(k, phone), '{}'::json) from public.stso_phones);
end $$;
revoke all on function public.stso_phones() from public, anon;
grant execute on function public.stso_phones() to authenticated;

-- 제작자·관리자가 번호를 고치거나 새 사업장 번호를 넣을 때 (예: select public.admin_set_phone('s:160:mtel','010-1234-5678');)
create or replace function public.admin_set_phone(p_k text, p_phone text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception '권한이 없습니다'; end if;
  if coalesce(trim(p_phone), '') = '' then delete from public.stso_phones where k = p_k;
  else insert into public.stso_phones(k, phone) values (p_k, trim(p_phone))
       on conflict (k) do update set phone = excluded.phone, updated_at = now(); end if;
end $$;
revoke all on function public.admin_set_phone(text, text) from public, anon;
grant execute on function public.admin_set_phone(text, text) to authenticated;

-- 번호 자료는 사내용 파일(supabase_phones_실행용.sql)로만 따로 실행합니다 — 이 공개 파일에는 번호가 없습니다.
