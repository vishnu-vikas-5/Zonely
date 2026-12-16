// Theme toggle + interactive demo. No dependencies.
(function () {
  "use strict";

  // ---- Theme -------------------------------------------------------------
  var root = document.documentElement;
  var media = window.matchMedia("(prefers-color-scheme: dark)");

  function currentTheme() {
    return root.dataset.theme || (media.matches ? "dark" : "light");
  }

  var toggle = document.querySelector(".theme-toggle");
  if (toggle) {
    toggle.addEventListener("click", function () {
      var next = currentTheme() === "dark" ? "light" : "dark";
      root.dataset.theme = next;
      try { localStorage.setItem("theme", next); } catch (e) {}
    });
  }

  // ---- Demo --------------------------------------------------------------
  var presets = {
    coding: {
      apps: ["browser", "editor", "terminal"],
      focus: "Work",
      caption: "Coding: Safari full screen, VS Code on the left two thirds, Terminal on the right third. Focus: Work."
    },
    study: {
      apps: ["notes", "browser"],
      focus: "Reading",
      caption: "Study: Notes on the left third, Safari on the right two thirds. Focus: Reading."
    },
    meetings: {
      apps: ["zoom", "notes"],
      focus: "Do Not Disturb",
      caption: "Meetings: Zoom on the left two thirds, Notes on the right third. Focus: Do Not Disturb."
    }
  };

  var mac = document.querySelector(".mac");
  var tabs = Array.prototype.slice.call(document.querySelectorAll(".demo-tab"));
  var caption = document.querySelector(".demo-caption");
  var focusPill = document.querySelector(".focus-pill");
  var focusName = document.querySelector(".focus-name");
  var autoplay = null;
  var order = ["coding", "study", "meetings"];

  function apply(name) {
    var preset = presets[name];
    if (!preset || !mac) return;

    mac.dataset.preset = name;
    Array.prototype.forEach.call(mac.querySelectorAll(".win"), function (win) {
      win.classList.toggle("on", preset.apps.indexOf(win.dataset.app) !== -1);
    });
    tabs.forEach(function (tab) {
      tab.setAttribute("aria-selected", tab.dataset.preset === name ? "true" : "false");
    });
    if (caption) caption.textContent = preset.caption;
    if (focusName) focusName.textContent = preset.focus;
    if (focusPill) {
      focusPill.classList.remove("flash");
      void focusPill.offsetWidth; // restart the animation
      focusPill.classList.add("flash");
    }
  }

  function stopAutoplay() {
    if (autoplay) { clearInterval(autoplay); autoplay = null; }
  }

  tabs.forEach(function (tab) {
    tab.addEventListener("click", function () {
      stopAutoplay();
      apply(tab.dataset.preset);
    });
  });

  // Number keys 1–3 pick a preset, like the real picker.
  document.addEventListener("keydown", function (event) {
    if (event.metaKey || event.ctrlKey || event.altKey) return;
    var target = event.target;
    if (target && (target.tagName === "INPUT" || target.tagName === "TEXTAREA")) return;
    var index = ["1", "2", "3"].indexOf(event.key);
    if (index === -1) return;
    stopAutoplay();
    apply(order[index]);
  });

  apply("coding");

  // Cycle through presets while the demo is on screen, until the visitor
  // picks one themselves. Skipped for people who prefer reduced motion.
  var reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  if (!reduceMotion && "IntersectionObserver" in window && mac) {
    var step = 0;
    var started = false;
    new IntersectionObserver(function (entries) {
      entries.forEach(function (entry) {
        if (entry.isIntersecting && !started) {
          started = true;
          autoplay = setInterval(function () {
            step = (step + 1) % order.length;
            apply(order[step]);
          }, 3200);
        } else if (!entry.isIntersecting) {
          stopAutoplay();
          started = false;
        }
      });
    }, { threshold: 0.4 }).observe(mac);
  }
})();
