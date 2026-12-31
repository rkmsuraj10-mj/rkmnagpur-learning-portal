import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { SUPABASE_URL, SUPABASE_ANON_KEY, isSupabaseConfigured } from "./supabase-config.js";
const message=document.getElementById("login-message"), form=document.getElementById("login-form");
if(!isSupabaseConfigured){message.textContent="Setup required: add your Supabase Project URL and anon/publishable key in admin/assets/supabase-config.js.";message.className="message error";form.querySelector("button").disabled=true;}
else{
 const supabase=createClient(SUPABASE_URL,SUPABASE_ANON_KEY);
 const {data:{session}}=await supabase.auth.getSession(); if(session) location.replace("index.html");
 form.addEventListener("submit",async event=>{
  event.preventDefault();const button=form.querySelector("button");button.disabled=true;button.textContent="Signing in…";message.textContent="";
  const {error}=await supabase.auth.signInWithPassword({email:document.getElementById("email").value.trim(),password:document.getElementById("password").value});
  if(error){message.textContent=error.message;message.className="message error";button.disabled=false;button.textContent="Sign in securely";return;}
  location.replace("index.html");
 });
}