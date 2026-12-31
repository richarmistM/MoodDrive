const $ = id => document.getElementById(id);
const media = $('media'), preview = $('preview'), dialog = document.querySelector('dialog');
const labels = {anger:'愤怒', sadness:'悲伤', neutral:'平静', fear:'害怕', disgust:'厌恶', surprise:'惊讶', happiness:'开心'};
const favorites = new Set(JSON.parse(localStorage.getItem('mooddrive.likes') || '[]'));
let scanId = 0;
let recommendations = [];
const styles = ['动感','抒情','个性','舒缓'];
const restartHint = '检测到旧版服务。请关闭原启动窗口，重新运行 start.cmd 后刷新页面。';
let needsRestart = false;
let tab = 'local', library = [], current, mood, prediction = '', stream, busy = false;

function node(tag, text, className = '') {
  const element = document.createElement(tag);
  element.textContent = text;
  element.className = className;
  return element;
}

function duration(seconds) {
  if (!Number.isFinite(seconds)) return '0:00';
  return Math.floor(seconds/60) + ':' + String(Math.floor(seconds%60)).padStart(2,'0');
}

function visible() {
  const words = $('search').value.trim().toLowerCase().split(/\s+/);
  const source = tab === 'mood' ? recommendations : library;
  return source.filter(t => (tab !== 'local' || t.playable) && (tab !== 'fav' || favorites.has(t.id))
    && words.every(word => [t.title,t.artist,t.album].some(field => field.toLowerCase().includes(word))));
}

function render() {
  const list = visible();
  document.querySelectorAll('nav button').forEach(b => {
    b.classList.toggle('active',b.dataset.tab === tab);
    b.setAttribute('aria-pressed',b.dataset.tab === tab);
  });
  document.querySelectorAll('[data-style]').forEach(b => {
    b.setAttribute('aria-pressed', Number(b.dataset.style) === mood);
  });
  $('count').textContent = list.length + ' 首';
  $('status').textContent = prediction || (tab === 'local' ? '可播放本地音频和视频' : '标有“仅资料”的曲目暂未关联媒体文件');
  if (!list.length) $('status').textContent = tab === 'fav' ? '暂无匹配的收藏' : '未找到匹配曲目';
  if (needsRestart) $('status').textContent = restartHint;
  $('tracks').replaceChildren(...list.map(t => {
    const selected = t.id === current?.id;
    const row = node('div','','track' + (selected ? ' selected' : ''));
    const action = node('button',t.playable ? (selected && !media.paused ? 'Ⅱ' : '▶') : '—');
    action.disabled = !t.playable;
    action.title = t.playable ? '播放或暂停 ' + t.title : '仅资料 · ' + t.id;
    action.onclick = () => selected ? toggle() : select(t);
    const info = node('div','');
    info.append(node('b',t.title),node('span',t.artist + (t.album ? ' · '+t.album : '')));
    const liked = favorites.has(t.id);
    const heart = node('button',liked ? '♥' : '♡',liked ? 'liked' : '');
    heart.title = (liked ? '取消收藏 ' : '收藏 ') + t.title;
    heart.onclick = () => {
      if (liked) favorites.delete(t.id); else favorites.add(t.id);
      localStorage.setItem('mooddrive.likes',JSON.stringify([...favorites]));
      render();
    };
    row.append(action,info,node('span',t.playable ? (t.duration ? duration(t.duration/1000) : t.url.endsWith('.mp4') ? '视频' : '音频') : '仅资料'),heart);
    return row;
  }));
}

function select(track, autoplay = true) {
  current = track;
  media.hidden = !track.url.endsWith('.mp4');
  media.src = track.url;
  $('title').textContent = track.title;
  $('artist').textContent = track.artist;
  render();
  if (autoplay) toggle();
}
function toggle() {
  if (!current) return;
  if (media.paused) media.play().catch(error => {
    if (error.name === 'AbortError') return;
    $('status').textContent = error.name === 'NotAllowedError'
      ? prediction + ' · 请点击播放按钮开始播放' : '无法播放，请检查文件格式或重试';
  });
  else media.pause();
}
function skip(step) {
  let queue = visible().filter(t => t.playable);
  if (!queue.length) queue = tab === 'mood' ? recommendations : library.filter(t => t.playable);
  if (!queue.length) return;
  const i = queue.findIndex(t => t.id === current?.id);
  select(queue[i < 0 ? 0 : (i+step+queue.length)%queue.length]);
}
media.onplay = media.onpause = () => {
  $('play').textContent = media.paused ? '▶' : 'Ⅱ';
  $('play').setAttribute('aria-label',media.paused ? '播放' : '暂停');
  render();
};
media.onended = () => skip(1);
media.ontimeupdate = media.onloadedmetadata = () => {
  $('elapsed').textContent = duration(media.currentTime);
  $('duration').textContent = duration(media.duration);
  $('seek').value = media.duration ? media.currentTime/media.duration*100 : 0;
};
$('seek').oninput = () => { if (media.duration) media.currentTime = media.duration * $('seek').value/100; };
$('prev').onclick = () => skip(-1);
$('next').onclick = () => skip(1);
$('play').onclick = toggle;
$('search').oninput = render;
document.querySelectorAll('nav button').forEach(b => b.onclick = () => {
  scanId++;
  tab = b.dataset.tab;
  mood = undefined;
  prediction = '';
  render();
});

