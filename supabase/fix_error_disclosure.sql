-- ============================================================================
-- 错误文案脱敏补丁：统一 app_set_role 的拒绝原因
-- ============================================================================
-- 背景：线上 app_set_role 仍是旧版，拒绝时会分别返回
--       「会话无效，请重新登录」「无权操作：仅管理员可修改角色」「非法角色」。
--       攻击者直接调 RPC 可借这些差异探测内部校验逻辑。
-- 修复：所有拒绝分支统一返回「操作失败」，不暴露具体原因。
--       真实原因仍留在数据库日志，界面/接口一律看不到。
--
-- 用法：Supabase → SQL Editor → 粘贴下面整段 → Run（幂等，可重复执行）。
--       不影响登录、不影响已收紧的权限，不用重跑其它脚本。
-- ============================================================================

create or replace function public.app_set_role(
  p_caller text, p_token text, p_device text, p_target text, p_role text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_caller_role text;
  v_valid_session boolean;
begin
  if p_caller is null or p_token is null or p_device is null
     or p_target is null or p_role is null then
    raise exception '操作失败';
  end if;

  select exists(
    select 1
      from public.sessions s
     where s.username = p_caller
       and s.token = p_token
       and s.device_type = p_device
  ) into v_valid_session;

  if not v_valid_session then
    raise exception '操作失败';
  end if;

  select role
    into v_caller_role
    from public.users
   where username = p_caller;

  if v_caller_role is distinct from 'admin' then
    raise exception '操作失败';
  end if;

  if p_role not in ('user', 'reviewer', 'admin') then
    raise exception '操作失败';
  end if;

  update public.users set role = p_role where username = p_target;
end;
$$;
