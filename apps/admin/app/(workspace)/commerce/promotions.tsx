import {unstable_rethrow} from 'next/navigation';
import {adminApi} from '@/lib/api';
import {publishPromotion,pausePromotion} from './promotion-actions';
interface Campaign{id:string;kind:string;version:number;percent:number;segments:number[];min_paise:string;max_discount_paise:string;daily_budget_paise:string;ttl_hours:number;bundle_codes:string[];ends_at:string|null;paused:boolean;}
interface Promotions{campaigns:Campaign[];can_publish:boolean;grants:{id:string;user_id:string;kind:string;percent:number;expires_at:string;bound_order_id:string|null;redeemed_at:string|null;used_discount_paise:string|null}[];}
export async function PromotionsPanel(){
 let data:Promotions;try{data=await adminApi<Promotions>('/commerce/promotions');}catch(error){unstable_rethrow(error);return <section className="card" style={{padding:24}}><h3>Recharge promotions</h3><p>Promotion administration is unavailable.</p></section>;}
 return <section><h3>Recharge promotions</h3><p>Development defaults · Client confirmation pending. Free spins grant a discount, not a wallet credit. Each displayed segment is equally likely.</p>
 {data.campaigns.map(c=><article className="card" key={c.id} style={{padding:24,marginBottom:16}}>
  <h4>{c.kind==='SPIN'?'Daily lucky spin':'First recharge welcome'} · Version {c.version} · {c.paused?'Paused':'Active'}</h4>
  <form action={publishPromotion}><input type="hidden" name="previous_version" value={c.id}/><fieldset disabled={!data.can_publish}><legend>Publish future terms</legend>
  <div style={{display:'grid',gridTemplateColumns:'repeat(auto-fit,minmax(220px,1fr))',gap:12}}>
  <label>Welcome discount (%)<input name="percent" type="number" min={1} max={99} defaultValue={c.percent} required/></label>
  <label>Spin segments (comma-separated %)<input name="segments" defaultValue={c.segments.join(',')} /></label>
  <label>Minimum recharge (paise)<input name="min_paise" type="number" min={100} max={5000000} defaultValue={c.min_paise} required/></label>
  <label>Maximum discount (paise)<input name="max_discount_paise" type="number" min={1} max={500000} defaultValue={c.max_discount_paise} required/></label>
  <label>Daily commitment budget (paise)<input name="daily_budget_paise" type="number" min={1} max={50000000} defaultValue={c.daily_budget_paise} required/></label>
  <label>Reward validity (hours)<input name="ttl_hours" type="number" min={1} max={168} defaultValue={c.ttl_hours} required/></label>
  <label>Allowed bundle codes<input name="bundle_codes" defaultValue={c.bundle_codes.join(',')} required/></label>
  <label>Campaign end (ISO 8601, optional)<input name="ends_at" type="text" defaultValue={c.ends_at??''}/></label>
  </div><label>Audit reason<input name="reason" required maxLength={300}/></label><button type="submit">Publish promotion version</button>
  </fieldset></form>
  <form action={pausePromotion}><input type="hidden" name="id" value={c.id}/><input type="hidden" name="paused" value={String(!c.paused)}/><fieldset disabled={!data.can_publish}><legend>{c.paused?'Resume':'Pause'} new promotion checkouts</legend><label>Audit reason<input name="reason" required maxLength={300}/></label><button type="submit">{c.paused?'Resume':'Pause'} campaign</button></fieldset></form>
 </article>)}
 <div className="card" style={{padding:24,overflowX:'auto'}}><h4>Recent rewards</h4><table><thead><tr><th>User</th><th>Source</th><th>Reward</th><th>Status</th><th>Expiry</th></tr></thead><tbody>{data.grants.map(g=><tr key={g.id}><td>{g.user_id}</td><td>{g.kind}</td><td>{g.percent}%</td><td>{g.redeemed_at?'Redeemed':g.bound_order_id?'Bound to recoverable checkout':'Available'}</td><td>{g.expires_at}</td></tr>)}</tbody></table></div>
 </section>;
}
