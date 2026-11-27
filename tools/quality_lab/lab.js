"use strict";
const byId = id => document.getElementById(id);
const selectors = [byId("pick-a"), byId("pick-b")];
const players = [...document.querySelectorAll("audio")];
const switches = [...document.querySelectorAll("[data-slot]")];
const prefix = "sonvella.quality.review.v1.";
const dimensions = {
  realism:"Độ chân thực", music:"Chất lượng âm nhạc", mix:"Bản phối", space:"Không gian",
  acoustics:"Âm học", comfort:"Độ dễ chịu", loop:"Điểm lặp", overall:"Tổng thể"
};
let entries, active = 0, matchEnabled = true, pending = false;
let listeningGain = .65, factors = [1,1];
const selected = slot => entries.get(selectors[slot].value);
const message = (id, value) => { byId(id).textContent = value; };
function option(value,label) {return new Option(label,value);}
function metric(value,unit) {return Number.isFinite(value) ? value.toFixed(2)+" "+unit : "Chưa đo";}

function gains() {
  const [a,b] = selectors.map((_,i)=>selected(i).lufs);
  if (matchEnabled && Number.isFinite(a) && Number.isFinite(b)) {
    const target=Math.min(-27,a,b);
    message("level-info","Mức nghe chung "+target.toFixed(2)+" LUFS. Hai bản dùng mức đo riêng của từng tệp.");
    return [a,b].map(source=>10**((target-source)/20));
  }
  message("level-info",matchEnabled ? "Thiếu số đo LUFS cho cặp này. Đang nghe ở mức gốc." : "Đang nghe ở mức gốc.");
  return [1,1];
}

