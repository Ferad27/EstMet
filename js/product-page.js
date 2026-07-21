const galleries = Array.from(document.querySelectorAll("[data-product-gallery]"));

galleries.forEach((gallery) => {
  const slides = Array.from(gallery.querySelectorAll("[data-gallery-slide]"));
  const mainImage = gallery.querySelector("[data-gallery-main]");
  const thumbButtons = Array.from(gallery.querySelectorAll("[data-gallery-thumb]"));
  const prevButton = gallery.querySelector("[data-gallery-prev]");
  const nextButton = gallery.querySelector("[data-gallery-next]");

  if (!slides.length || !mainImage) {
    return;
  }

  let activeIndex = 0;
  let timerId = null;

  const setActive = (index) => {
    activeIndex = (index + slides.length) % slides.length;
    const activeSlide = slides[activeIndex];
    const image = activeSlide.querySelector("img");

    if (image) {
      mainImage.src = image.src;
      mainImage.alt = image.alt || mainImage.alt;
    }

    thumbButtons.forEach((button, buttonIndex) => {
      button.classList.toggle("is-active", buttonIndex === activeIndex);
      button.setAttribute("aria-current", buttonIndex === activeIndex ? "true" : "false");
    });
  };

  const play = () => {
    if (slides.length <= 1) {
      return;
    }

    stop();
    timerId = window.setInterval(() => setActive(activeIndex + 1), 4500);
  };

  const stop = () => {
    if (timerId) {
      window.clearInterval(timerId);
      timerId = null;
    }
  };

  thumbButtons.forEach((button, index) => {
    button.addEventListener("click", () => {
      setActive(index);
      play();
    });
  });

  prevButton?.addEventListener("click", () => {
    setActive(activeIndex - 1);
    play();
  });

  nextButton?.addEventListener("click", () => {
    setActive(activeIndex + 1);
    play();
  });

  gallery.addEventListener("mouseenter", stop);
  gallery.addEventListener("mouseleave", play);
  gallery.addEventListener("focusin", stop);
  gallery.addEventListener("focusout", play);

  setActive(0);
  play();
});