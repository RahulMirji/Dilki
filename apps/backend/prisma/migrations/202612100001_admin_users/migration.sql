-- Additive account operations. Financial history and existing lifecycle rows stay intact.
ALTER TABLE admins ADD COLUMN users_read boolean NOT NULL DEFAULT false,
 ADD COLUMN users_manage boolean NOT NULL DEFAULT false, ADD COLUMN users_delete boolean NOT NULL DEFAULT false;
ALTER TABLE users ADD COLUMN admin_revision bigint NOT NULL DEFAULT 0 CHECK(admin_revision>=0);
CREATE INDEX admin_users_created_page ON users(created_at DESC,id DESC);
CREATE INDEX admin_users_suspended ON users(id) WHERE status='SUSPENDED' AND restriction->>'source'='ADMIN';
ALTER TABLE account_deletion_requests ADD COLUMN origin text NOT NULL DEFAULT 'USER' CHECK(origin IN('USER','ADMIN')),
 ADD COLUMN initiated_by uuid REFERENCES admins(id), ADD COLUMN prior_status text,
 ADD COLUMN prior_restriction jsonb, ADD COLUMN cancellation_origin text CHECK(cancellation_origin IN('USER','ADMIN'));
REVOKE DELETE ON account_deletion_requests FROM dilki_app;
CREATE TABLE admin_user_operations (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), request_key uuid NOT NULL, actor_id uuid NOT NULL REFERENCES admins(id),
 session_id uuid NOT NULL, account_id uuid NOT NULL REFERENCES users(id), action text NOT NULL,
 fingerprint text NOT NULL, receipt jsonb NOT NULL, created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
 UNIQUE(actor_id,request_key)
);
CREATE INDEX admin_user_operations_account ON admin_user_operations(account_id,created_at DESC,id DESC);
CREATE TABLE admin_user_events (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), account_id uuid REFERENCES users(id), actor_id uuid REFERENCES admins(id),
 operation_id uuid REFERENCES admin_user_operations(id), action text NOT NULL, reason_code text,
 private_note text, before_status text, after_status text, created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX admin_user_events_account ON admin_user_events(account_id,created_at DESC,id DESC);
REVOKE ALL ON admin_user_operations,admin_user_events FROM PUBLIC,dilki_app;

CREATE FUNCTION admin_users_revision_guard() RETURNS trigger LANGUAGE plpgsql SET search_path=pg_catalog,public AS $$
BEGIN
 IF OLD.status='DELETING' AND NEW.status IS DISTINCT FROM OLD.status AND current_user='dilki_app'
  AND EXISTS(SELECT 1 FROM public.account_deletion_requests WHERE user_id=OLD.id AND origin='ADMIN' AND restored_at IS NULL AND completed_at IS NULL)
 THEN RAISE EXCEPTION 'ADMIN_RESTORE_FORBIDDEN'; END IF;
 IF (NEW.status,NEW.restriction,NEW.deletion,NEW.role) IS DISTINCT FROM (OLD.status,OLD.restriction,OLD.deletion,OLD.role)
 THEN NEW.admin_revision:=OLD.admin_revision+1; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER admin_users_revision BEFORE UPDATE ON users FOR EACH ROW EXECUTE FUNCTION admin_users_revision_guard();
CREATE FUNCTION admin_deletion_request_guard() RETURNS trigger LANGUAGE plpgsql SET search_path=pg_catalog,public AS $$
BEGIN
 IF current_user='dilki_app' AND (NEW.origin='ADMIN' OR (TG_OP='UPDATE' AND OLD.origin='ADMIN'))
 THEN RAISE EXCEPTION 'ADMIN_RESTORE_FORBIDDEN'; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER admin_deletion_origin BEFORE INSERT OR UPDATE
 ON account_deletion_requests FOR EACH ROW EXECUTE FUNCTION admin_deletion_request_guard();
