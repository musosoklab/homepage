(function () {
  'use strict';
  var root = document.body.dataset.root || '';
  var en = document.documentElement.lang === 'en';
  var $ = function (s, c) { return (c || document).querySelector(s); };
  var $$ = function (s, c) { return Array.prototype.slice.call((c || document).querySelectorAll(s)); };

  /* Menu */
  var toggle = $('.menu-toggle');
  function setMenu(open) {
    document.documentElement.classList.toggle('menu-open', open);
    toggle.setAttribute('aria-expanded', open);
    toggle.setAttribute('aria-label', open ? (en ? 'Close menu' : '메뉴 닫기') : (en ? 'Open menu' : '메뉴 열기'));
  }
  toggle.addEventListener('click', function () {
    setMenu(!document.documentElement.classList.contains('menu-open'));
  });
  document.addEventListener('keydown', function (e) { if (e.key === 'Escape') setMenu(false); });

  /* Header search: the first click opens the field, the next one submits */
  var search = $('.header-search');
  search.addEventListener('submit', function (e) {
    var input = $('input', search);
    if (!input.value.trim()) {
      e.preventDefault();
      search.classList.toggle('open');
      if (search.classList.contains('open')) input.focus(); else input.blur();
    }
  });

  /* Portfolio list: category filter and photo of the row under the mouse */
  var index = $('.index');
  if (index) {
    var links = $$('.filter a', index), preview = $('.preview', index);
    links.forEach(function (link) {
      link.addEventListener('click', function (e) {
        if (e.ctrlKey || e.metaKey || e.shiftKey) return;
        e.preventDefault();
        var term = link.dataset.term;
        links.forEach(function (l) {
          l.classList.toggle('active', l === link);
          if (l === link) l.setAttribute('aria-current', 'true'); else l.removeAttribute('aria-current');
        });
        $$('.years section', index).forEach(function (section) {
          var rows = $$('li', section);
          rows.forEach(function (row) {
            row.hidden = term !== '*' && row.dataset.terms.split(' ').indexOf(term) < 0;
          });
          section.hidden = rows.every(function (row) { return row.hidden; });
        });
        preview.hidden = true;
      });
    });
    $$('.years a', index).forEach(function (a) {
      var show = function () {
        var img = $('img', a);
        preview.width = img.getAttribute('width');
        preview.height = img.getAttribute('height');
        preview.src = img.src;
        preview.hidden = false;
      };
      a.addEventListener('mouseenter', show);
      a.addEventListener('focus', show);
    });
  }
  /* Image slider */
  $$('.slider').forEach(function (slider) {
    var slides = $$('.zoom', slider), at = 0;
    function go(step) {
      slides[at].classList.remove('current');
      at = (at + step + slides.length) % slides.length;
      slides[at].classList.add('current');
    }
    $('.prev', slider).addEventListener('click', function () { go(-1); });
    $('.next', slider).addEventListener('click', function () { go(1); });
  });

  /* Lightbox: previous and next with the arrows, the arrow keys or a swipe */
  var zooms = $$('.zoom');
  if (zooms.length && window.HTMLDialogElement) {
    var box = document.createElement('dialog');
    box.className = 'lightbox';
    box.setAttribute('aria-label', en ? 'Large image' : '이미지 크게 보기');
    box.innerHTML = '<img alt="">' +
      '<button type="button" class="slider-arrow prev" aria-label="' + (en ? 'Previous image' : '이전 이미지') + '"><svg class="icon" viewBox="0 0 36 24" aria-hidden="true"><path d="M35 12H2M12 2 2 12l10 10"/></svg></button>' +
      '<button type="button" class="slider-arrow next" aria-label="' + (en ? 'Next image' : '다음 이미지') + '"><svg class="icon" viewBox="0 0 36 24" aria-hidden="true"><path d="M1 12h33M24 2l10 10-10 10"/></svg></button>' +
      '<p class="count" aria-live="polite"></p>';
    document.body.appendChild(box);
    var shown = 0, big = $('img', box), touchX = null;
    var show = function (n) {
      shown = (n + zooms.length) % zooms.length;
      var img = $('img', zooms[shown]);
      big.src = zooms[shown].dataset.full || img.src;
      big.alt = img.alt;
      $('.count', box).textContent = (shown + 1) + ' / ' + zooms.length;
    };
    if (zooms.length < 2) $$('.slider-arrow, .count', box).forEach(function (e) { e.hidden = true; });
    $('.prev', box).addEventListener('click', function (e) { e.stopPropagation(); show(shown - 1); });
    $('.next', box).addEventListener('click', function (e) { e.stopPropagation(); show(shown + 1); });
    box.addEventListener('click', function () { box.close(); });
    box.addEventListener('keydown', function (e) {
      if (e.key === 'ArrowLeft') show(shown - 1);
      if (e.key === 'ArrowRight') show(shown + 1);
    });
    box.addEventListener('touchstart', function (e) { touchX = e.touches.length === 1 ? e.touches[0].clientX : null; }, { passive: true });
    box.addEventListener('touchend', function (e) {
      if (touchX === null) return;
      var dx = e.changedTouches[0].clientX - touchX;
      if (Math.abs(dx) > 50) { e.preventDefault(); show(shown + (dx < 0 ? 1 : -1)); }
      touchX = null;
    });
    zooms.forEach(function (z, n) {
      z.addEventListener('click', function () { show(n); box.showModal(); });
    });
  }
  /* Contact: typed greeting */
  var typed = $('.typed');
  if (typed && !window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
    var words = JSON.parse(typed.dataset.strings), w = 0, n = 0, back = false;
    typed.textContent = '';
    (function tick() {
      var word = words[w], wait = back ? 30 : 60;
      n += back ? -1 : 1;
      typed.textContent = word.slice(0, n);
      if (!back && n === word.length) {
        if (w === words.length - 1) return;
        back = true;
        wait = 500;
      } else if (back && n === 0) {
        back = false;
        w++;
      }
      setTimeout(tick, wait);
    })();
  }

  /* Search page */
  var results = $('#search-results');
  if (results) {
    var query = (new URLSearchParams(location.search).get('s') || '').trim();
    var title = $('#search-title'), count = $('#search-count');
    if (!query) {
      count.textContent = en ? 'Please enter a search word.' : '검색어를 입력해 주세요.';
    } else {
      fetch(root + (en ? 'assets/search-index-en.json' : 'assets/search-index.json')).then(function (r) {
        if (!r.ok) throw new Error(r.status);
        return r.json();
      }).then(function (index) {
        var words = query.toLowerCase().split(/\s+/);
        var found = index.filter(function (item) {
          var text = (item.title + ' ' + item.text).toLowerCase();
          return words.every(function (word) { return text.indexOf(word) >= 0; });
        });
        title.textContent = en ? found.length + ' results for “' + query + '”' : '“' + query + '” 검색 결과 ' + found.length + '건';
        count.textContent = found.length ? '' : (en ? 'Please try another word.' : '다른 검색어로 찾아 보세요.');
        found.forEach(function (item) {
          var row = document.createElement('article'), text = document.createElement('div');
          var h = document.createElement('h2'), a = document.createElement('a'), more = document.createElement('a');
          row.className = 'result';
          if (item.thumb) {
            var img = document.createElement('img');
            img.className = 'result-thumb';
            img.src = root + item.thumb;
            img.alt = '';
            img.loading = 'lazy';
            row.appendChild(img);
          }
          a.href = more.href = root + item.url;
          a.textContent = item.title;
          more.className = 'continue';
          more.textContent = en ? 'Continue →' : '더 보기 →';
          h.appendChild(a);
          text.appendChild(h);
          text.appendChild(more);
          row.appendChild(text);
          results.appendChild(row);
        });
      }).catch(function () {
        count.textContent = en ? 'The search could not be loaded. Please try again later.' : '검색 정보를 불러오지 못했습니다. 잠시 후 다시 시도해 주세요.';
      });
    }
  }
})();
