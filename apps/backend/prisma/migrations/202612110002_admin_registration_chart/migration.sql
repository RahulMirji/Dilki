BEGIN;
-- Expand reporting for the seven-day bar chart. The prior cohort response stays compatible.
CREATE FUNCTION admin_user_registration_days(p_can_finance boolean) RETURNS jsonb
LANGUAGE sql SET search_path=pg_catalog,public AS $$
 WITH days AS (
  SELECT day FROM generate_series(date_trunc('day',statement_timestamp() AT TIME ZONE 'Asia/Kolkata')-interval '6 days',
   date_trunc('day',statement_timestamp() AT TIME ZONE 'Asia/Kolkata'),interval '1 day') day
 ), payments AS MATERIALIZED (
  SELECT DISTINCT user_id FROM public.wallet_purchase_orders WHERE p_can_finance AND realm='TEST' AND state='SUCCEEDED'
 ), counts AS (
  SELECT d.day,count(signup.id)::int registered,count(pay.user_id)::int paid
  FROM days d LEFT JOIN public.users signup ON signup.created_at>=(d.day AT TIME ZONE 'Asia/Kolkata')
   AND signup.created_at<((d.day+interval '1 day') AT TIME ZONE 'Asia/Kolkata') AND signup.created_at<=statement_timestamp()
  LEFT JOIN payments pay ON pay.user_id=signup.id GROUP BY d.day
 ) SELECT jsonb_agg(jsonb_build_object('day',to_char(day,'YYYY-MM-DD'),
  'from',day AT TIME ZONE 'Asia/Kolkata','to',(day+interval '1 day') AT TIME ZONE 'Asia/Kolkata',
  'registered',registered,'paid',CASE WHEN p_can_finance THEN paid END,
  'unpaid',CASE WHEN p_can_finance THEN registered-paid END) ORDER BY day) FROM counts
$$;
REVOKE ALL ON FUNCTION admin_user_registration_days(boolean) FROM PUBLIC,dilki_app;

CREATE OR REPLACE FUNCTION admin_users_read(p_session uuid,p_hash text,p_resource text,p_query jsonb) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public AS $$
DECLARE actor uuid; target uuid:=(p_query->>'account_id')::uuid; u public.users%ROWTYPE;
 items jsonb; request public.account_deletion_requests%ROWTYPE; actions text[]:='{}'; actor_row public.admins%ROWTYPE;
 result jsonb; page_limit integer:=COALESCE((p_query->>'limit')::integer,25); q text:=COALESCE(p_query->>'query','');
 after_time timestamptz:=(p_query->>'after_time')::timestamptz; after_id uuid:=(p_query->>'after_id')::uuid;
 can_finance boolean; matched_count integer; as_of timestamptz:=statement_timestamp();