function level() {
  factors=gains();
  players.forEach((player,i)=>{
    const desired=Math.min(1,listeningGain*factors[i]);
    if(Math.abs(player.volume-desired)>.00001)player.volume=desired;
  });
}
function details() {
  const e=selected(active);
  message("title",e.title);
  const pairs=[
    ["Nguồn",e.author],["Phương thức",e.method],["Quyền sử dụng",e.rights],
    ["Trạng thái danh mục",e.status],["Thời lượng",metric(e.duration,"s")],
    ["Độ to tích hợp",metric(e.lufs,"LUFS")],["Đỉnh thực",metric(e.peak,"dBTP")],
    ["Dải âm lượng",metric(e.range,"LU")],["Tương quan stereo",metric(e.correlation,"")],["SHA-256",e.sha256]
  ];
  const dl=byId("details");
  dl.replaceChildren();
  for(const [k,v] of pairs){
    const name=document.createElement("dt"), value=document.createElement("dd");
    name.textContent=k; value.textContent=v; dl.append(name,value);
  }
  const links=byId("links");
  links.replaceChildren();
  e.sources.forEach((url,i)=>{
    const a=document.createElement("a");
    a.href=url; a.target="_blank"; a.rel="noopener noreferrer"; a.textContent="Trang nguồn "+(i+1);
    links.append(a);
  });
}
function loadReview() {
  let saved={};
  let warning="";
  try {saved=JSON.parse(localStorage.getItem(prefix+selected(active).sha256)||"{}") || {};}
  catch { warning="Chưa đọc được phiếu đã lưu trên thiết bị này."; }
  for(const field of ["reviewer","device","notes"]) byId(field).value=saved[field] || "";
  byId("verdict").value=saved.verdict || "pending";
  for(const key of Object.keys(dimensions)) byId("score-"+key).value=saved.scores?.[key] || "";
  message("saved",warning || (saved.date ? "Đã lưu "+new Date(saved.date).toLocaleString("vi-VN") : ""));
  pending=false;
}
function saveReview() {
  const e=selected(active);
  const scores={};
  for(const key of Object.keys(dimensions)){
    const value=byId("score-"+key).value;
    if(value) scores[key]=Number(value);
  }
  const report={schema:1,sha256:e.sha256,id:e.id,title:e.title,reviewer:byId("reviewer").value.trim(),
    device:byId("device").value.trim(),notes:byId("notes").value.trim(),scores,
    verdict:byId("verdict").value,date:new Date().toISOString()};
  try {
    localStorage.setItem(prefix+e.sha256,JSON.stringify(report)); pending=false;
    message("saved","Đã lưu phiếu trên thiết bị này."); return true;
  } catch {message("saved","Trình duyệt chưa lưu được phiếu. Hãy kiểm tra dung lượng hoặc quyền lưu trữ."); return false;}
}
function exportReviews() {
  if(pending&&!saveReview())return;
  try{
    const reviews=Object.keys(localStorage).filter(k=>k.startsWith(prefix))
      .map(k=>JSON.parse(localStorage.getItem(k)));
    const blob=new Blob([JSON.stringify({schema:1,reviews},null,2)],{type:"application/json"});
    const href=URL.createObjectURL(blob), a=document.createElement("a");
    a.href=href;a.download="sonvella-listening-reviews.json";a.click();
    setTimeout(()=>URL.revokeObjectURL(href),5000);
  }catch {message("saved","Chưa xuất được phiếu đánh giá. Hãy kiểm tra dữ liệu lưu trên trình duyệt.");}
}
async function switchTo(i,position=players[active].currentTime,autoplay=!players[active].paused) {
  const previous=players[active];
  previous.pause(); active=i;
  const next=players[i];
  players.forEach((player,n)=>{player.hidden=n!==i;switches[n].setAttribute("aria-pressed",String(n===i));});
  if(Number.isFinite(next.duration)) next.currentTime=position<next.duration ? position:0;
  else {
    const source=next.src;
    next.addEventListener("loadedmetadata",()=>{if(next.src===source && active===i)next.currentTime=position<next.duration ? position:0;},{once:true});
  }
  details(); loadReview();
  if(autoplay) {
    try {await next.play(); if(active!==i)next.pause();}
    catch(error){if(active===i && error.name!=="AbortError")message("status","Chưa phát được tệp này. Hãy mở lại bằng trình duyệt có hỗ trợ codec của bản thu.");}
  }
}
async function init() {
  const response=await fetch("manifest.json",{cache:"no-store"});
  if(!response.ok)throw Error("manifest");
  const manifest=await response.json();
  entries=new Map(manifest.entries.map(e=>[e.id,e]));
  if(!entries.size)throw Error("empty");
  for(const [key,name] of Object.entries(dimensions)){
    const label=document.createElement("label"),select=document.createElement("select");
    select.id="score-"+key;label.textContent=name;
    select.add(option("","Chưa chấm"));
    for(let value=1;value<=10;value++)select.add(option(value,String(value)));
    label.append(select);byId("scores").append(label);
  }
  selectors.forEach((pick,i)=>{
    for(const group of new Set(manifest.entries.map(e=>e.kind))){
      const options=document.createElement("optgroup");options.label=group;
      for(const e of manifest.entries.filter(e=>e.kind===group))options.append(option(e.id,e.title));
      pick.append(options);
    }
    pick.value=manifest.entries[Math.min(i,manifest.entries.length-1)].id;
    players[i].src=selected(i).url;
    let previousId=pick.value;
    pick.onchange=()=>{
      const newId=pick.value;
      pick.value=previousId;
      if(pending&&!saveReview())return;
      previousId=newId;pick.value=newId;
      const oldPosition=players[active].currentTime, wasPlaying=!players[active].paused;
      players[i].src=selected(i).url;level();switchTo(i,oldPosition,wasPlaying);
    };
    switches[i].onclick=()=>{
      if(pending&&!saveReview())return;
      switchTo(i,players[active].currentTime,true);
    };
    players[i].addEventListener("play",()=>{if(i!==active)players[i].pause();});
    players[i].addEventListener("volumechange",()=>{
      if(i!==active)return;
      players[1-i].muted=players[i].muted;
      if(Math.abs(players[i].volume-listeningGain*factors[i])>.00001){
        listeningGain=Math.min(1,players[i].volume/factors[i]);level();
      }
    });
  });
  byId("match").onchange=()=>{matchEnabled=byId("match").checked;level();};
  for(const el of document.querySelectorAll("#reviewer,#device,#notes,#verdict,#scores select")){
    el.addEventListener("input",()=>{pending=true;message("saved","Phiếu có thay đổi chưa lưu.");});
  }
  byId("save").onclick=saveReview;byId("export").onclick=exportReviews;
  window.addEventListener("pagehide",()=>{if(pending)saveReview();});
  for(const [group,required] of Object.entries(manifest.groups)){
    const row=byId("coverage").insertRow();
    const count=new Set(manifest.entries.filter(e=>e.slot===group).map(e=>e.sha256)).size;
    const references=new Set(manifest.entries.filter(e=>e.referenceGroup===group).map(e=>e.referenceSource || e.sha256)).size;
    [group,count,references,required].forEach(text=>{row.insertCell().textContent=text;});
  }
  level(); details(); loadReview();
  message("status",entries.size+" phiên bản có thể nghe trên thiết bị này.");
}
init().catch(()=>message("status","Chưa tải được danh mục. Chạy lại lệnh tạo bộ mẫu rồi tải lại trang."));
