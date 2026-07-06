-- ============================================================
-- מאגר תקלות מלגזות לינדה — סכמת מסד נתונים ל-Supabase
-- ============================================================
-- הריצו את כל הקובץ הזה ב-Supabase Dashboard:
-- Project → SQL Editor → New query → הדביקו את התוכן → Run
--
-- ⚠️ שדרוג ממערכת קיימת: אם כבר יש לכם טבלת faults ישנה (בלי מחיקה
-- רכה ובלי מניעת כפילויות), פשוט הריצו את הקובץ הזה כמו שהוא -
-- הפקודות "create table if not exists" ו-"if not exists" בטוחות
-- להרצה חוזרת ולא ימחקו נתונים קיימים; הן רק יוסיפו את מה שחסר.
-- ============================================================

create table if not exists faults (
  id uuid primary key default gen_random_uuid(),
  model text not null,
  code text not null,
  controller text,
  severity text default 'בינוני',
  description text,
  cause text,
  test_order text,
  linde_solution text,
  field_exp text,
  related text,
  notes text,
  created_at timestamp with time zone default now(),
  updated_at timestamp with time zone default now(),
  deleted_at timestamp with time zone
);

-- מוסיף את עמודת המחיקה הרכה גם אם הטבלה כבר הייתה קיימת קודם
-- (create table if not exists לבדו לא מוסיף עמודות לטבלה שכבר קיימת)
alter table faults add column if not exists deleted_at timestamp with time zone;

-- מונע כפילות של אותו דגם+קוד תקלה (התעלמות מרישיות ורווחים מיותרים),
-- אך ורק בין רשומות פעילות (לא נמחקות) — כך אפשר "לשחזר" ואז שוב
-- להוסיף בלי להיתקע בהתנגשות עם רשומה ישנה שבסל המיחזור.
create unique index if not exists faults_model_code_unique
  on faults (lower(trim(model)), lower(trim(code)))
  where deleted_at is null;

-- טריגר לעדכון אוטומטי של updated_at בכל שינוי
create or replace function set_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

drop trigger if exists trg_faults_updated_at on faults;
create trigger trg_faults_updated_at
  before update on faults
  for each row
  execute function set_updated_at();

-- ============================================================
-- הרשאות גישה (Row Level Security)
-- ============================================================
-- לצורך פשטות, המאגר הזה פתוח לקריאה/כתיבה לכל מי שיש לו את
-- כתובת הפרויקט והמפתח הציבורי (anon key). זה מתאים לצוות סגור
-- שמשתמש רק דרך האפליקציה. אם בעתיד תרצו הגנה נוספת (למשל
-- התחברות משתמשים אמיתית), אפשר להחליף למדיניות מבוססת auth.uid().

alter table faults enable row level security;

drop policy if exists "faults_select_all" on faults;
create policy "faults_select_all" on faults
  for select using (true);

drop policy if exists "faults_insert_all" on faults;
create policy "faults_insert_all" on faults
  for insert with check (true);

drop policy if exists "faults_update_all" on faults;
create policy "faults_update_all" on faults
  for update using (true);

drop policy if exists "faults_delete_all" on faults;
create policy "faults_delete_all" on faults
  for delete using (true);

-- ============================================================
-- מאפשר עדכונים חיים (Realtime) על הטבלה
-- ============================================================
-- (בטוח להרצה חוזרת - לא ייכשל אם הטבלה כבר נוספה בעבר)
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and tablename = 'faults'
  ) then
    alter publication supabase_realtime add table faults;
  end if;
end $$;
