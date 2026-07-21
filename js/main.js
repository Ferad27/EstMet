document.documentElement.classList.add("js");

const header = document.querySelector(".site-header");
const menuButton = document.querySelector(".nav-toggle");
const nav = document.querySelector(".site-nav");
const contactForm = document.querySelector(".contact-form");

const closeMenu = () => {
  if (!header || !menuButton) {
    return;
  }

  header.classList.remove("site-header--open");
  menuButton.setAttribute("aria-expanded", "false");
};

if (header && menuButton && nav) {
  menuButton.addEventListener("click", () => {
    const isOpen = header.classList.toggle("site-header--open");
    menuButton.setAttribute("aria-expanded", String(isOpen));
  });

  nav.addEventListener("click", (event) => {
    if (event.target.closest("a")) {
      closeMenu();
    }
  });

  document.addEventListener("click", (event) => {
    if (header.classList.contains("site-header--open") && !header.contains(event.target)) {
      closeMenu();
    }
  });

  document.addEventListener("keydown", (event) => {
    if (event.key === "Escape") {
      closeMenu();
    }
  });
}

if (contactForm) {
  contactForm.addEventListener("submit", (event) => {
    event.preventDefault();
    contactForm.reset();
    window.alert("Запитването е подготвено. За реално изпращане е нужен backend или form услуга.");
  });
}