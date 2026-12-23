(() => {
  const list = document.querySelector('#how .special dl');
  if (!list || list.children.length !== 3) return;

  const demo = document.createElement('div');
  demo.className = 'power';
  demo.innerHTML = `
    <button type="button" aria-describedby="power-hint">按住試招</button>
    <span class="power-meter" aria-hidden="true"><i></i><i></i><i></i></span>
    <span id="power-hint">滿氣練習，點按或長按試招。用鍵盤時先選取按鈕，再按 I。</span>
    <span class="power-preview" aria-hidden="true"></span>
    <span role="status"></span>`;
  list.before(demo);
  const [button, meter, , preview, result] = demo.children;
  const moves = ['爆氣強化', '全員出擊！', '中港路直直挵・究極版'];
  const costs = ['一條氣', '兩條氣', '三條氣'];
  // Full energy, matching TEAM_HOLD and ULTIMATE_HOLD in combat.gd.
  const thresholds = [400, 900];
  let hold;

  function show(tier, released = false) {
    for (let i = 0; i < moves.length; i++) {
      meter.children[i].classList.toggle('lit', i <= tier);
      list.children[i].classList.toggle('power-match', i === tier);
    }
    preview.textContent = tier < 0 || released ? '' : costs[tier] + '・' + moves[tier];
    result.textContent = released ? moves[tier] + (tier === 0 ? ' +50%（6 秒）' : '') : '';
  }

  function start(input, time) {
    hold = { input, time, timers: thresholds.map((delay, i) => setTimeout(() => show(i + 1), delay)) };
    demo.classList.add('charging');
    show(0);
  }

  function finish(input, time) {
    if (!hold || hold.input !== input) return;
    const elapsed = time - hold.time;
    hold.timers.forEach(clearTimeout);
    hold = null;
    demo.classList.remove('charging');
    if (time === undefined) show(-1);
    else show(thresholds.filter(delay => elapsed >= delay).length, true);
  }

  function cancel() {
    if (hold) finish(hold.input);
  }

  button.addEventListener('pointerdown', event => {
    if (hold || !event.isPrimary || event.button !== 0) return;
    button.focus({ preventScroll: true });
    button.setPointerCapture(event.pointerId);
    start(event.pointerId, event.timeStamp);
  });
  // WebKit's default mousedown blurs the button we just focused.
  button.addEventListener('mousedown', event => {
    if (event.button === 0) event.preventDefault();
  });
  button.addEventListener('pointerup', event => {
    const target = document.elementFromPoint(event.clientX, event.clientY);
    finish(event.pointerId, button.contains(target) ? event.timeStamp : undefined);
  });
  for (const type of ['pointercancel', 'lostpointercapture']) {
    button.addEventListener(type, event => finish(event.pointerId));
  }
  button.addEventListener('contextmenu', event => event.preventDefault());
  button.addEventListener('keydown', event => {
    if (event.key === 'Escape') return cancel();
    if (event.altKey || event.ctrlKey || event.metaKey || event.isComposing) return;
    if (!['i', 'I', ' ', 'Enter'].includes(event.key)) return;
    event.preventDefault();
    if (!hold && !event.repeat) start(event.key.toLowerCase(), event.timeStamp);
  });
  button.addEventListener('keyup', event => finish(event.key.toLowerCase(), event.timeStamp));
  // Native assistive activation can arrive without a preceding press.
  button.addEventListener('click', event => {
    if (!hold && event.detail === 0) show(0, true);
  });
  button.addEventListener('blur', cancel);
  window.addEventListener('blur', cancel);
  window.addEventListener('scroll', cancel, true);
  document.addEventListener('visibilitychange', cancel);
})();
