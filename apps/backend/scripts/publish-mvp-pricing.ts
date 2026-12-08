import {config} from "dotenv";
import {Pool} from "pg";
import {randomUUID} from "node:crypto";
import {resolve} from "node:path";
import {backendRoot} from "../src/platform/config/environment.js";
import {MVP_PRICING,hasValidPackageValue} from "../src/modules/wallet/domain/mvp-pricing.js";

config({path:resolve(backendRoot,".env"),quiet:true});
if(!["local","test"].includes(process.env.APP_ENV??""))throw new Error("MVP pricing publication requires local/test");
const pool=new Pool({connectionString:process.env.MIGRATE_DATABASE_URL});
const client=await pool.connect();
try {
  await client.query("BEGIN");
  await client.query("SELECT pg_advisory_xact_lock(hashtextextended('wallet:pricing-publication',0))");
  const p=(await client.query("SELECT * FROM wallet_pricing_versions WHERE active FOR UPDATE")).rows[0];
  const existing=(await client.query("SELECT target_id FROM commercial_audit_events WHERE action='MVP_PRICING_PUBLISHED' ORDER BY created_at LIMIT 1")).rows[0];
  if(existing) {
    await client.query("ROLLBACK");
    console.log("MVP pricing was already published; no changes made.");
  } else {
    if(Number(p.subunits_per_diamond)!==MVP_PRICING.subunits_per_diamond)throw new Error("Explicit denomination migration required");
    if((await client.query("SELECT 1 FROM call_sessions WHERE billing_mode='PAID_TEST' AND state<>'ENDED' LIMIT 1")).rowCount)
      throw new Error("Drain active paid calls before publishing MVP pricing");
    const bundles=MVP_PRICING.packages.map(b=>({...b,credited_subunits:b.diamonds*MVP_PRICING.subunits_per_diamond}));
    if(!hasValidPackageValue(bundles,MVP_PRICING.subunits_per_diamond))throw new Error("Invalid MVP package value");
    const id=randomUUID();
    const nextVersion=Number((await client.query("SELECT COALESCE(max(version),0)+1 AS version FROM wallet_pricing_versions")).rows[0].version);
    await client.query("UPDATE wallet_pricing_versions SET active=false WHERE id=$1",[p.id]);
    await client.query(`INSERT INTO wallet_pricing_versions(id,version,subunits_per_diamond,voice_subunits_per_minute,video_subunits_per_minute,
      voice_host_paise_per_minute,video_host_paise_per_minute,message_subunits,message_host_paise,free_messages,introductions,active,billing_policy,messages_per_block)
      VALUES($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,true,'WHOLE_DIAMOND_SECONDS',$12)`,
      [id,nextVersion,MVP_PRICING.subunits_per_diamond,MVP_PRICING.voice_diamonds_per_minute*MVP_PRICING.subunits_per_diamond,
        MVP_PRICING.video_diamonds_per_minute*MVP_PRICING.subunits_per_diamond,MVP_PRICING.voice_host_paise_per_minute,
        MVP_PRICING.video_host_paise_per_minute,MVP_PRICING.chat_diamonds_per_block*MVP_PRICING.subunits_per_diamond,
        MVP_PRICING.chat_host_paise_per_block,MVP_PRICING.free_messages,p.introductions,MVP_PRICING.chat_messages_per_block]);
    for(const [index,b] of bundles.entries())await client.query(`INSERT INTO wallet_bundles(pricing_version_id,code,name,amount_paise,credited_subunits,sort_order)
      VALUES($1,$2,$3,$4,$5,$6)`,[id,b.code,b.name,b.amount_paise,b.credited_subunits,index]);
    await client.query(`INSERT INTO commercial_audit_events(action,target_id,reason,payload) VALUES('MVP_PRICING_PUBLISHED',$1,$2,$3)`,
      [id,"Owner-selected working MVP pricing; legacy funds retain their prior rates",JSON.stringify({previous_version:p.id,ultimate_paise:427500})]);
    await client.query("COMMIT");
    console.log("Published working MVP pricing for new recharges. Legacy funds and historical operations remain unchanged.");
  }
} catch(error) {await client.query("ROLLBACK");throw error;}
finally{client.release();await pool.end();}
