-- NEXXA schedule: run once in Supabase > SQL Editor (project rnwyahcimnhrpgzylcad)
create table if not exists public.tasks (
  id text primary key,
  t text not null,
  g text not null default 'doc',
  d text not null default '',
  ps date not null,
  pe date not null,
  as_ date,
  ae date,
  s text not null default 'todo' check (s in ('todo','doing','review','done')),
  ev text not null default '',
  updated_at timestamptz not null default now()
);
create table if not exists public.meetings (
  id text primary key,
  d date not null,
  od date not null,
  f text not null,
  q jsonb not null default '[]',
  n text not null default '',
  ok boolean not null default false,
  hol text,
  updated_at timestamptz not null default now()
);
create table if not exists public.meeting_files (
  id uuid primary key default gen_random_uuid(),
  meeting_id text not null references public.meetings(id) on delete cascade,
  name text not null,
  path text not null unique,
  size bigint not null default 0,
  mime text,
  created_at timestamptz not null default now()
);
create index if not exists meeting_files_meeting_id_idx on public.meeting_files(meeting_id);

-- The page is a public site with no login, so anyone with the link can read and edit.
alter table public.tasks enable row level security;
alter table public.meetings enable row level security;
alter table public.meeting_files enable row level security;
do $$ declare t text; begin
  foreach t in array array['tasks','meetings','meeting_files'] loop
    execute format('drop policy if exists %I on public.%I', t||'_read', t);
    execute format('drop policy if exists %I on public.%I', t||'_write', t);
    execute format('create policy %I on public.%I for select to anon, authenticated using (true)', t||'_read', t);
    execute format('create policy %I on public.%I for all to anon, authenticated using (true) with check (true)', t||'_write', t);
  end loop;
end $$;

-- File storage: public bucket, 50 MB per file, common document / image / video types
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('nexxa-files', 'nexxa-files', true, 52428800, array[
  'image/*','video/mp4','video/quicktime','application/pdf','text/plain','text/csv',
  'application/zip','application/x-zip-compressed',
  'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'application/vnd.openxmlformats-officedocument.presentationml.presentation',
  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  'application/msword','application/vnd.ms-powerpoint','application/vnd.ms-excel'])
on conflict (id) do update set public = excluded.public, file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;
drop policy if exists nexxa_files_read on storage.objects;
drop policy if exists nexxa_files_insert on storage.objects;
drop policy if exists nexxa_files_delete on storage.objects;
create policy nexxa_files_read on storage.objects for select to anon, authenticated using (bucket_id = 'nexxa-files');
create policy nexxa_files_insert on storage.objects for insert to anon, authenticated with check (bucket_id = 'nexxa-files');
create policy nexxa_files_delete on storage.objects for delete to anon, authenticated using (bucket_id = 'nexxa-files');

