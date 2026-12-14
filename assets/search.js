(function () {
  const root = document.querySelector(".site-search");
  if (!root) {
    return;
  }

  const QUICK_RESULT_LIMIT = 5;
  const FULL_RESULT_LIMIT = 20;
  const input = root.querySelector(".site-search__input");
  const template = root.querySelector("#site-search-result-template");
  const labels = root.dataset;
  const sections = {
    docs: labels.searchSectionDocs,
    blog: labels.searchSectionBlog,
    about: labels.searchSectionAbout,
  };
  let pagefindPromise = null;

  function loadPagefind() {
    if (!pagefindPromise) {
      pagefindPromise = import("/pagefind/pagefind.js").then(async function (pagefind) {
        await pagefind.options({ baseUrl: "/" });
        await pagefind.init();
        return pagefind;
      });
    }

    return pagefindPromise;
  }

  async function fetchResults(query, limit, debounce) {
    const pagefind = await loadPagefind();
    const search = debounce
      ? await pagefind.debouncedSearch(query)
      : await pagefind.search(query);

    // Pagefind cancels a debounced search when a newer query arrives.
    if (search === null) {
      return null;
    }

    return Promise.all(search.results.slice(0, limit).map(function (entry) {
      return entry.data();
    }));
  }

  function renderResults(target, results) {
    target.textContent = "";

    results.forEach(function (result) {
      const fragment = template.content.cloneNode(true);
      const link = fragment.querySelector(".site-search-result");
      const title = fragment.querySelector(".site-search-result__title");
      const section = fragment.querySelector(".site-search-result__section");
      const locale = fragment.querySelector(".site-search-result__locale");
      const excerpt = fragment.querySelector(".site-search-result__excerpt");
      const [, language, sectionKey] = result.url.split("/");

      link.href = result.url;
      title.textContent = (result.meta && result.meta.title) || result.url;
      section.textContent = sections[sectionKey] || labels.searchSectionHome;
      locale.textContent = language === "zh" ? "中" : "EN";
      excerpt.innerHTML = result.excerpt || "";

      target.appendChild(fragment);
    });
  }

  function attachTopBarSearch() {
    const form = root.querySelector(".site-search__form");
    const dropdown = root.querySelector(".site-search__dropdown");
    const status = root.querySelector(".site-search__status");
    const results = root.querySelector(".site-search__results");
    let requestId = 0;

    async function runQuery() {
      const query = input.value.trim();
      const currentRequestId = ++requestId;
      dropdown.hidden = !query;
      results.textContent = "";
      status.textContent = query ? labels.searchLoadingLabel : "";
      if (!query) {
        return;
      }

      try {
        const fetched = await fetchResults(query, QUICK_RESULT_LIMIT, true);
        if (currentRequestId !== requestId || fetched === null) {
          return;
        }

        if (fetched.length === 0) {
          status.textContent = labels.searchEmptyLabel;
          return;
        }

        status.textContent = labels.searchResultsLabel;
        renderResults(results, fetched);
      } catch (_) {
        if (currentRequestId === requestId) {
          status.textContent = labels.searchErrorLabel;
        }
      }
    }

    form.addEventListener("submit", function (event) {
      event.preventDefault();
      const query = input.value.trim();
      if (query) {
        window.location.assign(form.action + "?q=" + encodeURIComponent(query));
      } else {
        dropdown.hidden = true;
      }
    });

    input.addEventListener("focus", function () {
      if (input.value.trim()) {
        runQuery();
      } else {
        loadPagefind().catch(function () {
          /* A search attempt will show the error to the reader. */
        });
      }
    });

    input.addEventListener("input", runQuery);

    document.addEventListener("click", function (event) {
      if (!root.contains(event.target)) {
        dropdown.hidden = true;
      }
    });
  }

  async function attachSearchPage(results) {
    const params = new URLSearchParams(window.location.search);
    const query = (params.get("q") || "").trim();
    const status = results.querySelector(".search-page__status");
    input.value = query;
    if (!query) {
      status.textContent = labels.searchHintLabel;
      return;
    }

    status.textContent = labels.searchLoadingLabel;
    try {
      const fetched = await fetchResults(query, FULL_RESULT_LIMIT, false);
      if (fetched.length === 0) {
        status.textContent = labels.searchEmptyLabel;
        return;
      }
      renderResults(results, fetched);
    } catch (_) {
      status.textContent = labels.searchErrorLabel;
    }
  }

  attachTopBarSearch();
  const searchPage = document.getElementById("search-results");
  if (searchPage) {
    attachSearchPage(searchPage);
  }
})();
