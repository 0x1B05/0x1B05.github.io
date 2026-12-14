(function () {
  const storageKey = "site-locale";

  function storedLocale() {
    try {
      const locale = localStorage.getItem(storageKey);
      return locale === "en" || locale === "zh" ? locale : null;
    } catch (_) {
      return null;
    }
  }

  function browserLocale() {
    const sources = navigator.languages && navigator.languages.length
      ? navigator.languages
      : [navigator.language];
    const prefersChinese = sources.some((entry) => /^zh/i.test(entry));

    return prefersChinese ? "zh" : "en";
  }

  const targetLocale = storedLocale() || browserLocale();
  window.location.replace("/" + targetLocale + "/" + window.location.search + window.location.hash);
})();