-- Starting data (status as of Fri 11 Dec 2569). Re-running does not overwrite edits.
insert into public.tasks (id,t,g,d,ps,pe,as_,ae,s,ev) values
('t1','วางโครงงานและเลือกอุปกรณ์','doc','ศึกษาคู่มือคัดกรองใบผัก ขั้น 1–9, เลือก ESP32-CAM (OV2640) + ESP32 DevKit','2026-11-02','2026-11-06','2026-11-02','2026-11-06','done',''),
('t2','ESP32-CAM ถ่ายรูปส่งผ่าน WiFi','hw','esp32cam_capture.ino, camera.py','2026-11-04','2026-11-13','2026-11-05','2026-11-12','done',''),
('t3','ขั้น 1–3 เช็กเบลอ แสง และแก้สีด้วยการ์ดเทา','vision','quality.py, white_balance.py','2026-11-09','2026-11-17','2026-11-10','2026-11-18','done',''),
('t4','ขั้น 4–5 แยกต้นผัก ตัดแสงสะท้อนและเงา หาใบอัตโนมัติ','vision','segmentation.py (กรอบ AUTO, NO_PLANT)','2026-11-16','2026-11-24','2026-11-17','2026-11-24','done',''),
('t5','ขั้น 6–8 Lab a*b*, Morphology, แบ่ง 3 กลุ่ม','vision','color_analysis.py, cleanup.py, decision.py, pipeline.py','2026-11-23','2026-12-04','2026-11-23','2026-12-04','done',''),
('t6','หน้ารายงานพร้อมรูป และบันทึก results.csv','app','report.py, storage.py, visualize.py (ดีไซน์ NEXXA)','2026-11-30','2026-12-11','2026-12-01',null,'review','ส่งให้อาจารย์ดูวันศุกร์ 11 ธ.ค.'),
('t7','AI วิเคราะห์โรคใบด้วย Ollama + Gemini + ค้นข้อมูลพืช','ai','ai_doctor.py, ollama_ai.py, web_search.py, plant_knowledge.py','2026-12-07','2026-12-18','2026-12-07',null,'doing',''),
('t10','รถเดินตามเส้น หยุดที่สถานี RFID','hw','robot_line_rfid.ino, stations.py, robot_link.py','2026-12-07','2026-12-20','2026-12-08',null,'doing',''),
('t9','ฐานข้อมูล NEXXA DATABASE (Supabase)','data','database.py, database/schema.sql, pending_upload','2026-12-14','2026-12-22',null,null,'todo',''),
('t8','แชต NEXXA พูดเสียงได้ ตอบตามภาษาที่เลือก','ai','mobile_chat.py, plant_faq.py','2026-12-16','2026-12-25',null,null,'todo',''),
('t17','เก็บชุดรูปใบผักจริงและติดป้าย ปกติ / เหลือง / ไหม้','data','เป้าหมายอย่างน้อย 200 รูป แยกตามสถานี','2026-12-21','2027-01-08',null,null,'todo',''),
('t11','ถ่ายรูปด้วยกล้องมือถือผ่าน HTTPS','app','phone_camera.py, phone_https.py (Android / iOS)','2026-12-21','2026-12-26',null,null,'todo',''),
('t12','หน้าจอสถานี: เลขสถานี ไอคอนแบต รายงานเฉพาะต้นผัก','app','station_ui.py, battery_monitor.py','2026-12-23','2026-12-30',null,null,'todo',''),
('t19','เขียนรูปเล่ม บทที่ 1–3','doc','บทนำ ทฤษฎี (Lab, Morphology) วิธีดำเนินงาน','2026-12-28','2027-01-22',null,null,'todo',''),
('t13','โค้ดหยุดหลบสิ่งกีดขวาง + แสดงระยะ ultrasonic','hw','robot_line_rfid.ino, คำสั่งทดสอบเซนเซอร์','2026-12-28','2027-01-02',null,null,'todo',''),
('t14','การ์ดแจ้งผลทาง LINE','app','ส่งผลตรวจใบผักเข้า LINE','2026-12-28','2027-01-03',null,null,'todo',''),
('t16','ต่อสาย HC-SR04 และทดสอบหยุดหน้าสิ่งกีดขวาง','hw','ทดสอบระยะหยุด 3 ระยะ บันทึกผล','2027-01-04','2027-01-08',null,null,'todo',''),
('t18','ขั้น 9 วัด Recall / Precision และปรับค่าเกณฑ์','vision','evaluate.py, config.py','2027-01-04','2027-01-15',null,null,'todo',''),
('t20','ทดสอบทั้งระบบ วิ่งครบทุกสถานี','test','รถ + กล้อง + OpenCV + AI + ฐานข้อมูล + LINE','2027-01-11','2027-01-22',null,null,'todo',''),
('t21','ความเสถียร: แบตเตอรี่ วิ่งต่อเนื่อง 30 นาที ส่งข้อมูลค้าง','test','battery_monitor.py, pending_upload.jsonl','2027-01-18','2027-01-27',null,null,'todo',''),
('t15','คู่มือใช้งาน คู่มือโค้ด และวิดีโอสอน','doc','docs/manual (PDF 2 เล่ม + MP4)','2027-01-25','2027-02-05',null,null,'todo',''),
('t22','ปรับหน้ารายงานและแชตตามคำแนะนำอาจารย์','app','report.py, mobile_chat.py','2027-01-25','2027-02-03',null,null,'todo',''),
('t23','เขียนรูปเล่ม บทที่ 4–5 ผลการทดลองและสรุป','doc','ตาราง Recall / Precision รูปผลจริง ปัญหาและข้อเสนอแนะ','2027-01-25','2027-02-05',null,null,'todo',''),
('t24','สไลด์ โปสเตอร์ และวิดีโอสาธิต','doc','ใช้รูปจาก output/overlay และวิดีโอรถวิ่งจริง','2027-02-01','2027-02-10',null,null,'todo',''),
('t25','ซ้อมนำเสนอ แก้ตามอาจารย์ และส่งฉบับสมบูรณ์','doc','ส่งรูปเล่ม + โค้ด + คู่มือ','2027-02-08','2027-02-12',null,null,'todo','')
on conflict (id) do nothing;

