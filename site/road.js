(() => {
  const nav = document.querySelector(".route-nav");
  const list = nav.querySelector('[role="tablist"]');
  const chapters = [...document.querySelectorAll("#route .chapter")];
  const places = ["舊城", "廣三", "七期", "朝馬", "東海", "大肚山", "海線", "台中港"];
  const status = document.createElement("span");
  status.className = "route-status";
  status.setAttribute("aria-hidden", "true");
  list.before(status);
  let current = 0;

  function show(index, focus = false) {
    current = (index + chapters.length) % chapters.length;
    tabs.forEach((tab, i) => {
      const selected = current === i;
      tab.setAttribute("aria-selected", String(selected));
      tab.tabIndex = selected ? 0 : -1;
      chapters[i].hidden = !selected;
    });
    const selected = tabs[current];
    if (focus) selected.focus({ preventScroll: true });
    status.textContent = chapters[current].querySelector("h3").textContent;
  }

  function chapterFromHash() {
    return chapters.findIndex(panel => location.hash === "#" + panel.id);
  }

  // Allow a short burst, then coalesce held keys to stay below WebKit's history limit.
  const interval = 400;
  const burst = 5;
  let nextWrite = -(burst - 1) * interval;
  let pending;

  function cancelPending() {
    clearTimeout(pending?.timer);
    pending = null;
  }

  function flushPending() {
    if (pending) syncChapter(pending.linked, true);
  }

  function syncChapter(linked, immediate = false) {
    cancelPending();
    if (linked < 0 || chapterFromHash() !== linked || linked === current) return;
    const now = performance.now();
    if (!immediate && nextWrite > now) {
      pending = { linked, timer: setTimeout(() => syncChapter(linked), nextWrite - now) };
      return;
    }
    nextWrite = Math.max(nextWrite, now - (burst - 1) * interval) + interval;
    try {
      history.replaceState(history.state, "", "#" + chapters[current].id);
    } catch (error) {
      // Browsers may throttle history updates during repeated arrow presses.
      if (error.name !== "SecurityError") throw error;
    }
  }

  function selectChapter(index, focus = false) {
    show(index, focus);
    syncChapter(chapterFromHash());
  }

  const tabs = chapters.map((panel, i) => {
    const tab = document.createElement("button");
    tab.type = "button";
    tab.id = "route-tab-" + (i + 1);
    tab.textContent = "0" + (i + 1);
    const place = document.createElement("span");
    place.textContent = places[i];
    tab.append(place);
    tab.setAttribute("role", "tab");
    tab.setAttribute("aria-label", tab.textContent + "，" + panel.querySelector("h3").textContent);
    tab.setAttribute("aria-controls", panel.id);
    panel.setAttribute("role", "tabpanel");
    panel.setAttribute("aria-labelledby", tab.id);
    panel.tabIndex = 0;
    list.append(tab);
    panel.querySelector(".culture-link").addEventListener("click", flushPending);
    tab.addEventListener("click", () => selectChapter(i));
    tab.addEventListener("keydown", event => {
      const jump = { ArrowLeft: i - 1, ArrowRight: i + 1, Home: 0, End: chapters.length - 1 };
      if (!Object.hasOwn(jump, event.key)) return;
      event.preventDefault();
      selectChapter(jump[event.key], true);
    });
    return tab;
  });

  nav.querySelector(".prev").addEventListener("click", () => selectChapter(current - 1, true));
  nav.querySelector(".next").addEventListener("click", () => selectChapter(current + 1, true));
  nav.hidden = false;

  function openChapter() {
    cancelPending();
    const index = chapterFromHash();
    if (index < 0) return;
    show(index);
    nav.scrollIntoView({ block: "start" });
  }

  show(0);
  openChapter();
  window.addEventListener("hashchange", openChapter);
  window.addEventListener("pagehide", () => clearTimeout(pending?.timer));
  window.addEventListener("pageshow", event => {
    if (event.persisted) flushPending();
  });
})();
