import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { SUPABASE_URL, SUPABASE_ANON_KEY, isSupabaseConfigured } from "../admin/assets/supabase-config.js";
const $=id=>document.getElementById(id);
const sections=["home","register","quiz","result"];
const names={ramakrishna:"श्रीरामकृष्ण देव",vivekananda:"स्वामी विवेकानन्द",saradadevi:"श्री माँ सारदा देवी"};
let supabase,category="",questions=[],studentName="";
function screen(name){sections.forEach(id=>$(id).hidden=id!==name);window.scrollTo({top:0,behavior:"smooth"});}
if(!isSupabaseConfigured){$("load-message").textContent="परीक्षा सेवा अभी कॉन्फ़िगर नहीं हुई है। कृपया व्यवस्थापक से संपर्क करें।";document.querySelectorAll("[data-category]").forEach(b=>b.disabled=true);}
else{
 supabase=createClient(SUPABASE_URL,SUPABASE_ANON_KEY);
 document.querySelectorAll("[data-category]").forEach(b=>b.addEventListener("click",async()=>{
  category=b.dataset.category;$("load-message").textContent="प्रश्न लोड हो रहे हैं…";document.querySelectorAll("[data-category]").forEach(x=>x.disabled=true);
  const {data,error}=await supabase.rpc("get_active_questions",{p_category:category});
  document.querySelectorAll("[data-category]").forEach(x=>x.disabled=false);
  if(error){$("load-message").textContent="प्रश्न लोड नहीं हो सके: "+error.message;return;}
  if(!data?.length){$("load-message").textContent="इस विषय के लिए अभी प्रश्न उपलब्ध नहीं हैं। कृपया बाद में प्रयास करें।";return;}
  questions=data;$("register-title").textContent="परीक्षार्थी पंजीकरण — "+names[category];$("register-message").textContent="";$("student-name").value="";screen("register");
 }));
}
$("back-home").addEventListener("click",()=>screen("home"));
$("start-exam").addEventListener("click",()=>{
 studentName=$("student-name").value.trim();
 if(studentName.length<2){$("register-message").textContent="कृपया विद्यार्थी का पूरा नाम दर्ज करें।";return;}
 $("quiz-title").textContent=names[category];$("candidate").textContent="परीक्षार्थी: "+studentName;
 $("progress").textContent=questions.length+" प्रश्न";
 $("questions").innerHTML=questions.map((q,i)=>'<article class="question"><h3>'+(i+1)+'. '+escapeHtml(q.question_text)+'</h3>'+["A","B","C","D"].map(k=>'<label class="option"><input type="radio" name="q_'+q.id+'" value="'+k+'"><span><strong>'+k+'.</strong> '+escapeHtml(q.options[k])+'</span></label>').join("")+'</article>').join("");
 $("submit-message").textContent="";screen("quiz");
});
function escapeHtml(v){return String(v).replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));}
$("submit-exam").addEventListener("click",async()=>{
 const answers={};questions.forEach(q=>{const selected=document.querySelector('input[name="q_'+q.id+'"]:checked');if(selected)answers[q.id]=selected.value;});
 const answered=Object.keys(answers).length;
 if(answered<questions.length&&!confirm("आपने "+questions.length+" में से केवल "+answered+" प्रश्नों के उत्तर दिए हैं। क्या आप परीक्षा जमा करना चाहते हैं?"))return;
 const button=$("submit-exam");button.disabled=true;button.textContent="परिणाम तैयार हो रहा है…";$("submit-message").textContent="";
 const {data,error}=await supabase.rpc("submit_exam_result",{p_student_name:studentName,p_category:category,p_answers:answers});
 button.disabled=false;button.textContent="उत्तर जमा करें";
 if(error){$("submit-message").textContent="परिणाम जमा नहीं हो सका: "+error.message;return;}
 $("result-candidate").textContent=studentName+" · "+names[category];
 $("score-correct").textContent=data.correct_answers;$("score-wrong").textContent=data.wrong_answers;$("score-percent").textContent=Number(data.percentage).toFixed(1)+"%";
 $("review").innerHTML=(data.review||[]).map((r,i)=>{const chosen=r.selected_option? r.selected_option+". "+r.options[r.selected_option]:"अनुत्तरित";const correct=r.correct_option+". "+r.options[r.correct_option];return '<article class="review '+(r.is_correct?"correct":"wrong")+'"><strong>'+(i+1)+'. '+escapeHtml(r.question_text)+'</strong><p>आपका उत्तर: '+escapeHtml(chosen)+'</p>'+(!r.is_correct?'<p><strong>सही उत्तर: '+escapeHtml(correct)+'</strong></p>':'<p>✓ सही उत्तर</p>')+'</article>';}).join("");
 screen("result");
});
$("restart").addEventListener("click",()=>{category="";questions=[];studentName="";$("load-message").textContent="परीक्षा आरम्भ करने के लिए विषय चुनें।";screen("home");});
