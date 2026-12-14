(function () {
  try {
    const theme = localStorage.getItem("site-theme");
    if (theme === "light" || theme === "dark") {
      document.documentElement.classList.add("theme-" + theme);
    }
  } catch (_) {
    /* CSS follows the system preference when storage is unavailable. */
  }
})();
