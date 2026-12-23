(() => {
  const $ = (s, root=document) => root.querySelector(s);
  const $$ = (s, root=document) => [...root.querySelectorAll(s)];
  const storageKey = "homely.demo.v1";
  const initial = {
    tasks: [
      {id:1,title:"Put a load of laundry on",due:"Today",done:false},
      {id:2,title:"Take out kitchen recycling",due:"Today",done:false},
      {id:3,title:"Wipe down kitchen counters",due:"Tomorrow",done:false},
      {id:4,title:"Water the plants",due:"Tomorrow",done:true},
      {id:5,title:"Change bed sheets",due:"This weekend",done:false}
    ],
    groceries: ["Milk","Eggs","Bread","Paper towels","Dish soap","Bananas","Coffee","Laundry detergent","Rice","Olive oil","Chicken","Trash bags"],
    reminders: []
  };
  let state;
  try { state = {...initial, ...JSON.parse(localStorage.getItem(storageKey) || "{}")}; }
  catch { state = structuredClone(initial); }
  const save = () => localStorage.setItem(storageKey, JSON.stringify(state));
  const pageNames = {overview:"Overview",calendar:"Calendar",reminders:"Reminders",payments:"Payments",groceries:"Groceries",orders:"Orders & returns",mail:"Mail",maintenance:"Maintenance",laundry:"Laundry",tasks:"Responsibilities",organization:"Organization",settings:"Settings"};
  const pageContent = $("#page-content");
  let toastTimer;
  function toast(message){const el=$("#toast");el.textContent=message;el.classList.add("show");clearTimeout(toastTimer);toastTimer=setTimeout(()=>el.classList.remove("show"),2400);}
  function renderTasks(){
    const list=$("#task-list"); if(!list)return;
    list.innerHTML=state.tasks.slice(0,5).map(t=>`<div class="task-item ${t.done?"done":""}"><input class="task-check" type="checkbox" data-task="${t.id}" ${t.done?"checked":""} aria-label="Complete ${escapeHtml(t.title)}"><div class="task-info"><b>${escapeHtml(t.title)}</b><small>Household task</small></div><span class="task-due">${escapeHtml(t.due)}</span></div>`).join("");
    $("#task-total").textContent=state.tasks.filter(t=>!t.done).length+" tasks";
    $$(".task-check",list).forEach(input=>input.addEventListener("change",()=>{const task=state.tasks.find(t=>t.id===Number(input.dataset.task));if(task){task.done=input.checked;save();renderTasks();toast(task.done?"Task completed":"Task reopened");}}));
  }
  function escapeHtml(value){return String(value).replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));}
  function renderAgenda(){
    const rows=[["23","DEC","Internet bill","Payment · Due tomorrow","Payment"],["24","DEC","Return headphones","Package return · 2 days left","Return"],["26","DEC","Grocery run","Shopping · Flexible","Personal"]];
    $("#agenda-list").innerHTML=rows.map(r=>`<div class="agenda-item"><div class="date-tile"><b>${r[0]}</b><small>${r[1]}</small></div><div class="agenda-info"><b>${r[2]}</b><small>${r[3]}</small></div><span class="agenda-tag">${r[4]}</span></div>`).join("");
  }
  function renderOverview(){
    pageContent.innerHTML=`<div class="welcome-row"><div><p class="eyebrow" id="today-label"></p><h1>Home, handled<span>.</span></h1><p class="subhead">Here's what's happening around your home.</p></div><button class="primary-btn" id="quick-add"><span>＋</span> Quick add</button></div>
    <div class="summary-grid"><article class="summary-card"><div class="summary-top"><span>Upcoming payments</span><span class="summary-icon purple">＄</span></div><strong>$842.50</strong><div class="summary-foot"><span class="dot purple-dot"></span> 3 due this week</div></article><article class="summary-card"><div class="summary-top"><span>Grocery list</span><span class="summary-icon green">▤</span></div><strong>${state.groceries.length} items</strong><div class="summary-foot"><span class="dot green-dot"></span> 4 essentials running low</div></article><article class="summary-card"><div class="summary-top"><span>Orders in transit</span><span class="summary-icon orange">□</span></div><strong>2 packages</strong><div class="summary-foot"><span class="dot orange-dot"></span> 1 return to send</div></article><article class="summary-card"><div class="summary-top"><span>Open tasks</span><span class="summary-icon blue">✓</span></div><strong id="task-total">5 tasks</strong><div class="summary-foot"><span class="dot blue-dot"></span> 2 need attention</div></article></div>
    <div class="dashboard-grid"><section class="panel agenda-panel"><div class="panel-heading"><div><h2>Coming up</h2><p>Your next few things to take care of</p></div><button class="text-btn" data-go="calendar">View calendar <span>→</span></button></div><div class="agenda-list" id="agenda-list"></div></section>
    <section class="panel reminders-panel"><div class="panel-heading"><div><h2>Needs attention</h2><p>A little nudge before you forget</p></div><span class="soft-pill">3 items</span></div><div class="attention-list"><div class="attention-item"><span class="attention-symbol red">!</span><div><b>Internet bill due soon</b><small>Due tomorrow · $79.99</small></div><button class="mini-arrow" data-go="payments">↗</button></div><div class="attention-item"><span class="attention-symbol orange">↩</span><div><b>Return window closing</b><small>Wireless headphones · 2 days left</small></div><button class="mini-arrow" data-go="orders">↗</button></div><div class="attention-item"><span class="attention-symbol green">⌄</span><div><b>Paper towels running low</b><small>Add to your next grocery run</small></div><button class="mini-arrow" data-go="groceries">↗</button></div></div><button class="outline-btn full-btn" data-go="reminders">See all reminders</button></section>
    <section class="panel tasks-panel"><div class="panel-heading"><div><h2>Household tasks</h2><p>Small things that keep everything running</p></div><button class="text-btn" data-go="tasks">See all <span>→</span></button></div><div class="task-list" id="task-list"></div></section>
    <section class="panel assistant-panel"><div class="assistant-glow">✳</div><div class="assistant-copy"><span class="eyebrow">YOUR HOME ASSISTANT</span><h2>A little help goes a long way.</h2><p>Ask Homely to organize your week, add a reminder, or help keep track of the little things.</p><button class="assistant-btn" id="assistant-open">Chat with Homely <span>→</span></button></div></section></div><footer class="footer"><span>Homely <span class="footer-dot">·</span> A calmer home starts here.</span><span>Made for the everyday.</span></footer>`;
    const now=new Date();$("#today-label").textContent=now.toLocaleDateString(undefined,{weekday:"long",month:"long",day:"numeric"}).toUpperCase();
    renderAgenda();renderTasks();$("#quick-add").addEventListener("click",openModal);$("#assistant-open").addEventListener("click",()=>toast("AI assistant connection will be added with the backend."));
    bindPageLinks();
  }
  const descriptions={
    calendar:["Your household calendar","Appointments, deliveries, bill dates and home plans will live here."],
    reminders:["Your reminders","Keep important dates and little follow-ups from slipping through the cracks."],
    payments:["Payments & bills","Track recurring bills, due dates, amounts and payment status in one place."],
    groceries:["Groceries & essentials","Keep a shared shopping list and track the things your home is running low on."],
    orders:["Orders & returns","Follow deliveries, keep receipts handy and stay ahead of return deadlines."],
    mail:["Mail","Keep track of letters, documents and anything that needs a reply."],
    maintenance:["Home maintenance","Plan repairs, seasonal upkeep and service appointments."],
    laundry:["Laundry","Organize loads, reminders and recurring laundry routines."],
    tasks:["Household responsibilities","Share the everyday jobs and keep track of what's been finished."],
    organization:["Home organization","Keep notes on rooms, storage, warranties and where things belong."],
    settings:["Settings","Manage your household profile, preferences and connected services."]
  };
  function renderSection(page){
    const [heading,desc]=descriptions[page]||descriptions.overview;
    let extra="";
    if(page==="groceries")extra=`<div class="inline-add"><input id="grocery-input" placeholder="Add an item to your list"><button class="primary-btn" id="grocery-add">＋ Add</button></div><div class="simple-list">${state.groceries.map((g,i)=>`<div class="simple-row"><span>▤</span><b>${escapeHtml(g)}</b><button class="row-remove" data-grocery="${i}" aria-label="Remove ${escapeHtml(g)}">×</button></div>`).join("")||"<p>Your list is clear. Add something you need.</p>"}</div>`;
    else if(page==="tasks")extra=`<div class="task-list section-tasks">${state.tasks.map(t=>`<div class="task-item ${t.done?"done":""}"><input class="task-check" type="checkbox" data-task="${t.id}" ${t.done?"checked":""}><div class="task-info"><b>${escapeHtml(t.title)}</b><small>Household task</small></div><span class="task-due">${escapeHtml(t.due)}</span></div>`).join("")}</div><button class="primary-btn section-add" id="section-add">＋ Add a task</button>`;
    else if(page==="reminders")extra=`<div class="simple-list">${state.reminders.map((r,i)=>`<div class="simple-row"><span>◷</span><b>${escapeHtml(r)}</b><button class="row-remove" data-reminder="${i}">×</button></div>`).join("")||"<p>No custom reminders yet. Add one with Quick add.</p>"}</div>`;
    else extra=`<div class="feature-grid"><div class="feature-tile"><span>✳</span><b>Keep everything together</b><small>One place for the details that matter.</small></div><div class="feature-tile"><span>◷</span><b>Stay ahead of deadlines</b><small>Get a clear view of what's coming up.</small></div><div class="feature-tile"><span>✓</span><b>Make home feel lighter</b><small>Turn everyday responsibilities into manageable steps.</small></div></div><p class="coming-note">This section is part of the Homely frontend preview. Connect the household database to make it live.</p>`;
    pageContent.innerHTML=`<div class="welcome-row"><div><p class="eyebrow">YOUR HOUSEHOLD</p><h1>${heading}<span>.</span></h1><p class="subhead">${desc}</p></div><button class="primary-btn" id="quick-add"><span>＋</span> Quick add</button></div><section class="panel section-panel">${extra}</section><footer class="footer"><span>Homely <span class="footer-dot">·</span> A calmer home starts here.</span><span>Made for the everyday.</span></footer>`;
    $("#quick-add").addEventListener("click",openModal);
    if(page==="groceries"){
      $("#grocery-add").addEventListener("click",()=>{const input=$("#grocery-input");const v=input.value.trim();if(!v)return;state.groceries.push(v);save();renderSection("groceries");toast("Added to your grocery list");});
      $$("[data-grocery]").forEach(b=>b.addEventListener("click",()=>{state.groceries.splice(Number(b.dataset.grocery),1);save();renderSection("groceries");}));
    }
    if(page==="tasks"){bindTaskChecks();$("#section-add").addEventListener("click",openModal);}
    if(page==="reminders")$$("[data-reminder]").forEach(b=>b.addEventListener("click",()=>{state.reminders.splice(Number(b.dataset.reminder),1);save();renderSection("reminders");}));
    bindPageLinks();
  }
  function bindTaskChecks(){$$(".task-check").forEach(input=>input.addEventListener("change",()=>{const task=state.tasks.find(t=>t.id===Number(input.dataset.task));if(task){task.done=input.checked;save();renderSection("tasks");toast(task.done?"Task completed":"Task reopened");}}));}
  function navigate(page){
    if(!pageNames[page])return;
    $$(".nav-link[data-page]").forEach(b=>b.classList.toggle("active",b.dataset.page===page));
    $("#crumb-page").textContent=pageNames[page];$("#sidebar").classList.remove("open");
    if(page==="overview")renderOverview();else renderSection(page);
    window.scrollTo({top:0,behavior:"smooth"});
  }
  function bindPageLinks(){$$("[data-go]").forEach(b=>b.addEventListener("click",()=>navigate(b.dataset.go)));}
  $$(".nav-link[data-page]").forEach(b=>b.addEventListener("click",()=>navigate(b.dataset.page)));
  $("#mobile-menu").addEventListener("click",()=>$("#sidebar").classList.toggle("open"));
  $("#search-toggle").addEventListener("click",()=>{let bar=$("#search-bar");if(!bar){bar=document.createElement("div");bar.id="search-bar";bar.className="search-bar";bar.innerHTML='<input id="global-search" placeholder="Search your home…">';pageContent.prepend(bar);}bar.classList.toggle("open");if(bar.classList.contains("open"))$("#global-search").focus();});
  $("#top-notifications").addEventListener("click",()=>navigate("reminders"));
  const overlay=$("#modal-overlay");
  function openModal(){overlay.classList.add("open");overlay.setAttribute("aria-hidden","false");$("#item-title").focus();}
  function closeModal(){overlay.classList.remove("open");overlay.setAttribute("aria-hidden","true");$("#quick-form").reset();}
  $("#quick-form").addEventListener("submit",e=>{e.preventDefault();const title=$("#item-title").value.trim();const type=$("#item-type").value;if(!title)return;if(type==="grocery")state.groceries.push(title);else if(type==="reminder")state.reminders.push(title);else state.tasks.unshift({id:Date.now(),title,due:"Today",done:false});save();closeModal();const current=$(".nav-link.active")?.dataset.page||"overview";navigate(current);toast(type==="grocery"?"Added to groceries":type==="reminder"?"Reminder added":"Task added");});
  $("#modal-close").addEventListener("click",closeModal);$("#modal-cancel").addEventListener("click",closeModal);overlay.addEventListener("click",e=>{if(e.target===overlay)closeModal();});document.addEventListener("keydown",e=>{if(e.key==="Escape")closeModal();});
  renderOverview();
})();