-- Old reminder workers cannot enqueue restoration instructions for an administrator-only request.
CREATE FUNCTION admin_deletion_reminder_guard() RETURNS trigger LANGUAGE plpgsql SET search_path=pg_catalog,public AS $$
BEGIN
 IF EXISTS(SELECT 1 FROM public.account_deletion_requests WHERE id=NEW.request_id AND origin='ADMIN') THEN RETURN NULL; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER admin_deletion_reminders BEFORE INSERT ON deletion_reminder_deliveries FOR EACH ROW EXECUTE FUNCTION admin_deletion_reminder_guard();

CREATE FUNCTION authorize_admin_users(p_session uuid,p_hash text,p_capability text) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public AS $$
DECLARE actor uuid;
BEGIN
 SELECT a.id INTO actor FROM public.admins a JOIN public.admin_sessions s ON s.admin_id=a.id
 WHERE s.id=p_session AND s.token_hash=p_hash AND s.revoked_at IS NULL AND s.expires_at>clock_timestamp()
  AND a.active AND s.auth_version=a.auth_version AND a.users_read
  AND CASE p_capability WHEN 'read' THEN true WHEN 'manage' THEN a.users_manage WHEN 'delete' THEN a.users_delete
   WHEN 'finance' THEN a.finance_read ELSE false END FOR SHARE OF a,s;
 IF actor IS NULL THEN RAISE EXCEPTION 'ADMIN_USERS_FORBIDDEN'; END IF;
 RETURN actor;
END $$;
REVOKE ALL ON FUNCTION authorize_admin_users(uuid,text,text) FROM PUBLIC,dilki_app;

CREATE FUNCTION expire_account_suspension(p_account uuid) RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public AS $$
DECLARE u public.users%ROWTYPE;
BEGIN
 -- No write lock for ordinary ACTIVE reads. PostgreSQL rechecks these predicates after a conflicting update.
 SELECT * INTO u FROM public.users WHERE id=p_account AND status='SUSPENDED' AND restriction->>'source'='ADMIN'
  AND restriction->>'suspended_until' IS NOT NULL AND (restriction->>'suspended_until')::timestamptz<=clock_timestamp() FOR UPDATE;
 IF NOT FOUND THEN RETURN false; END IF;
 UPDATE public.users SET status='ACTIVE',restriction=NULL WHERE id=p_account;
 INSERT INTO public.admin_user_events(account_id,action,before_status,after_status)
 VALUES(p_account,'SUSPENSION_EXPIRED','SUSPENDED','ACTIVE');
 RETURN true;
END $$;
CREATE FUNCTION expire_admin_suspensions(p_limit integer DEFAULT 50) RETURNS integer
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public AS $$
DECLARE candidate uuid; total integer:=0;
BEGIN
 IF p_limit<1 OR p_limit>100 THEN RAISE EXCEPTION 'VALIDATION_FAILED'; END IF;
 FOR candidate IN SELECT id FROM public.users WHERE status='SUSPENDED' AND restriction->>'source'='ADMIN'
  AND (restriction->>'suspended_until')::timestamptz<=clock_timestamp() ORDER BY id FOR UPDATE SKIP LOCKED LIMIT p_limit
 LOOP IF public.expire_account_suspension(candidate) THEN total:=total+1; END IF; END LOOP;
 RETURN total;
