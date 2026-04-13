// =====================================================
// js/config.js — Supabase client + shared utilities
// =====================================================

const SUPABASE_URL  = 'https://ebgglxphmhhdyarklrlc.supabase.co';
const SUPABASE_KEY  = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImViZ2dseHBobWhoZHlhcmtscmxjIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzYwMTcwMDQsImV4cCI6MjA5MTU5MzAwNH0.ayS6gFbLRdvqrk9YKE_WVX_38h3S4ve2lp7U2PsxsPo';
const ADMIN_PASSWORD = 'macsus2026';  // Change this!
const STORAGE_BUCKET = 'service-photos';

// Init Supabase
const { createClient } = supabase;
const db = createClient(SUPABASE_URL, SUPABASE_KEY);

// ── Admin Auth ──────────────────────────────────────
function isAdminLoggedIn() {
  return sessionStorage.getItem('macsus_admin') === 'true';
}
function adminLogin(pw) {
  if (pw === ADMIN_PASSWORD) {
    sessionStorage.setItem('macsus_admin', 'true');
    return true;
  }
  return false;
}
function adminLogout() {
  sessionStorage.removeItem('macsus_admin');
}

// ── Customer ID Generator ───────────────────────────
async function generateCustomerId() {
  const year = new Date().getFullYear().toString().slice(-2);
  const prefix = 'M' + year;
  const { data, error } = await db
    .from('service_orders')
    .select('customer_id')
    .like('customer_id', prefix + '%')
    .order('customer_id', { ascending: false })
    .limit(1);
  if (error || !data || data.length === 0) return prefix + '001';
  const last = data[0].customer_id;
  const num  = parseInt(last.replace(prefix, '')) + 1;
  return prefix + String(num).padStart(3, '0');
}

// ── Status Config ───────────────────────────────────
const STATUS_MAP = {
  PENDING:   { label: 'Pending',   color: '#F7A74F', icon: '<i class="fa-solid fa-clock" style="font-size:14px;"></i>' },
  PROCESSED: { label: 'Diproses',  color: '#4F8EF7', icon: '<i class="fa-solid fa-screwdriver-wrench" style="font-size:14px;"></i>' },
  CANCELED:  { label: 'Dibatalkan',color: '#8B90A8', icon: '<i class="fa-solid fa-ban" style="font-size:14px;"></i>' },
  FAILED:    { label: 'Gagal',     color: '#F74F4F', icon: '<i class="fa-solid fa-circle-xmark" style="font-size:14px;"></i>' },
  FINISHED:  { label: 'Selesai',   color: '#4CAF82', icon: '<i class="fa-solid fa-circle-check" style="font-size:14px;"></i>' },
};

function statusBadge(status) {
  const s = STATUS_MAP[status] || STATUS_MAP.PENDING;
  return `<span class="badge" style="background:${s.color}22;color:${s.color};border:1px solid ${s.color}44">
    ${s.icon} ${s.label}
  </span>`;
}

// ── Formatting ──────────────────────────────────────
function formatDate(dateStr) {
  if (!dateStr) return '—';
  const d = new Date(dateStr);
  return d.toLocaleDateString('id-ID', { day:'numeric', month:'long', year:'numeric' });
}
function formatRupiah(num) {
  if (!num) return 'Rp 0';
  return 'Rp ' + Number(num).toLocaleString('id-ID');
}
function formatWA(wa) {
  if (!wa) return '';
  let n = wa.replace(/\D/g,'');
  if (n.startsWith('0')) n = '62' + n.slice(1);
  return n;
}

// ── Toast Notification ──────────────────────────────
function toast(msg, type = 'info') {
  const colors = { success:'#4CAF82', error:'#F74F4F', info:'#4F8EF7', warn:'#F7A74F' };
  const el = document.createElement('div');
  el.className = 'toast-msg';
  el.style.cssText = `
    position:fixed;bottom:24px;right:24px;z-index:9999;
    background:#1A1D2E;border:1px solid ${colors[type]}55;
    color:#E8EAF6;padding:12px 20px;border-radius:10px;
    font-size:14px;box-shadow:0 8px 32px #00000066;
    animation:toastIn .3s ease;max-width:320px;
    border-left:3px solid ${colors[type]};
  `;
  el.textContent = msg;
  document.body.appendChild(el);
  setTimeout(() => { el.style.animation='toastOut .3s ease'; setTimeout(()=>el.remove(),300); }, 3000);
}

// ── Upload Photo ────────────────────────────────────
async function uploadPhoto(file, orderId) {
  const ext  = file.name.split('.').pop();
  const path = `${orderId}/${Date.now()}.${ext}`;
  const { data, error } = await db.storage.from(STORAGE_BUCKET).upload(path, file, { upsert: true });
  if (error) throw error;
  const { data: urlData } = db.storage.from(STORAGE_BUCKET).getPublicUrl(path);
  return { path, url: urlData.publicUrl };
}

// ── Fetch Full Order ────────────────────────────────
async function fetchFullOrder(customerId) {
  const { data: order, error } = await db
    .from('service_orders')
    .select('*')
    .eq('customer_id', customerId.toUpperCase())
    .single();
  if (error || !order) return null;

  const [problems, solutions, inspections, photos, history] = await Promise.all([
    db.from('order_problems').select('*').eq('order_id', order.id).order('sort_order'),
    db.from('order_solutions').select('*').eq('order_id', order.id).order('sort_order'),
    db.from('order_inspections').select('*').eq('order_id', order.id),
    db.from('order_photos').select('*').eq('order_id', order.id).order('uploaded_at'),
    db.from('status_history').select('*').eq('order_id', order.id).order('changed_at'),
  ]);

  return {
    ...order,
    problems:    problems.data    || [],
    solutions:   solutions.data   || [],
    inspections: inspections.data || [],
    photos:      photos.data      || [],
    statusHistory: history.data   || [],
  };
}

// ── Inspection items list ───────────────────────────
const INSPECTION_ITEMS = [
  'Layar LCD','Engsel','Baterai','Port USB',
  'Touchpad','Speaker','Webcam','Wifi','Keyboard'
];

const INSP_STATUS_MAP = {
  no_check:  { label:'No Check', icon:'<i class="fa-solid fa-minus" style="font-size:12px;"></i>', color:'#8B90A8' },
  ok:        { label:'OK',       icon:'<i class="fa-solid fa-check" style="font-size:12px;"></i>', color:'#4CAF82' },
  rusak:     { label:'Rusak',    icon:'<i class="fa-solid fa-xmark" style="font-size:12px;"></i>', color:'#F74F4F' },
  perhatian: { label:'Perhatian',icon:'<i class="fa-solid fa-triangle-exclamation" style="font-size:12px;"></i>', color:'#F7A74F' },
};