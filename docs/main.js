(function () {
  var THEMES = ["system", "light", "dark", "scheduled"];
  function resolveTheme(mode) {
    if (mode !== "scheduled") return mode;
    var h = new Date().getHours();
    return h >= 7 && h < 19 ? "light" : "dark";
  }
  function applyTheme(mode) {
    sessionStorage.setItem("moonllvm-theme", mode);
    document.documentElement.setAttribute("data-theme", resolveTheme(mode));
    var btn = document.getElementById("theme-btn");
    if (btn) btn.textContent = "Theme: " + mode;
  }
  function applyLang(lang) {
    sessionStorage.setItem("moonllvm-lang", lang);
    document.documentElement.setAttribute("lang", lang);
    var nodes = document.querySelectorAll("[data-en][data-zh]");
    for (var i = 0; i < nodes.length; i++) {
      nodes[i].textContent = nodes[i].getAttribute(lang === "zh" ? "data-zh" : "data-en");
    }
    var btn = document.getElementById("lang-btn");
    if (btn) btn.textContent = lang === "zh" ? "EN" : "ZH";
  }
  var savedTheme = sessionStorage.getItem("moonllvm-theme") || "system";
  applyTheme(savedTheme);
  var navLang = (navigator.language || "en").toLowerCase().startsWith("zh") ? "zh" : "en";
  var savedLang = sessionStorage.getItem("moonllvm-lang") || navLang;
  applyLang(savedLang);
  var tbtn = document.getElementById("theme-btn");
  if (tbtn) {
    tbtn.addEventListener("click", function () {
      var cur = sessionStorage.getItem("moonllvm-theme") || "system";
      var next = THEMES[(THEMES.indexOf(cur) + 1) % THEMES.length];
      applyTheme(next);
    });
  }
  var lbtn = document.getElementById("lang-btn");
  if (lbtn) {
    lbtn.addEventListener("click", function () {
      var cur = sessionStorage.getItem("moonllvm-lang") || "en";
      applyLang(cur === "zh" ? "en" : "zh");
    });
  }
  document.addEventListener("dragstart", function (e) {
    e.preventDefault();
  });
})();