END $$;
REVOKE ALL ON FUNCTION expire_account_suspension(uuid),expire_admin_suspensions(integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION expire_account_suspension(uuid),expire_admin_suspensions(integer) TO dilki_app;

CREATE FUNCTION admin_user_summary(u public.users) RETURNS jsonb LANGUAGE sql SET search_path=pg_catalog,public AS $$
 SELECT jsonb_build_object('id',u.id,'public_id',u.public_id,'nickname',u.nickname,'role',u.role,'status',u.status,
  'created_at',u.created_at,'phone_masked',CASE WHEN u.phone_e164 IS NULL THEN NULL ELSE '+91 ••••••'||right(u.phone_e164,4) END,
  'admin_revision',u.admin_revision::text,'verification_status',(SELECT status FROM public.host_verifications WHERE user_id=u.id ORDER BY submitted_at DESC,id DESC LIMIT 1))
$$;
REVOKE ALL ON FUNCTION admin_user_summary(public.users) FROM PUBLIC,dilki_app;

CREATE FUNCTION admin_users_action(p_session uuid,p_hash text,p_account uuid,p_body jsonb) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public AS $$
<<user_action>>
DECLARE actor uuid; u public.users%ROWTYPE; prior public.admin_user_operations%ROWTYPE; request public.account_deletion_requests%ROWTYPE;
 action text:=p_body->>'action'; note text:=btrim(p_body->>'private_note'); reason text:=p_body->>'reason_code';
 request_key uuid:=(p_body->>'request_key')::uuid; operation uuid:=gen_random_uuid(); result jsonb;
 until_at timestamptz; revoked integer:=0; new_status text; old_status text; new_restriction jsonb; required_cap text;
BEGIN
 IF request_key IS NULL OR note IS NULL OR length(note) NOT BETWEEN 1 AND 500 OR action IS NULL
  OR action NOT IN('SUSPEND','RESUME','BAN','UNBAN','FORCE_LOGOUT','SCHEDULE_DELETION','CANCEL_DELETION')
 THEN RAISE EXCEPTION 'VALIDATION_FAILED'; END IF;
 required_cap:=CASE WHEN action IN('SCHEDULE_DELETION','CANCEL_DELETION') THEN 'delete' ELSE 'manage' END;
 actor:=public.authorize_admin_users(p_session,p_hash,required_cap);
 -- Account-first order agrees with mobile login/logout, restore and payout admission.
 SELECT * INTO u FROM public.users WHERE id=p_account FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'ADMIN_USER_NOT_FOUND'; END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended('admin-user:'||actor::text||':'||request_key::text,0));
 SELECT * INTO prior FROM public.admin_user_operations WHERE actor_id=actor AND admin_user_operations.request_key=user_action.request_key;
 IF FOUND THEN
  IF prior.account_id<>p_account OR prior.fingerprint<>p_body::text THEN RAISE EXCEPTION 'ADMIN_OPERATION_CONFLICT'; END IF;
  RETURN prior.receipt;
 END IF;
 IF (p_body->>'expected_revision') IS NULL OR (p_body->>'expected_revision')::bigint<>u.admin_revision
 THEN RAISE EXCEPTION 'ADMIN_USER_CONFLICT'; END IF;
 IF u.status='DELETED' THEN RAISE EXCEPTION 'ADMIN_ACTION_UNAVAILABLE'; END IF;
 old_status:=u.status; new_status:=u.status; new_restriction:=u.restriction;
 IF action IN('BAN','SCHEDULE_DELETION') AND p_body->>'confirmation' IS DISTINCT FROM u.public_id THEN RAISE EXCEPTION 'VALIDATION_FAILED'; END IF;
 IF action IN('SUSPEND','BAN') THEN
  IF u.status NOT IN('ACTIVE','SUSPENDED') OR (action='SUSPEND' AND u.status<>'ACTIVE') THEN RAISE EXCEPTION 'ADMIN_ACTION_UNAVAILABLE'; END IF;
  IF reason IS NULL OR reason NOT IN('INAPPROPRIATE_CONTENT','HARASSMENT','FRAUD','IMPERSONATION') THEN RAISE EXCEPTION 'VALIDATION_FAILED'; END IF;
  new_status:=CASE WHEN action='BAN' THEN 'BANNED' ELSE 'SUSPENDED' END;
  new_restriction:=jsonb_build_object('source','ADMIN','reason',reason,'reference_id',operation::text,'restricted_at',clock_timestamp());
  IF action='SUSPEND' THEN
   until_at:=(p_body->>'suspended_until')::timestamptz;
   IF until_at IS NULL OR until_at<=clock_timestamp() OR until_at>clock_timestamp()+interval '366 days' THEN RAISE EXCEPTION 'VALIDATION_FAILED'; END IF;
   new_restriction:=new_restriction||jsonb_build_object('suspended_until',until_at);
  END IF;
 ELSIF action IN('RESUME','UNBAN') THEN
  IF (action='RESUME' AND u.status<>'SUSPENDED') OR (action='UNBAN' AND u.status<>'BANNED') THEN RAISE EXCEPTION 'ADMIN_ACTION_UNAVAILABLE'; END IF;
  new_status:='ACTIVE'; new_restriction:=NULL;
 ELSIF action='SCHEDULE_DELETION' THEN
  IF u.status NOT IN('ACTIVE','SUSPENDED','BANNED','UNDERAGE_BLOCKED') THEN RAISE EXCEPTION 'ADMIN_ACTION_UNAVAILABLE'; END IF;
  INSERT INTO public.account_deletion_requests(user_id,origin,initiated_by,prior_status,prior_restriction)
   VALUES(p_account,'ADMIN',actor,u.status,u.restriction) RETURNING * INTO request;
  new_status:='DELETING';
 ELSIF action='CANCEL_DELETION' THEN
  IF u.status<>'DELETING' THEN RAISE EXCEPTION 'ADMIN_ACTION_UNAVAILABLE'; END IF;
  SELECT * INTO request FROM public.account_deletion_requests WHERE user_id=p_account AND origin='ADMIN'
   AND restored_at IS NULL AND completed_at IS NULL FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'ADMIN_ACTION_UNAVAILABLE'; END IF;
  new_status:=request.prior_status; new_restriction:=request.prior_restriction;
  IF new_status NOT IN('ACTIVE','SUSPENDED','BANNED','UNDERAGE_BLOCKED') THEN RAISE EXCEPTION 'ADMIN_ACTION_UNAVAILABLE'; END IF;
  IF new_status='SUSPENDED' AND new_restriction->>'source'='ADMIN' AND (new_restriction->>'suspended_until')::timestamptz<=clock_timestamp()
   THEN new_status:='ACTIVE'; new_restriction:=NULL; END IF;
  UPDATE public.account_deletion_requests SET restored_at=clock_timestamp(),cancellation_origin='ADMIN' WHERE id=request.id;
 END IF;
 IF action IN('SUSPEND','RESUME','BAN','UNBAN','FORCE_LOGOUT','SCHEDULE_DELETION','CANCEL_DELETION') THEN
  UPDATE public.sessions SET revoked_at=clock_timestamp(),revoked_reason='ADMIN_'||action WHERE user_id=p_account AND revoked_at IS NULL;
  GET DIAGNOSTICS revoked=ROW_COUNT;
  UPDATE public.refresh_tokens SET revoked_at=COALESCE(revoked_at,clock_timestamp()) WHERE session_id IN(SELECT id FROM public.sessions WHERE user_id=p_account);
  UPDATE public.account_step_ups SET consumed_at=COALESCE(consumed_at,clock_timestamp()) WHERE user_id=p_account;
  UPDATE public.payout_action_intents SET consumed_at=COALESCE(consumed_at,clock_timestamp()) WHERE account_id=p_account;
  UPDATE public.devices SET push_token=NULL,voip_token=NULL WHERE user_id=p_account;
 END IF;
 -- Resuming/unbanning never resurrects an old lease or session.
 UPDATE public.host_profiles SET online_until=NULL,online_device_id=NULL,background_until=NULL,background_unavailable_at=NULL,
  availability_session_id=NULL,presence_version=gen_random_uuid() WHERE user_id=p_account;
 UPDATE public.users SET status=new_status,restriction=new_restriction,
  deletion=CASE WHEN action='SCHEDULE_DELETION' THEN jsonb_build_object('requested_at',request.requested_at,'delete_at',request.delete_at,'origin','ADMIN')
   WHEN action='CANCEL_DELETION' THEN NULL ELSE deletion END,
  admin_revision=admin_revision+1 WHERE id=p_account RETURNING * INTO u;
 result:=jsonb_build_object('operation_id',operation,'request_key',request_key,'account_id',p_account,'action',action,
  'status',u.status,'revision',u.admin_revision::text,'completed_at',clock_timestamp(),'revoked_sessions',revoked,
  'call_termination_pending',EXISTS(SELECT 1 FROM public.call_sessions WHERE p_account IN(caller_id,host_id) AND state<>'ENDED'));
 INSERT INTO public.admin_user_operations(id,request_key,actor_id,session_id,account_id,action,fingerprint,receipt)
 VALUES(operation,request_key,actor,p_session,p_account,action,p_body::text,result);
 INSERT INTO public.admin_user_events(account_id,actor_id,operation_id,action,reason_code,private_note,before_status,after_status)
 VALUES(p_account,actor,operation,action,reason,note,old_status,u.status);
 RETURN result;
