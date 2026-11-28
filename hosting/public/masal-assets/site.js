"use strict";
const select = (query, scope = document) => scope.querySelector(query);
const dialog = select("#reader");
const panel = select("#panel");
const menu = select(".menu");
const navigation = select("#nav");
const motionButton = select("#motion");
const motionPreference = matchMedia("(prefers-reduced-motion: reduce)");
let pausedByVisitor = false;
let book;
let pageNumber = 0;

function icon(name) {
  return '<svg aria-hidden="true"><use href="#' + name + '"/></svg>';
}
function make(tag, className, text) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text !== undefined) node.textContent = text;
  return node;
}
function action(text, className, callback) {
  const button = make("button", className, text);
  button.addEventListener("click", callback);
  return button;
}
function art(file, alt = "") {
  const img = new Image();
  img.src = storyArt[file];
  img.alt = alt;
  return img;
}
function setMenu(open) {
  navigation.classList.toggle("open", open);
  menu.setAttribute("aria-expanded", String(open));
  menu.setAttribute("aria-label", open ? "Menüyü kapat" : "Menüyü aç");
  menu.innerHTML = icon(open ? "close" : "menu");
}
menu.addEventListener("click", () =>
  setMenu(!navigation.classList.contains("open")),
);
navigation.addEventListener("click", () => setMenu(false));
document.addEventListener("keydown", (event) => {
  if (event.key === "Escape" && navigation.classList.contains("open")) {
    setMenu(false);
    menu.focus();
  }
});
function applyMotion() {
  const reduced = motionPreference.matches;
  const paused = reduced || pausedByVisitor;
  document.documentElement.classList.toggle("paused", paused);
  motionButton.disabled = reduced;
  motionButton.setAttribute("aria-pressed", String(paused));
  const label = reduced
    ? "Sistem ayarınıza göre hareket azaltıldı"
    : paused
      ? "Animasyonları oynat"
      : "Animasyonları duraklat";
  motionButton.setAttribute("aria-label", label);
  motionButton.title = label;
  motionButton.innerHTML = icon(paused ? "play" : "soundoff");
}
motionButton.addEventListener("click", () => {
  pausedByVisitor = !pausedByVisitor;
  applyMotion();
});
motionPreference.addEventListener("change", applyMotion);
applyMotion();
const fireflies = select(".fireflies");
for (let index = 0; index < 24; index++) {
  const dot = make("i");
  dot.style.setProperty("--x", ((index * 37) % 99) + "%");
  dot.style.setProperty("--y", ((index * 23) % 92) + "%");
  dot.style.setProperty("--t", 5 + (index % 5) + "s");
  dot.style.setProperty("--d", -index * 0.7 + "s");
  fireflies.append(dot);
}