function applyPlaylist(result, source) {
  const queue = result.list.filter(track => track.playable && track.url);
  if (!queue.length) throw Error('暂无可播放音乐，请添加本地 MP3。');
  recommendations = queue;
  tab = 'mood';
  mood = result.mood;
  prediction = source + ' · ' + styles[mood] + '歌单';
  $('search').value = '';
  $('tracks').scrollTop = 0;
  select(queue[0]);
}

document.querySelectorAll('[data-style]').forEach(button => {
  button.onclick = async () => {
    if (needsRestart) return;
    const id = ++scanId;
    try {
      const response = await fetch('/api/playlist.json?mood=' + button.dataset.style);
      const result = (await response.json()).messages.data;
      if (id === scanId) applyPlaylist(result, '手动选择');
    } catch {
      if (id === scanId) $('status').textContent = '歌单加载失败，请检查本地服务。';
    }
  };
});

function stopCamera() {
  stream?.getTracks().forEach(track => track.stop());
  stream = preview.srcObject = null;
  preview.hidden = true;
  $('camera').textContent = '打开摄像头';
}
dialog.onclose = () => {
  scanId++;
  busy = false;
  stopCamera();
};
window.addEventListener('pagehide',stopCamera);
$('scan').onclick = () => {
  $('notice').textContent = needsRestart ? restartHint : '';
  $('camera').disabled = $('upload').disabled = needsRestart;
  dialog.showModal();
};
$('close').onclick = () => dialog.close();
$('upload').onclick = () => $('file').click();
$('file').onchange = event => {
  const file = event.target.files[0];
  event.target.value = '';
  if (file) analyze(file);
};
$('camera').onclick = async () => {
  if (busy) return;
  if (!stream) {
    try {
      $('camera').disabled = true;
      stream = await navigator.mediaDevices.getUserMedia({video:{width:640},audio:false});
      if (!dialog.open) return stopCamera();
      preview.srcObject = stream;
      preview.hidden = false;
      $('camera').textContent = '拍照识别';
    } catch {
      $('notice').textContent = '摄像头不可用，请检查权限或选择照片。';
    } finally { $('camera').disabled = false; }
  } else if (preview.videoWidth) {
    const canvas = document.createElement('canvas');
    canvas.width = preview.videoWidth;
    canvas.height = preview.videoHeight;
    canvas.getContext('2d').drawImage(preview,0,0);
    canvas.toBlob(analyze,'image/jpeg',0.9);
  }
};
async function analyze(file) {
  if (busy || !file) return;
  stopCamera();
  if (file.size > 4500000) {
    $('notice').textContent = '请选择小于 4.5 MB 的图片。';
    return;
  }
  const id = ++scanId;
  busy = true;
  $('notice').textContent = '正在本地识别，首次加载可能需要几秒钟…';
  try {
    const reader = new FileReader();
    const data = await new Promise((resolve,reject) => {
      reader.onload = () => resolve(reader.result.split(',')[1]);
      reader.onerror = reject;
      reader.readAsDataURL(file);
    });
    if (id !== scanId || !dialog.open) return;
    const res = await fetch('/api/camera.json',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({data,current:media.paused ? '' : current?.id})});
    if (id !== scanId || !dialog.open) return;
    if (!res.ok) throw Error(res.status === 503 ? '请安装识别依赖并检查模型文件。' : '无法读取图片，请尝试其他照片。');
    const result = (await res.json()).messages.data;
    const face = result.faces[0];
    if (!face) throw Error('未检测到人脸，请尝试光线充足的正面照片。');
    if (id !== scanId || !dialog.open) return;
    applyPlaylist(result,'表情估计 · ' + labels[face.emotion] + '（模型分数 ' + Math.round(face.confidence*100) + '%）');
    dialog.close();
  } catch (error) { if (id === scanId) $('notice').textContent = error.message; }
  finally { if (id === scanId) busy = false; }
}

try {
  const health = await fetch('/api/health').then(response => response.json());
  needsRestart = !health.playlistVersion;
  const response = await fetch('/api/catalog.json');
  library = (await response.json()).messages.data.list;
  const first = library.find(t => t.playable);
  if (first) select(first,false);
  else { $('title').textContent = '暂无本地媒体'; render(); }
} catch { $('status').textContent = '曲库加载失败，请检查服务后刷新页面。'; }