END $$;
REVOKE ALL ON FUNCTION admin_users_action(uuid,text,uuid,jsonb) FROM PUBLIC,dilki_app;

CREATE FUNCTION admin_users_read(p_session uuid,p_hash text,p_resource text,p_query jsonb) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public AS $$
DECLARE actor uuid; target uuid:=(p_query->>'account_id')::uuid; u public.users%ROWTYPE;
 items jsonb; request public.account_deletion_requests%ROWTYPE; actions text[]:='{}'; actor_row public.admins%ROWTYPE;
 result jsonb; page_limit integer:=COALESCE((p_query->>'limit')::integer,25); q text:=COALESCE(p_query->>'query','');
 after_time timestamptz:=(p_query->>'after_time')::timestamptz; after_id uuid:=(p_query->>'after_id')::uuid;
BEGIN
 actor:=public.authorize_admin_users(p_session,p_hash,CASE WHEN p_resource='financial' THEN 'finance' ELSE 'read' END);
 IF page_limit<1 OR page_limit>50 OR length(q)>80 THEN RAISE EXCEPTION 'VALIDATION_FAILED'; END IF;
 IF p_resource IN('list','lookup') THEN
  IF p_resource='lookup' AND (p_query->>'phone' IS NULL OR (p_query->>'phone')!~'^\+91[6-9][0-9]{9}$') THEN RAISE EXCEPTION 'VALIDATION_FAILED'; END IF;
  SELECT COALESCE(jsonb_agg(page_row.data ORDER BY page_row.created_at DESC,page_row.id DESC),'[]'::jsonb) INTO items FROM (
   SELECT public.admin_user_summary(x) data,x.created_at,x.id FROM public.users x
   WHERE (p_resource<>'lookup' OR x.phone_e164=p_query->>'phone')
    AND (q='' OR x.id::text=lower(q) OR x.public_id=q OR position(lower(q) IN lower(COALESCE(x.nickname,'')))>0)
    AND (p_query->>'role' IS NULL OR x.role=p_query->>'role') AND (p_query->>'status' IS NULL OR x.status=p_query->>'status')
    AND (p_query->>'from' IS NULL OR x.created_at>=(p_query->>'from')::timestamptz)
    AND (p_query->>'to' IS NULL OR x.created_at<(p_query->>'to')::timestamptz)
    AND (after_time IS NULL OR (x.created_at,x.id)<(after_time,after_id)) ORDER BY x.created_at DESC,x.id DESC LIMIT page_limit+1
  ) page_row;
  INSERT INTO public.admin_user_events(actor_id,action) VALUES(actor,CASE WHEN p_resource='lookup' THEN 'PHONE_LOOKUP' ELSE 'USER_SEARCH' END);
  RETURN jsonb_build_object('items',items,'server_time',clock_timestamp());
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
    'restriction',CASE WHEN u.restriction IS NULL THEN NULL ELSE jsonb_build_object('reason',u.restriction->>'reason','reference_id',u.restriction->>'reference_id',
     'restricted_at',u.restriction->>'restricted_at','suspended_until',u.restriction->>'suspended_until') END),
   'deletion',CASE WHEN request.id IS NULL THEN NULL ELSE jsonb_build_object('id',request.id,'origin',request.origin,'delete_at',request.delete_at,
    'blocked_reason',request.blocked_reason,'completed_at',request.completed_at,'restored_at',request.restored_at,'can_cancel',u.status='DELETING' AND request.origin='ADMIN' AND request.restored_at IS NULL AND request.completed_at IS NULL AND actor_row.users_delete) END,
   'active_calls',(SELECT count(*)::int FROM public.call_sessions WHERE target IN(caller_id,host_id) AND state<>'ENDED'),
   'active_sessions',(SELECT count(*)::int FROM public.sessions WHERE user_id=target AND revoked_at IS NULL AND expires_at>clock_timestamp()),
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
  RETURN jsonb_build_object('accounts',items,'pending_withdrawals',(SELECT count(*)::int FROM public.host_withdrawals WHERE account_id=target AND realm='TEST' AND funds_status='RESERVED'),'server_time',clock_timestamp());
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