insert into public.meetings (id,d,od,f,q,n,ok,hol) values
('m1','2026-12-11','2026-12-11','ครั้งแรก: สรุปงานที่เสร็จ (OpenCV ขั้น 1–8) ส่งหน้ารายงานพร้อมรูปให้ตรวจ และอัปเดต AI วิเคราะห์ใบกับรถเดินตามเส้น RFID','["เกณฑ์ % ใบเหลือง/ไหม้ที่ใช้แบ่ง 3 กลุ่มเหมาะไหม","หน้ารายงานควรมีข้อมูลอะไรเพิ่ม","จำนวนสถานีและระยะทางที่ใช้สาธิตจริง"]'::jsonb,'',false,null),
('m2','2026-12-18','2026-12-18','AI วิเคราะห์ใบเสร็จ รถหยุดที่สถานีได้ เริ่มฐานข้อมูลและแชต','["ควรมีฐานข้อมูลออนไลน์หรือเก็บในเครื่องพอ","อาจารย์อยากให้ทดสอบกับผักชนิดไหน"]'::jsonb,'',false,null),
('m3','2026-12-25','2026-12-25','ฐานข้อมูล Supabase แชตเสียง NEXXA และเริ่มเก็บชุดรูป','["เกณฑ์ติดป้ายรูป ใครช่วยยืนยันว่าใบป่วยจริง"]'::jsonb,'',false,null),
('m4','2027-01-01','2027-01-01','วันหยุดปีใหม่ ส่งความคืบหน้ากล้องมือถือและหน้าจอสถานีเป็นข้อความแทน','["ส่งโครงร่างบทที่ 1–3 ให้อาจารย์อ่านล่วงหน้า"]'::jsonb,'',false,'วันขึ้นปีใหม่'),
('m5','2027-01-08','2027-01-08','หยุดหลบสิ่งกีดขวาง HC-SR04 การ์ด LINE และชุดรูปครบ','["ต้องเก็บรูปขั้นต่ำกี่รูป","รูปแบบรูปเล่มที่ภาควิชากำหนด"]'::jsonb,'',false,null),
('m6','2027-01-15','2027-01-15','Recall / Precision หลังปรับค่า','["ค่า Recall ที่ยอมรับได้สำหรับใบป่วย"]'::jsonb,'',false,null),
('m7','2027-01-22','2027-01-22','ผลทดสอบทั้งระบบ วิ่งครบทุกสถานี และส่งร่างบทที่ 1–3','["ขอความเห็นร่างบทที่ 1–3"]'::jsonb,'',false,null),
('m8','2027-01-29','2027-01-29','ความเสถียรและแบตเตอรี่ เริ่มคู่มือและบทที่ 4–5','["ปัญหาที่เจอในสนามจริงควรใส่ในรายงานแค่ไหน"]'::jsonb,'',false,null),
('m9','2027-02-05','2027-02-05','คู่มือใช้งาน บทที่ 4–5 ร่างสไลด์และโปสเตอร์','["เวลานำเสนอกี่นาที ใครเป็นกรรมการ"]'::jsonb,'',false,null),
('m10','2027-02-12','2027-02-12','ซ้อมนำเสนอ ตรวจรูปเล่มฉบับสุดท้าย','["ยืนยันวันส่งและสิ่งที่ต้องส่ง"]'::jsonb,'',false,null)
on conflict (id) do nothing;
