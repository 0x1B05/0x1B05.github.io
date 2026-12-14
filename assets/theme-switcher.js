(function () {
  const switcher = document.querySelector(".theme-switcher");
  if (!switcher) {
    return;
  }

  const root = document.documentElement;
  const button = switcher.querySelector(".theme-switcher__button");
  const menu = switcher.querySelector(".theme-switcher__menu");
  const options = {
    light: menu.querySelector(".theme-switcher__option--light"),
    dark: menu.querySelector(".theme-switcher__option--dark"),
    system: menu.querySelector(".theme-switcher__option--system"),
  };

  function markSelected(theme) {
    Object.entries(options).forEach(([name, option]) => {
      option.classList.toggle("is-active", name === theme);
    });
  }

  function selectTheme(theme) {
    root.classList.toggle("theme-light", theme === "light");
    root.classList.toggle("theme-dark", theme === "dark");
    markSelected(theme);
    menu.classList.remove("is-open");
    button.setAttribute("aria-expanded", "false");

    try {
      if (theme === "system") {
        localStorage.removeItem("site-theme");
      } else {
        localStorage.setItem("site-theme", theme);
      }
    } catch (_) {
      /* Keep the selected theme for this page when storage is unavailable. */
    }
  }

  // theme-bootstrap.js has already applied the stored preference.
  const initialTheme = Object.keys(options).find((theme) =>
    root.classList.contains("theme-" + theme),
  );
  markSelected(initialTheme || "system");

  Object.entries(options).forEach(([theme, option]) => {
    option.addEventListener("click", function () {
      selectTheme(theme);
    });
  });
})();