-- The HTTP warning boundary preserves the existing ended-call, participant and warning-only policy.
CREATE FUNCTION admin_users_warning(p_session uuid,p_hash text,p_account uuid,p_body jsonb) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public AS $$
<<user_warning>>
DECLARE actor uuid; u public.users%ROWTYPE; prior public.admin_user_operations%ROWTYPE; w public.account_strikes%ROWTYPE;
 operation uuid:=gen_random_uuid(); request_key uuid:=(p_body->>'request_key')::uuid; note text:=btrim(p_body->>'private_note');
 action text:=p_body->>'action'; call_record record; expires timestamptz; result jsonb;
BEGIN
 actor:=public.authorize_admin_users(p_session,p_hash,'manage');
 IF request_key IS NULL OR note IS NULL OR length(note) NOT BETWEEN 1 AND 500 OR action IS NULL
  OR action NOT IN('ISSUE_WARNING','REVERSE_WARNING') THEN RAISE EXCEPTION 'VALIDATION_FAILED'; END IF;
 SELECT * INTO u FROM public.users WHERE id=p_account FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'ADMIN_USER_NOT_FOUND'; END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended('admin-user:'||actor::text||':'||request_key::text,0));
 SELECT * INTO prior FROM public.admin_user_operations WHERE actor_id=actor AND admin_user_operations.request_key=user_warning.request_key;
 IF FOUND THEN
  IF prior.account_id<>p_account OR prior.fingerprint<>p_body::text THEN RAISE EXCEPTION 'ADMIN_OPERATION_CONFLICT'; END IF;
  RETURN prior.receipt;
 END IF;
 IF (p_body->>'expected_revision') IS NULL OR (p_body->>'expected_revision')::bigint<>u.admin_revision THEN RAISE EXCEPTION 'ADMIN_USER_CONFLICT'; END IF;
 IF u.status IN('DELETING','DELETED') THEN RAISE EXCEPTION 'ADMIN_ACTION_UNAVAILABLE'; END IF;
 IF action='ISSUE_WARNING' THEN
  IF p_body->>'violation' IS NULL OR p_body->>'violation' NOT IN('INAPPROPRIATE_CONTENT','HARASSMENT','FRAUD','IMPERSONATION') THEN RAISE EXCEPTION 'VALIDATION_FAILED'; END IF;
  expires:=(p_body->>'expires_at')::timestamptz;
  IF expires IS NULL OR expires<=clock_timestamp() OR expires>clock_timestamp()+interval '366 days' THEN RAISE EXCEPTION 'VALIDATION_FAILED'; END IF;
  SELECT state,caller_id,host_id INTO call_record FROM public.call_sessions WHERE id=(p_body->>'call_id')::uuid;
  IF NOT FOUND OR p_account NOT IN(call_record.caller_id,call_record.host_id) THEN RAISE EXCEPTION 'CALL_NOT_FOUND'; END IF;
  IF call_record.state<>'ENDED' THEN RAISE EXCEPTION 'CALL_NOT_ENDED'; END IF;
  INSERT INTO public.account_strikes(account_id,call_id,operation_id,violation,expires_at,issuer)
   VALUES(p_account,(p_body->>'call_id')::uuid,operation,p_body->>'violation',expires,actor::text) RETURNING * INTO w;
  INSERT INTO public.safety_action_events(strike_id,actor,action,reason) VALUES(w.id,actor::text,'ISSUED',note);
  INSERT INTO public.system_notices(account_id,event_key,kind,template) VALUES(p_account,'strike:'||w.id::text||':ISSUED','SAFETY','SAFETY_WARNING') ON CONFLICT DO NOTHING;
 ELSE
  SELECT * INTO w FROM public.account_strikes WHERE id=(p_body->>'warning_id')::uuid AND account_id=p_account FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'STRIKE_NOT_FOUND'; END IF;
  IF w.reversed_at IS NOT NULL THEN RAISE EXCEPTION 'ADMIN_ACTION_UNAVAILABLE'; END IF;
  UPDATE public.account_strikes SET reversed_at=clock_timestamp() WHERE id=w.id;
  INSERT INTO public.safety_action_events(strike_id,actor,action,reason) VALUES(w.id,actor::text,'REVERSED',note);
  INSERT INTO public.system_notices(account_id,event_key,kind,template) VALUES(p_account,'strike:'||w.id::text||':REVERSED','SAFETY','SAFETY_REVERSED') ON CONFLICT DO NOTHING;
 END IF;
 UPDATE public.users SET admin_revision=admin_revision+1,strike_pending=EXISTS(SELECT 1 FROM public.account_strikes
  WHERE account_id=p_account AND acknowledged_at IS NULL AND reversed_at IS NULL AND expires_at>clock_timestamp()) WHERE id=p_account RETURNING * INTO u;
 result:=jsonb_build_object('operation_id',operation,'request_key',request_key,'account_id',p_account,'action',action,
  'status',u.status,'revision',u.admin_revision::text,'completed_at',clock_timestamp(),'revoked_sessions',0,'call_termination_pending',false,'warning_id',w.id);
 INSERT INTO public.admin_user_operations(id,request_key,actor_id,session_id,account_id,action,fingerprint,receipt)
  VALUES(operation,request_key,actor,p_session,p_account,action,p_body::text,result);
 INSERT INTO public.admin_user_events(account_id,actor_id,operation_id,action,reason_code,private_note,before_status,after_status)
  VALUES(p_account,actor,operation,action,w.violation,note,u.status,u.status);
 RETURN result;
END $$;
REVOKE ALL ON FUNCTION admin_users_warning(uuid,text,uuid,jsonb) FROM PUBLIC,dilki_app;
DO $grants$ DECLARE reviewer record; BEGIN
 FOR reviewer IN SELECT rolname FROM pg_roles WHERE rolname~'^dilki_admin(_[a-z0-9_]+)?$' LOOP
  EXECUTE format('GRANT EXECUTE ON FUNCTION public.admin_users_read(uuid,text,text,jsonb),public.admin_users_action(uuid,text,uuid,jsonb),public.admin_users_warning(uuid,text,uuid,jsonb) TO %I',reviewer.rolname);
 END LOOP;
END $grants$;
