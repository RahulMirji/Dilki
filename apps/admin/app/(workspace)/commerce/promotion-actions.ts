'use server';
import {adminApi} from '@/lib/api';
import {revalidatePath} from 'next/cache';
import {redirect} from 'next/navigation';
export async function publishPromotion(form:FormData):Promise<void>{
 const n=(key:string)=>Number(form.get(key));
 const payload={previous_version:String(form.get('previous_version')),reason:String(form.get('reason')??''),percent:n('percent'),
 segments:String(form.get('segments')??'').split(',').map(v=>v.trim()).filter(Boolean).map(Number),
 min_paise:n('min_paise'),max_discount_paise:n('max_discount_paise'),daily_budget_paise:n('daily_budget_paise'),ttl_hours:n('ttl_hours'),
 bundle_codes:String(form.get('bundle_codes')??'').split(',').map(v=>v.trim()).filter(Boolean),ends_at:form.get('ends_at')?new Date(String(form.get('ends_at'))).toISOString():null};
 try{await adminApi('/commerce/promotions/publish',payload);}catch{redirect('/commerce?error=promotion');}
 revalidatePath('/commerce');redirect('/commerce?published=promotion');
}
export async function pausePromotion(form:FormData):Promise<void>{
 const id=String(form.get('id'));if(!/^[a-f0-9-]{36}$/i.test(id))throw new Error('Invalid campaign');
 try{await adminApi(`/commerce/promotions/${id}/pause`,{paused:form.get('paused')==='true',reason:String(form.get('reason')??'')});}catch{redirect('/commerce?error=promotion');}
 revalidatePath('/commerce');redirect('/commerce?published=promotion');
}
