begin;

create table private.abuse_attempt (
  operation text not null check (operation in ('registration_send','otp_verify','report')),
  subject_hash text not null check (subject_hash ~ '^[0-9a-f]{64}$'),
  target_kind text,
  target_id uuid,
  attempted_at timestamptz not null,
  expires_at timestamptz not null
);
create index abuse_attempt_window on private.abuse_attempt(operation,subject_hash,attempted_at);
create index abuse_attempt_expiry on private.abuse_attempt(expires_at);
alter table private.abuse_attempt enable row level security;
revoke all on private.abuse_attempt from public, anon, authenticated, service_role;

create function private.expire_abuse_attempts() returns void
language sql set search_path='' as $$
  delete from private.abuse_attempt where ctid in (
    select ctid from private.abuse_attempt where expires_at <= clock_timestamp()
    order by expires_at limit 128 for update skip locked
  )
$$;

create function public.consume_otp_attempt_v1(p_operation text,p_email_hash text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare
  moment timestamptz; window_size interval; maximum integer; total integer;
  first_attempt timestamptz; last_attempt timestamptz;
begin
  if p_operation is null or p_operation not in ('registration_send','otp_verify')
    or p_email_hash is null or p_email_hash !~ '^[0-9a-f]{64}$' then
    raise exception 'INVALID_QUOTA_INPUT' using errcode='22023';
  end if;
  perform pg_advisory_xact_lock(hashtextextended(p_operation||':'||p_email_hash,0));
  moment := clock_timestamp();
  window_size := case when p_operation='otp_verify' then interval '15 minutes' else interval '24 hours' end;
  maximum := case when p_operation='otp_verify' then 10 else 5 end;
  perform private.expire_abuse_attempts();
  select count(*),min(attempted_at),max(attempted_at) into total,first_attempt,last_attempt
    from private.abuse_attempt where operation=p_operation and subject_hash=p_email_hash and attempted_at>moment-window_size;
  if total >= maximum then
    return jsonb_build_object('status','rate_limited','limit','window','retryAt',first_attempt+window_size);
  end if;
  if p_operation='registration_send' and last_attempt+interval '60 seconds'>moment then
    return jsonb_build_object('status','rate_limited','limit','cooldown','retryAt',last_attempt+interval '60 seconds');
  end if;
  insert into private.abuse_attempt(operation,subject_hash,attempted_at,expires_at)
    values(p_operation,p_email_hash,moment,moment+window_size);
  return jsonb_build_object('status','allowed','retryAt',moment+interval '60 seconds');
end $$;

create function public.submit_anonymous_report_v2(p_target_kind text,p_target_uuid uuid,p_anonymous_key_hash text,
  p_reason text,p_source_today text,p_source_yesterday text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare
  moment timestamptz; total integer; first_report timestamptz; last_target timestamptz;
  retry_at timestamptz; result jsonb;
begin
  if p_source_today is null or p_source_today !~ '^[0-9a-f]{64}$' or p_source_yesterday is null
    or p_source_yesterday !~ '^[0-9a-f]{64}$' or p_source_today=p_source_yesterday then
    raise exception 'INVALID_REPORT_SOURCE' using errcode='22023';
  end if;
  -- Adjacent UTC days share one lock. Acquire them in a deterministic order.
  perform pg_advisory_xact_lock(hashtextextended('report:'||least(p_source_today,p_source_yesterday),0));
  perform pg_advisory_xact_lock(hashtextextended('report:'||greatest(p_source_today,p_source_yesterday),0));
  moment := clock_timestamp();
  perform private.expire_abuse_attempts();
  select count(*),min(attempted_at),max(attempted_at) filter(where target_kind=p_target_kind and target_id=p_target_uuid)
    into total,first_report,last_target from private.abuse_attempt where operation='report'
    and subject_hash in (p_source_today,p_source_yesterday) and attempted_at>moment-interval '24 hours';
  retry_at := greatest(case when total>=5 then first_report+interval '24 hours' end,last_target+interval '24 hours');
  if retry_at>moment then return jsonb_build_object('status','rate_limited','retryAt',retry_at); end if;
  result := public.submit_segnalazione_v1(p_target_kind,p_target_uuid,null,p_anonymous_key_hash,p_reason);
  if result->>'status'='success' then
    insert into private.abuse_attempt(operation,subject_hash,target_kind,target_id,attempted_at,expires_at)
      values('report',p_source_today,p_target_kind,p_target_uuid,moment,moment+interval '24 hours');
  end if;
  return result;
end $$;

revoke all on function private.expire_abuse_attempts() from public,anon,authenticated,service_role;
revoke all on function public.consume_otp_attempt_v1(text,text),public.submit_anonymous_report_v2(text,uuid,text,text,text,text)
  from public,anon,authenticated,service_role;
grant execute on function public.consume_otp_attempt_v1(text,text),public.submit_anonymous_report_v2(text,uuid,text,text,text,text)
  to service_role;
notify pgrst,'reload schema';
commit;
