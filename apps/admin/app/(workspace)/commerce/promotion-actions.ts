'use server';
import {adminApi} from '@/lib/api';
import {revalidatePath} from 'next/cache';
import {redirect,unstable_rethrow} from 'next/navigation';
export async function publishPromotion(form:FormData):Promise<void>{
 const n=(key:string)=>Number(form.get(key));
 const rawEnd=String(form.get('ends_at')??'').trim();
 if(rawEnd&&(!Number.isFinite(Date.parse(rawEnd))||!/(Z|[+-]\d{2}:\d{2})$/i.test(rawEnd)))redirect('/commerce?error=promotion');
 const endsAt=rawEnd?new Date(rawEnd).toISOString():null;
 const payload={previous_version:String(form.get('previous_version')),reason:String(form.get('reason')??''),percent:n('percent'),
 segments:String(form.get('segments')??'').split(',').map(v=>v.trim()).filter(Boolean).map(Number),
 min_paise:n('min_paise'),max_discount_paise:n('max_discount_paise'),daily_budget_paise:n('daily_budget_paise'),ttl_hours:n('ttl_hours'),
 bundle_codes:String(form.get('bundle_codes')??'').split(',').map(v=>v.trim()).filter(Boolean),ends_at:endsAt};
 try{await adminApi('/commerce/promotions/publish',payload);}catch(error){unstable_rethrow(error);redirect('/commerce?error=promotion');}
 revalidatePath('/commerce');redirect('/commerce?published=promotion');
}
export async function pausePromotion(form:FormData):Promise<void>{
 const id=String(form.get('id'));if(!/^[a-f0-9-]{36}$/i.test(id))throw new Error('Invalid campaign');
 try{await adminApi(`/commerce/promotions/${id}/pause`,{paused:form.get('paused')==='true',reason:String(form.get('reason')??'')});}catch(error){unstable_rethrow(error);redirect('/commerce?error=promotion');}
 revalidatePath('/commerce');redirect('/commerce?published=promotion');
}
