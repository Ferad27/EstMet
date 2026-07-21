function initProducts() {
  const searchInput = document.querySelector("[data-catalog-search]");
  const filterButtons = Array.from(document.querySelectorAll("[data-catalog-filter]"));
  const cards = Array.from(document.querySelectorAll("[data-product-card]"));
  const sections = Array.from(document.querySelectorAll("[data-catalog-section]"));
  const summary = document.querySelector("[data-catalog-summary]");
  const emptyState = document.querySelector("[data-catalog-empty]");

  if (!cards.length) {
    return false;
  }

  let activeFilter = "all";

  const updateSummary = (visibleCount) => {
    if (!summary) {
      return;
    }

    summary.textContent = visibleCount === 1
      ? "Показан е 1 продукт според избраните критерии."
      : `Показани са ${visibleCount} продукта според избраните критерии.`;
  };

  const applyFilter = () => {
    const query = (searchInput?.value || "").trim().toLowerCase();
    let visibleCount = 0;

    cards.forEach((card) => {
      const cardCategory = card.getAttribute("data-product-category") || "all";
      const haystack = (card.getAttribute("data-product-search") || "").toLowerCase();
      const matchesCategory = activeFilter === "all" || cardCategory === activeFilter;
      const matchesQuery = !query || haystack.includes(query);
      const visible = matchesCategory && matchesQuery;

      card.hidden = !visible;

      if (visible) {
        visibleCount += 1;
      }
    });

    sections.forEach((section) => {
      const visibleCards = section.querySelectorAll('[data-product-card]:not([hidden])');
      section.hidden = visibleCards.length === 0;
    });

    if (emptyState) {
      emptyState.classList.toggle("is-visible", visibleCount === 0);
    }

    updateSummary(visibleCount);
  };

  filterButtons.forEach((button) => {
    button.addEventListener("click", () => {
      activeFilter = button.getAttribute("data-catalog-filter") || "all";
      filterButtons.forEach((item) => item.classList.toggle("is-active", item === button));
      applyFilter();
    });
  });

  searchInput?.addEventListener("input", applyFilter);

  applyFilter();
  return true;
}

if (document.readyState === "loading") {
  document.addEventListener("DOMContentLoaded", initProducts);
} else {
  initProducts();
}