function show(content) {
  panel.replaceChildren(content);
  if (!dialog.open) dialog.showModal();
  dialog.scrollTop = 0;
  const heading = select("#dialog-title", panel);
  heading.tabIndex = -1;
  heading.focus({ preventScroll: true });
}
function heading(text) {
  const el = make("h2", "", text);
  el.id = "dialog-title";
  return el;
}
function start(mode = "adventure") {
  setMenu(false);
  const section = make("section", "setup");
  section.append(
    make("p", "kicker", "Üç sayfalık örnek masal"),
    heading("Masalında kimler olsun?"),
  );
  const form = make("form");
  form.innerHTML =
    '<label>Masal dünyan<select name="world"></select></label><label>Kahramanın takma adı<input name="hero" placeholder="Deniz" maxlength="24" autocomplete="off"></label><label>Masal arkadaşın<select name="friend"><option>Tilki Kıpır</option><option>Tavşan Yonca</option><option>Baykuş Bilge</option></select></label><button class="btn purple" type="submit">Masalımı aç</button>';
  for (const [key, world] of Object.entries(storyWorlds))
    form.elements.world.add(new Option(world.label, key));
  form.elements.world.value = mode;
  form.addEventListener("submit", (event) => {
    event.preventDefault();
    const world = storyWorlds[form.elements.world.value];
    const names = {
      hero: form.elements.hero.value.trim() || "Deniz",
      friend: form.elements.friend.value,
    };
    openBook({
      title: world.title,
      label: world.label,
      pages: world.pages.map(([art, text]) => ({
        art,
        text: text.replace(/\{(hero|friend)\}/g, (_, key) => names[key]),
      })),
    });
  });
  section.append(form);
  show(section);
}
function openBook(nextBook) {
  book = nextBook;
  pageNumber = 0;
  renderPage();
}
function renderPage() {
  const page = book.pages[pageNumber];
  const section = make("article", "page");
  const title = heading(book.title);
  const position = "Sayfa " + (pageNumber + 1) + " / " + book.pages.length;
  title.setAttribute("aria-label", book.title + ", " + position);
  const picture = art(page.art);
  picture.className = "page-img";
  section.append(
    make("p", "kicker", book.label + " · " + position),
    title,
    picture,
    make("p", "story-text", page.text),
  );
  let touchStart;
  picture.addEventListener(
    "touchstart",
    (event) => {
      const touch = event.touches[0];
      touchStart =
        event.touches.length === 1 ? [touch.clientX, touch.clientY] : undefined;
    },
    { passive: true },
  );
  picture.addEventListener(
    "touchend",
    (event) => {
      if (!touchStart || event.touches.length) return;
      const touch = event.changedTouches[0];
      const dx = touch.clientX - touchStart[0];
      const dy = touch.clientY - touchStart[1];
      touchStart = undefined;
      if (Math.abs(dx) < 55 || Math.abs(dx) < Math.abs(dy) * 1.5) return;
      const next = pageNumber + (dx < 0 ? 1 : -1);
      if (next >= 0 && next < book.pages.length) {
        pageNumber = next;
        renderPage();
      }
    },
    { passive: true },
  );
  const controls = make("div", "turns");
  const previous = action("Önceki sayfa", "btn secondary", () => {
    pageNumber--;
    renderPage();
  });
  previous.disabled = pageNumber === 0;
  const isLast = pageNumber === book.pages.length - 1;
  controls.append(
    previous,
    action(isLast ? "Masalı bitir" : "Sayfayı çevir", "btn purple", () => {
      if (isLast) finishBook();
      else {
        pageNumber++;
        renderPage();
      }
    }),
  );
  section.append(controls);
  show(section);
}
function finishBook() {
  const section = make("section", "ending");
  section.append(
    art("ragi-wave"),
    heading("Gökten üç elma düştü…"),
    make(
      "p",
      "",
      "“" + book.title + "” burada bitti. En çok hangi sayfasını sevdin?",
    ),
  );
  section.append(
    action("Tekrar oku", "btn secondary", () => openBook(book)),
    action("Kitaplığa dön", "btn purple", () => {
      dialog.close();
      location.hash = "kitaplik";
      select("#shelf button").focus({ preventScroll: true });
      select("#kitaplik").scrollIntoView();
    }),
  );
  show(section);
}
select("#exit").addEventListener("click", () => dialog.close());
dialog.addEventListener("close", () => {
  panel.replaceChildren();
  book = undefined;
});
dialog.addEventListener("click", (event) => {
  if (event.target !== dialog) return;
  const r = dialog.getBoundingClientRect();
  if (
    event.clientX < r.left ||
    event.clientX > r.right ||
    event.clientY < r.top ||
    event.clientY > r.bottom
  )
    dialog.close();
});
document
  .querySelectorAll("[data-start]")
  .forEach((button) => button.addEventListener("click", () => start()));
document
  .querySelectorAll("[data-mode]")
  .forEach((button) =>
    button.addEventListener("click", () => start(button.dataset.mode)),
  );
