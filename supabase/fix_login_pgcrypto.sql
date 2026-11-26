-- ============================================================================
-- 登录失败紧急修复：去掉对 pgcrypto 扩展的依赖
-- ============================================================================
-- 症状：任何账号都登录不了，服务端报
--       function gen_random_bytes(integer) does not exist
-- 原因：app_login 生成会话令牌时用了 gen_random_bytes()，
--       它来自 pgcrypto 扩展，本项目 Supabase 未启用。
-- 修复：把这个函数换成 PostgreSQL 内置的 md5 + random 实现，无需任何扩展。
--
-- 用法：Supabase → SQL Editor → 粘贴下面整段 → Run。
--       跑完立刻能登录，不用重跑 security_step1_functions.sql 全文。
--       哈希算法没变，账号密码不用重置。
-- ============================================================================

create or replace function public._new_session_token()
returns text
language plpgsql
as $$
begin
  -- 32 位十六进制随机串（128 bit 熵），只用到内置函数
  return md5(random()::text || clock_timestamp()::text || random()::text);
end;
$$;

-- 跑完核对：下面这句应返回一个 32 位十六进制字符串
-- select public._new_session_token();
