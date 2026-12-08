import {unstable_rethrow} from 'next/navigation';
import {adminApi,AdminApiError} from '@/lib/api';
import {publishPricing} from './actions';
import {PromotionsPanel} from './promotions';
interface Commerce {
 pricing:{id:string;version:number;subunits_per_diamond:string;billing_policy:string;messages_per_block:number;[key:string]:string|number};
 bundles:{code:string;name:string;amount_paise:string;credited_subunits:string}[];
 orders:{id:string;user_id:string;bundle_name:string;amount_paise:string;state:string;review_reason?:string|null;created_at:string}[];
 can_publish:boolean;
 max_package_subunits:number;
}
export default async function CommercePage({searchParams}:{searchParams:Promise<{error?:string;published?:string}>}){
 const search=await searchParams;
 let data:Commerce;
 try{data=await adminApi<Commerce>('/commerce');}catch(error){
  unstable_rethrow(error);
  return <section className="card" style={{padding:24}}><h2>Wallet payments</h2><p>{error instanceof AdminApiError&&error.status===403?'This account does not have commercial access.':'Payment administration is unavailable. Try again after the service recovers.'}</p></section>;
 }
 const wholeDiamondPolicy=data.pricing.billing_policy==='WHOLE_DIAMOND_SECONDS';
 const chatUnit=wholeDiamondPolicy?'block':'message';
 const labels=[['voice_subunits_per_minute','Voice customer charge per minute (diamond subunits)'],['video_subunits_per_minute','Video customer charge per minute (diamond subunits)'],
 ['voice_host_paise_per_minute','Host voice earnings per minute (paise)'],['video_host_paise_per_minute','Host video earnings per minute (paise)'],
 ['message_subunits',`Paid chat customer charge per ${chatUnit} (diamond subunits)`],['message_host_paise',`Host paid-chat earnings per ${chatUnit} (paise)`],['free_messages','Free messages per user per day']];
 return <section className="overview-queue"><h2>Wallet payments</h2>
  <p>Development prices · Version {data.pricing.version} · Client meeting pending</p>
  <p>One diamond contains {Number(data.pricing.subunits_per_diamond)} accounting subunits. Recharge packages set the purchase price independently. Host earnings use INR paise. Changes apply to new usage and purchases.</p>
  {search.error&&<p role="alert">{search.error==='promotion'?'Promotion was not saved. Check the campaign version, terms and end date.':'Pricing was not published. Check your access, the current version and exact rate units.'}</p>}
  {search.published&&<p role="status">{search.published==='promotion'?'Promotion changes were saved.':'A new pricing version was published.'}</p>}
  <form action={publishPricing} className="card" style={{padding:24,overflowX:'auto'}}>
   <input type="hidden" name="previous_version" value={data.pricing.id}/>
   <fieldset disabled={!data.can_publish}><legend>Usage rates</legend>
    <div style={{display:'grid',gridTemplateColumns:'repeat(auto-fit,minmax(240px,1fr))',gap:16}}>
    {labels.map(([key,label])=><label key={key}>{label}<input name={key} type="number" min={0} max={600000} step={1} required defaultValue={String(data.pricing[key])}/></label>)}
    {wholeDiamondPolicy&&<label>Delivered messages per paid block<input name="messages_per_block" type="number" min={1} max={100} step={1} required defaultValue={Number(data.pricing.messages_per_block??1)}/></label>}
    </div>
    <h3>Recharge packages</h3>
    <table><thead><tr><th>Name</th><th>Customer price (paise)</th><th>Credited subunits</th></tr></thead><tbody>
    {data.bundles.map(b=><tr key={b.code}><td><input type="hidden" name="bundle_code" value={b.code}/><input name={`${b.code}_name`} defaultValue={b.name} required maxLength={80}/></td>
     <td><input type="number" name={`${b.code}_amount`} defaultValue={b.amount_paise} min={100} max={5000000} required/></td>
     <td><input type="number" name={`${b.code}_credit`} defaultValue={b.credited_subunits} min={1} max={data.max_package_subunits} required/></td></tr>)}
    </tbody></table>
    <p>{wholeDiamondPolicy?'Calls charge connected seconds, rounded cumulatively up to whole diamonds. Chat charges after a block is delivered. Legacy funds retain their original rates.':'Customer minute rates use whole diamonds. The legacy call policy also requires exact subunit seconds. Host earnings accumulate exact minute-rate fractions before posting whole paise. Package discounts change the margin.'}</p>
    <label>Reason for this version<input name="reason" required minLength={1} maxLength={300}/></label>
    <button type="submit">Publish new development pricing</button>
   </fieldset>
  </form>
  <PromotionsPanel/>
  <h3>Recent test purchases</h3><div className="card" style={{padding:24,overflowX:'auto'}}><table>
   <thead><tr><th>Order</th><th>User</th><th>Package</th><th>Paid amount</th><th>Status</th></tr></thead>
   <tbody>{data.orders.map(o=><tr key={o.id}><td>{o.id}</td><td>{o.user_id}</td><td>{o.bundle_name}</td><td>₹{(Number(o.amount_paise)/100).toFixed(2)}</td><td>{o.state}{o.review_reason&&<small style={{display:"block"}}>{o.review_reason.replaceAll("_"," ").toLowerCase()}</small>}</td></tr>)}</tbody>
  </table>{data.orders.length===0&&<p>No test purchases yet.</p>}</div>
 </section>;
}
