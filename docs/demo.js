// Sample data only. No system clipboard access or global keyboard listeners.
const samples = ['10:30 AM', 'Saturday', 'Willow Café'];
const card = document.querySelector('.preview');
const count = document.querySelector('#count');
const text = document.querySelector('#copy');
const command = document.querySelector('#paste');
const v = document.querySelector('#next');
const caption = document.querySelector('figcaption');
let index = 0;
let done = false;
let timer;
function cycle() {
  index = done ? 0 : (index + 1) % samples.length;
  done = false;
  card.classList.remove('done');
  text.textContent = samples[index];
  count.textContent = `${index + 1} of 3 · ${index ? 'Previous copy' : 'Most recent'}`;
  caption.textContent = 'Tap V to cycle. Tap ⌘ to paste.';
}
function paste() {
  if (done) {cycle();return;}
  done = true;
  card.classList.add('done');
  count.textContent = 'Pasted in this demo';
  caption.textContent = 'Tap V to try again.';
}
v.addEventListener('click',cycle);
command.addEventListener('click',paste);
const stop = () => {clearTimeout(timer);command.classList.remove('down');v.classList.remove('down');};
for (const event of ['focusin','pointerdown','click']) card.parentElement.addEventListener(event,stop,true);
// Demonstrate one cycle, then leave the controls to the visitor.
function demo() {
  if (index === 2) {stop();paste();return;}
  command.classList.add('down');v.classList.add('down');cycle();
  setTimeout(()=>v.classList.remove('down'),180);
  timer = setTimeout(demo,1150);
}
if (!matchMedia('(prefers-reduced-motion: reduce)').matches) timer = setTimeout(demo,1400);
