// A self-contained simulation. No clipboard access or global keyboard handlers.
const rows = Array.from(document.querySelectorAll('.picker li'));
const choices = rows.map(row => row.lastChild.textContent);
const count = document.getElementById('count');
const note = document.getElementById('pasted');
const statusLine = document.getElementById('status');
const next = document.getElementById('next');
const paste = document.getElementById('paste');
let selected = 0;
let pasted = false;
let timer;
function select(index) {
  selected = index;
  pasted = false;
  note.textContent = '';
  rows.forEach((row,i) => row.classList.toggle('selected',i === index));
  count.textContent = `${index + 1} of ${rows.length}`;
  paste.textContent = 'Release to paste';
}
function commit() {
  note.textContent = choices[selected];
  pasted = true;
  paste.textContent = 'Try again';
}
next.addEventListener('click', () => {
  clearTimeout(timer);
  select(pasted ? 0 : (selected + 1) % rows.length);
  statusLine.textContent = `Selected ${choices[selected]}. This demo uses sample text only.`;
});
paste.addEventListener('click', () => {
  clearTimeout(timer);
  if (pasted) {select(0); statusLine.textContent='Try the buttons with sample text.'; return;}
  commit();
  statusLine.textContent = `Pasted “${choices[selected]}” in the example only.`;
});
// Play one short example. Any interaction hands control to the visitor.
function play() {
  if (selected < 2) { select(selected + 1); timer = setTimeout(play,1150); }
  else commit();
}
const demo = document.querySelector('.playground');
for (const action of ['pointerdown','focusin']) demo.addEventListener(action,()=>clearTimeout(timer));
if (!matchMedia('(prefers-reduced-motion: reduce)').matches) timer = setTimeout(play,1200);
