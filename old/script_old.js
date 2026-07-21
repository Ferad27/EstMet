const menuButton = document.querySelector(".menu-button");
const navWrap = document.querySelector(".nav-wrap");
const navLinks = document.querySelectorAll(".main-nav a");
const contactForm = document.querySelector(".contact-form");

const closeMenu = () => {
  navWrap.classList.remove("menu-open");
  menuButton.setAttribute("aria-expanded", "false");
  menuButton.textContent = "☰";
};

menuButton.addEventListener("click", () => {
  const open = navWrap.classList.toggle("menu-open");
  menuButton.setAttribute("aria-expanded", String(open));
  menuButton.textContent = open ? "✕" : "☰";
});

navLinks.forEach((link) => link.addEventListener("click", closeMenu));

document.addEventListener("click", (event) => {
  if (!navWrap.contains(event.target) && navWrap.classList.contains("menu-open")) {
    closeMenu();
  }
});

contactForm.addEventListener("submit", (event) => {
  event.preventDefault();
  contactForm.reset();
  alert("Запитването е подготвено. За реално изпращане е нужен backend или form услуга.");
});
