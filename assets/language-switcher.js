(function () {
  try {
    localStorage.setItem("site-locale", document.documentElement.lang);
  } catch (_) {
    /* Ignore storage failures and keep navigation fully link-based. */
  }
})();