BEGIN
 actor:=public.authorize_admin_users(p_session,p_hash,CASE WHEN p_resource IN('financial','purchases') THEN 'finance' ELSE 'read' END);
 IF page_limit<1 OR page_limit>50 OR length(q)>80 THEN RAISE EXCEPTION 'VALIDATION_FAILED'; END IF;
 SELECT finance_read INTO can_finance FROM public.admins WHERE id=actor;
 IF p_query->>'payment' IS NOT NULL THEN
  IF p_query->>'payment' NOT IN('PAID','UNPAID') THEN RAISE EXCEPTION 'VALIDATION_FAILED'; END IF;
  IF NOT can_finance THEN RAISE EXCEPTION 'ADMIN_USERS_FORBIDDEN'; END IF;
 END IF;
 IF p_resource='insights' THEN
  WITH periods(key,position,from_at,to_at) AS (
   VALUES ('TODAY',1,date_trunc('day',as_of AT TIME ZONE 'Asia/Kolkata') AT TIME ZONE 'Asia/Kolkata',
     (date_trunc('day',as_of AT TIME ZONE 'Asia/Kolkata')+interval '1 day') AT TIME ZONE 'Asia/Kolkata'),
    ('YESTERDAY',2,(date_trunc('day',as_of AT TIME ZONE 'Asia/Kolkata')-interval '1 day') AT TIME ZONE 'Asia/Kolkata',
     date_trunc('day',as_of AT TIME ZONE 'Asia/Kolkata') AT TIME ZONE 'Asia/Kolkata'),
    ('LAST_3_DAYS',3,(date_trunc('day',as_of AT TIME ZONE 'Asia/Kolkata')-interval '2 days') AT TIME ZONE 'Asia/Kolkata',
     (date_trunc('day',as_of AT TIME ZONE 'Asia/Kolkata')+interval '1 day') AT TIME ZONE 'Asia/Kolkata'),
    ('LAST_7_DAYS',4,(date_trunc('day',as_of AT TIME ZONE 'Asia/Kolkata')-interval '6 days') AT TIME ZONE 'Asia/Kolkata',
     (date_trunc('day',as_of AT TIME ZONE 'Asia/Kolkata')+interval '1 day') AT TIME ZONE 'Asia/Kolkata'),
    ('ALL',5,NULL::timestamptz,NULL::timestamptz)
  ), payments AS MATERIALIZED (
   SELECT user_id,count(*) successful_payments,sum(amount_paise) amount_paise FROM public.wallet_purchase_orders
   WHERE can_finance AND realm='TEST' AND state='SUCCEEDED' GROUP BY user_id
  ), cohorts AS (
   SELECT p.key,p.position,p.from_at,p.to_at,count(signup.id)::int registered,
    count(signup.id) FILTER(WHERE signup.role='USER')::int normal_users,count(signup.id) FILTER(WHERE signup.role='HOST')::int hosts,
    count(pay.user_id)::int paid,COALESCE(sum(pay.amount_paise),0)::text amount_paise
   FROM periods p LEFT JOIN public.users signup ON (p.from_at IS NULL OR signup.created_at>=p.from_at)
    AND (p.to_at IS NULL OR signup.created_at<p.to_at) AND signup.created_at<=as_of
   LEFT JOIN payments pay ON pay.user_id=signup.id GROUP BY p.key,p.position,p.from_at,p.to_at
  ) SELECT jsonb_agg(jsonb_build_object('key',key,'from',from_at,'to',to_at,'registered',registered,
   'normal_users',normal_users,'hosts',hosts,'paid',CASE WHEN can_finance THEN paid END,
   'unpaid',CASE WHEN can_finance THEN registered-paid END,
   'recharged_paise',CASE WHEN can_finance THEN amount_paise END) ORDER BY position) INTO items FROM cohorts;
  RETURN jsonb_build_object('periods',items,'daily',public.admin_user_registration_days(can_finance),'payment_realm','TEST','can_view_payments',can_finance,'server_time',as_of);
 END IF;
 IF p_resource IN('list','lookup') THEN
  IF p_resource='lookup' AND (p_query->>'phone' IS NULL OR (p_query->>'phone')!~'^\+91[6-9][0-9]{9}$') THEN RAISE EXCEPTION 'VALIDATION_FAILED'; END IF;
  WITH matched AS MATERIALIZED (
   SELECT x.*,CASE WHEN can_finance THEN EXISTS(SELECT 1 FROM public.wallet_purchase_orders o
    WHERE o.user_id=x.id AND o.realm='TEST' AND o.state='SUCCEEDED') END has_paid
   FROM public.users x
   WHERE (p_resource<>'lookup' OR x.phone_e164=p_query->>'phone')
    AND (q='' OR x.id::text=lower(q) OR x.public_id=q OR position(lower(q) IN lower(COALESCE(x.nickname,'')))>0)
    AND (p_query->>'role' IS NULL OR x.role=p_query->>'role') AND (p_query->>'status' IS NULL OR x.status=p_query->>'status')
    AND (p_query->>'from' IS NULL OR x.created_at>=(p_query->>'from')::timestamptz)
    AND (p_query->>'to' IS NULL OR x.created_at<(p_query->>'to')::timestamptz)
    AND x.created_at<=as_of
  ), filtered AS MATERIALIZED (
   SELECT * FROM matched WHERE p_query->>'payment' IS NULL OR has_paid=(p_query->>'payment'='PAID')
  ), page AS (
   SELECT f.id,f.created_at,public.admin_user_summary(account_row)||jsonb_build_object('has_paid',f.has_paid,
    'last_seen_at',(SELECT max(last_seen_at) FROM public.devices WHERE user_id=f.id)) data
   FROM filtered f JOIN public.users account_row ON account_row.id=f.id
   WHERE after_time IS NULL OR (f.created_at,f.id)<(after_time,after_id)
   ORDER BY f.created_at DESC,f.id DESC LIMIT page_limit+1
  ) SELECT COALESCE((SELECT jsonb_agg(data ORDER BY created_at DESC,id DESC) FROM page),'[]'::jsonb),
    (SELECT count(*)::int FROM filtered) INTO items,matched_count;
  INSERT INTO public.admin_user_events(actor_id,action) VALUES(actor,CASE WHEN p_resource='lookup' THEN 'PHONE_LOOKUP' ELSE 'USER_SEARCH' END);
  RETURN jsonb_build_object('items',items,'total',matched_count,'server_time',as_of);
 END IF;
 IF target IS NULL THEN RAISE EXCEPTION 'VALIDATION_FAILED'; END IF;
 PERFORM public.expire_account_suspension(target);
 SELECT * INTO u FROM public.users WHERE id=target;
 IF NOT FOUND THEN RAISE EXCEPTION 'ADMIN_USER_NOT_FOUND'; END IF;
 IF p_resource='detail' THEN
  SELECT * INTO actor_row FROM public.admins WHERE id=actor;
  SELECT * INTO request FROM public.account_deletion_requests WHERE user_id=target ORDER BY requested_at DESC,id DESC LIMIT 1;
  IF u.status<>'DELETED' THEN
   IF actor_row.users_manage THEN
    actions:=array_append(actions,'FORCE_LOGOUT');
    IF u.status='ACTIVE' THEN actions:=actions||ARRAY['SUSPEND','BAN'];
    ELSIF u.status='SUSPENDED' THEN actions:=actions||ARRAY['RESUME','BAN'];
    ELSIF u.status='BANNED' THEN actions:=array_append(actions,'UNBAN'); END IF;
   END IF;
   IF actor_row.users_delete THEN
    IF u.status IN('ACTIVE','SUSPENDED','BANNED','UNDERAGE_BLOCKED') THEN actions:=array_append(actions,'SCHEDULE_DELETION');
    ELSIF u.status='DELETING' AND request.origin='ADMIN' AND request.restored_at IS NULL AND request.completed_at IS NULL
     THEN actions:=array_append(actions,'CANCEL_DELETION'); END IF;
   END IF;
  END IF;
  INSERT INTO public.admin_user_events(account_id,actor_id,action) VALUES(target,actor,'USER_VIEWED');
  RETURN jsonb_build_object('user',public.admin_user_summary(u)||jsonb_build_object('onboarding_step',u.onboarding_step,
    'gender',u.gender,'state',u.state,'languages',u.languages,
    'has_paid',CASE WHEN can_finance THEN EXISTS(SELECT 1 FROM public.wallet_purchase_orders WHERE user_id=target AND realm='TEST' AND state='SUCCEEDED') END,
    'last_seen_at',(SELECT max(last_seen_at) FROM public.devices WHERE user_id=target),
    'restriction',CASE WHEN u.restriction IS NULL THEN NULL ELSE jsonb_build_object('reason',u.restriction->>'reason','reference_id',u.restriction->>'reference_id',
     'restricted_at',u.restriction->>'restricted_at','suspended_until',u.restriction->>'suspended_until') END),
   'deletion',CASE WHEN request.id IS NULL THEN NULL ELSE jsonb_build_object('id',request.id,'origin',request.origin,'delete_at',request.delete_at,
    'blocked_reason',request.blocked_reason,'completed_at',request.completed_at,'restored_at',request.restored_at,'can_cancel',u.status='DELETING' AND request.origin='ADMIN' AND request.restored_at IS NULL AND request.completed_at IS NULL AND actor_row.users_delete) END,
   'active_calls',(SELECT count(*)::int FROM public.call_sessions WHERE target IN(caller_id,host_id) AND state<>'ENDED'),
   'active_sessions',(SELECT count(*)::int FROM public.sessions WHERE user_id=target AND revoked_at IS NULL AND expires_at>clock_timestamp()),
   'activity',jsonb_build_object(
    'total_calls',(SELECT count(*)::int FROM public.call_sessions WHERE target IN(caller_id,host_id)),
    'completed_calls',(SELECT count(*)::int FROM public.call_sessions WHERE target IN(caller_id,host_id) AND state='ENDED' AND connected_at IS NOT NULL),
    'messages_sent',(SELECT count(*)::int FROM public.chat_messages WHERE sender_id=target)),
   'allowed_actions',to_jsonb(actions),'server_time',clock_timestamp());
 ELSIF p_resource='operation' THEN
  SELECT receipt INTO result FROM public.admin_user_operations WHERE actor_id=actor AND account_id=target
   AND ((p_query->>'operation_id' IS NOT NULL AND id=(p_query->>'operation_id')::uuid)
    OR (p_query->>'request_key' IS NOT NULL AND request_key=(p_query->>'request_key')::uuid));
  IF result IS NULL THEN RAISE EXCEPTION 'ADMIN_OPERATION_NOT_FOUND'; END IF;
  RETURN result;
 ELSIF p_resource='financial' THEN
  SELECT COALESCE(jsonb_agg(jsonb_build_object('realm',realm,'kind',kind,'unit',unit,'balance',balance::text,'reserved',reserved::text,'frozen',frozen)),'[]'::jsonb)
   INTO items FROM public.ledger_accounts WHERE owner_id=target AND realm='TEST';
  INSERT INTO public.admin_user_events(account_id,actor_id,action) VALUES(target,actor,'USER_FINANCIAL_VIEWED');
  RETURN jsonb_build_object('accounts',items,'payments',public.admin_user_payment_summary(target),'pending_withdrawals',(SELECT count(*)::int FROM public.host_withdrawals WHERE account_id=target AND realm='TEST' AND funds_status='RESERVED'),'server_time',clock_timestamp());
 ELSIF p_resource='purchases' THEN
  SELECT COALESCE(jsonb_agg(page_row.data ORDER BY page_row.created_at DESC,page_row.id DESC),'[]'::jsonb) INTO items FROM (
   SELECT jsonb_build_object('id',id,'created_at',created_at,'fulfilled_at',fulfilled_at,'realm',realm,
    'bundle_name',bundle_name,'amount_paise',amount_paise::text,'state',state) data,created_at,id
   FROM public.wallet_purchase_orders WHERE user_id=target AND realm='TEST'
    AND (after_time IS NULL OR (created_at,id)<(after_time,after_id))
   ORDER BY created_at DESC,id DESC LIMIT page_limit+1) page_row;
 ELSIF p_resource='calls' THEN
  SELECT COALESCE(jsonb_agg(page_row.data ORDER BY page_row.created_at DESC,page_row.id DESC),'[]'::jsonb) INTO items FROM (
   SELECT jsonb_build_object('id',id,'created_at',created_at,'kind',mode,'status',state,'peer_id',CASE WHEN caller_id=target THEN host_id ELSE caller_id END,
    'connected_at',connected_at,'ended_at',ended_at,'end_reason',end_reason,'billing_mode',billing_mode) data,created_at,id
   FROM public.call_sessions WHERE target IN(caller_id,host_id) AND (after_time IS NULL OR (created_at,id)<(after_time,after_id))
   ORDER BY created_at DESC,id DESC LIMIT page_limit+1) page_row;
 ELSIF p_resource='sessions' THEN
  SELECT COALESCE(jsonb_agg(page_row.data ORDER BY page_row.created_at DESC,page_row.id DESC),'[]'::jsonb) INTO items FROM (
   SELECT jsonb_build_object('id',s.id,'created_at',s.created_at,'expires_at',s.expires_at,'revoked_at',s.revoked_at,
    'platform',d.platform,'app_version',d.app_version,'last_seen_at',d.last_seen_at) data,s.created_at,s.id
   FROM public.sessions s LEFT JOIN public.devices d ON d.user_id=s.user_id AND d.device_id=s.device_id
   WHERE s.user_id=target AND (after_time IS NULL OR (s.created_at,s.id)<(after_time,after_id))
   ORDER BY s.created_at DESC,s.id DESC LIMIT page_limit+1) page_row;
 ELSIF p_resource='warnings' THEN
  SELECT COALESCE(jsonb_agg(page_row.data ORDER BY page_row.created_at DESC,page_row.id DESC),'[]'::jsonb) INTO items FROM (
   SELECT jsonb_build_object('id',id,'created_at',issued_at,'call_id',call_id,'violation',violation,'level',level,'consequence',consequence,
    'expires_at',expires_at,'acknowledged_at',acknowledged_at,'reversed_at',reversed_at) data,issued_at created_at,id FROM public.account_strikes
   WHERE account_id=target AND (after_time IS NULL OR (issued_at,id)<(after_time,after_id))
   ORDER BY issued_at DESC,id DESC LIMIT page_limit+1) page_row;
 ELSIF p_resource='events' THEN
  SELECT COALESCE(jsonb_agg(page_row.data ORDER BY page_row.created_at DESC,page_row.id DESC),'[]'::jsonb) INTO items FROM (
   SELECT jsonb_build_object('id',e.id,'created_at',e.created_at,'action',e.action,'actor_name',a.name,'operation_id',e.operation_id,
    'reason_code',e.reason_code,'private_note',e.private_note,'before_status',e.before_status,'after_status',e.after_status) data,e.created_at,e.id
   FROM public.admin_user_events e LEFT JOIN public.admins a ON a.id=e.actor_id WHERE e.account_id=target
    AND (after_time IS NULL OR (e.created_at,e.id)<(after_time,after_id)) ORDER BY e.created_at DESC,e.id DESC LIMIT page_limit+1) page_row;
 ELSE RAISE EXCEPTION 'VALIDATION_FAILED'; END IF;
 RETURN jsonb_build_object('items',items,'server_time',clock_timestamp());
END $$;
REVOKE ALL ON FUNCTION admin_users_read(uuid,text,text,jsonb) FROM PUBLIC,dilki_app;

COMMIT;
