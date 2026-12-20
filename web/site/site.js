(() => {
  const music = document.querySelector("#music");
  const bgm = document.querySelector("#bgm");
  const notice = document.querySelector("#notice");
  const cinema = document.querySelector("#cinema");
  const video = cinema.querySelector("video");
  const feedback = document.createElement("p");
  feedback.setAttribute("role", "status");
  video.after(feedback);

  let optedIn = false;
  let attempt = 0;

  function setMusic(enabled) {
    optedIn = enabled;
    music.setAttribute("aria-pressed", String(enabled));
    music.querySelector("use").setAttribute("href", enabled ? "#i-audio" : "#i-mute");
  }

  function musicError() {
    setMusic(false);
    notice.textContent = "音樂暫時無法播放，請再試一次。";
  }

  async function syncMusic() {
    const current = ++attempt;
    if (!optedIn || cinema.open || document.hidden) {
      bgm.pause();
      return;
    }
    try {
      if (!bgm.src || bgm.error) bgm.src = "media/station.mp3";
      await bgm.play();
    } catch {
      if (current === attempt) musicError();
    }
  }

  music.addEventListener("click", () => {
    notice.textContent = "";
    setMusic(!optedIn);
    syncMusic();
  });
  bgm.addEventListener("error", () => {
    if (optedIn && bgm.error) musicError();
  });

  function addCaptions() {
    if (!video.addTextTrack || !window.VTTCue || video.textTracks.length) return;
    const captions = video.addTextTrack("captions", "繁體中文", "zh-Hant");
    captions.mode = "hidden";
    for (const row of cinema.querySelectorAll(".transcript li[data-start][data-end]")) {
      const { start, end } = row.dataset;
      captions.addCue(new VTTCue(Number(start), Number(end), row.querySelector("span").textContent));
    }
  }

  video.addEventListener("error", () => {
    if (video.error) feedback.textContent = "影片無法播放，請展開下方的文字稿。";
  });
  video.addEventListener("playing", () => {
    feedback.textContent = "";
  });

  const watch = document.querySelector("#watch");
  const file = document.querySelector("#film-file");
  music.hidden = false;
  if (typeof cinema.showModal === "function") {
    watch.hidden = false;
    file.hidden = true;
  }
  watch.addEventListener("click", async () => {
    notice.textContent = "";
    try {
      cinema.showModal();
    } catch {
      watch.hidden = true;
      file.hidden = false;
      file.focus();
      file.textContent = "直接開啟影片";
      return;
    }
    syncMusic();
    feedback.textContent = "";
    if (!video.src || video.error) {
      video.poster = "media/trailer-poster.webp";
      video.src = "media/trailer.mp4";
    }
    try {
      addCaptions();
    } catch {
      // Browsers without full cue support still have the HTML transcript.
    }
    try {
      await video.play();
    } catch (error) {
      if (cinema.open && !video.error && error.name !== "AbortError") {
        feedback.textContent = "請按影片中的播放鍵，或展開下方的文字稿。";
      }
    }
  });

  cinema.addEventListener("close", () => {
    if (cinema.open) return;
    video.pause();
    if (video.readyState) video.currentTime = 0;
    syncMusic();
  });

  function suspend() {
    ++attempt;
    bgm.pause();
    video.pause();
  }

  window.addEventListener("pagehide", suspend);
  window.addEventListener("pageshow", syncMusic);
  document.addEventListener("visibilitychange", () => {
    if (document.hidden) suspend();
    else syncMusic();
  });
})();
