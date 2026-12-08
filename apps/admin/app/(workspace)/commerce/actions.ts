"use server";
import {adminApi} from '@/lib/api';
import {revalidatePath} from 'next/cache';
import {redirect,unstable_rethrow} from 'next/navigation';
export async function publishPricing(form:FormData):Promise<void>{
 const numeric=(key:string)=>Number(form.get(key));
 const codes=form.getAll('bundle_code').map(String);
 if(codes.length<1||codes.length>30)throw new Error('Invalid package list');
 const payload={previous_version:String(form.get('previous_version')),reason:String(form.get('reason')??''),
  voice_subunits_per_minute:numeric('voice_subunits_per_minute'),video_subunits_per_minute:numeric('video_subunits_per_minute'),
  voice_host_paise_per_minute:numeric('voice_host_paise_per_minute'),video_host_paise_per_minute:numeric('video_host_paise_per_minute'),
  message_subunits:numeric('message_subunits'),message_host_paise:numeric('message_host_paise'),free_messages:numeric('free_messages'),
  ...(form.has('messages_per_block')?{messages_per_block:numeric('messages_per_block')}:{}),
  bundles:codes.map(code=>({code,name:String(form.get(`${code}_name`)),amount_paise:numeric(`${code}_amount`),credited_subunits:numeric(`${code}_credit`)}))};
 try{await adminApi('/commerce/publish',payload);}catch(error){unstable_rethrow(error);redirect('/commerce?error=1');}
 revalidatePath('/commerce');redirect('/commerce?published=1');
}