for (const original of originals) {
  const tile = action("", "book-card", () =>
    openBook({ ...original, label: "MagicPaper Originals" }),
  );
  const cover = make("span", "cover-wrap");
  const img = art(original.id + "-cover");
  img.loading = "lazy";
  cover.append(img);
  tile.append(
    cover,
    make("strong", "", original.title),
    make("span", "meta", original.age + " yaş · " + original.minutes + " dk"),
  );
  select("#shelf").append(tile);
}

const screenDescriptions = {
  home: {
    title: "Ana sayfa",
    alt: "MagicPaper ana sayfasında İrem için masal önerisi ve okumaya devam düğmesi",
  },
  tales: {
    title: "Masallar",
    alt: "Masallar ekranında öne çıkan Kırmızı Başlıklı Kız ve hikâye rafları",
  },
  library: {
    title: "Kitaplık",
    alt: "Kitaplık ekranında filtreler, okumaya devam alanı ve kişisel kitap rafı",
  },
};
const screenButtons = document.querySelectorAll("[data-screen]");
const screenImage = select("#screen-image");
let screenTransition;
for (const button of screenButtons) {
  button.addEventListener("click", () => {
    if (button.getAttribute("aria-pressed") === "true") return;
    const key = button.dataset.screen;
    for (const item of screenButtons)
      item.setAttribute("aria-pressed", String(item === button));
    screenImage.src = storyArt["screen-" + key];
    screenImage.alt = screenDescriptions[key].alt;
    select("#screen-caption").textContent =
      "iPhone · " + screenDescriptions[key].title;
    screenTransition?.cancel();
    if (
      !document.documentElement.classList.contains("paused") &&
      screenImage.animate
    ) {
      screenTransition = screenImage.animate(
        [
          { opacity: 0.3, transform: "translateX(5px)" },
          { opacity: 1, transform: "none" },
        ],
        { duration: 260, easing: "ease-out" },
      );
    }
  });
}
const hotspots = document.querySelectorAll("[data-note]");
const sceneNote = select("#scene-note");
function closeSceneNote() {
  sceneNote.hidden = true;
  for (const spot of hotspots) spot.setAttribute("aria-expanded", "false");
}
for (const spot of hotspots) {
  spot.addEventListener("click", () => {
    const open = spot.getAttribute("aria-expanded") !== "true";
    closeSceneNote();
    if (open) {
      spot.setAttribute("aria-expanded", "true");
      sceneNote.textContent = spot.dataset.note;
      sceneNote.hidden = false;
    }
  });
}
document.addEventListener("keydown", (event) => {
  if (event.key === "Escape") closeSceneNote();
});
document.addEventListener("click", (event) => {
  if (!event.target.closest(".hero-art")) closeSceneNote();
});

const heroArt = select(".hero-art");
if (matchMedia("(hover: hover) and (pointer: fine)").matches) {
  heroArt.addEventListener("pointermove", (event) => {
    if (document.documentElement.classList.contains("paused")) return;
    const bounds = heroArt.getBoundingClientRect();
    heroArt.style.setProperty(
      "--px",
      ((event.clientX - bounds.left) / bounds.width) * 9 - 4.5 + "px",
    );
    heroArt.style.setProperty(
      "--py",
      ((event.clientY - bounds.top) / bounds.height) * 7 - 3.5 + "px",
    );
  });
  heroArt.addEventListener("pointerleave", () => {
    heroArt.style.removeProperty("--px");
    heroArt.style.removeProperty("--py");
  });
}
if ("IntersectionObserver" in window) {
  const observer = new IntersectionObserver(
    (entries) => {
      for (const entry of entries) {
        if (!entry.isIntersecting) continue;
        entry.target.classList.add("appeared");
        observer.unobserve(entry.target);
      }
    },
    { threshold: 0.12 },
  );
  document
    .querySelectorAll(
      ".section-heading,.device-stage,.world,.book-card,.invest-layout,.access-copy",
    )
    .forEach((node) => observer.observe(node));
}
