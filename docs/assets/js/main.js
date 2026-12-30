(function () {
  'use strict';
  var root = document.body.dataset.root || '';
  var $ = function (s, c) { return (c || document).querySelector(s); };
  var $$ = function (s, c) { return Array.prototype.slice.call((c || document).querySelectorAll(s)); };

  /* Menu */
  var toggle = $('.menu-toggle');
  function setMenu(open) {
    document.documentElement.classList.toggle('menu-open', open);
    toggle.setAttribute('aria-expanded', open);
    toggle.setAttribute('aria-label', open ? '메뉴 닫기' : '메뉴 열기');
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

  /* Portfolio grid: masonry layout and category filter */
  var grid = $('.grid');
  if (grid) {
    var items = $$('.grid-item', grid);
    var layout = function () {
      var width = grid.clientWidth;
      var gap = window.innerWidth >= 768 ? 30 : 15;
      var count = window.innerWidth >= 992 ? 3 : window.innerWidth >= 768 ? 2 : 1;
      var col = (width - gap * (count - 1)) / count;
      var heights = [];
      for (var i = 0; i < count; i++) heights.push(0);
      items.forEach(function (item) {
        if (item.hidden) return;
        var img = $('img', item);
        var n = heights.indexOf(Math.min.apply(null, heights));
        item.style.width = col + 'px';
        item.style.transform = 'translate(' + n * (col + gap) + 'px,' + heights[n] + 'px)';
        heights[n] += col * img.getAttribute('height') / img.getAttribute('width') + gap;
      });
      grid.style.height = Math.max.apply(null, heights) - gap + 'px';
    };
    grid.classList.add('masonry');
    layout();
    window.addEventListener('resize', layout);
    window.addEventListener('load', layout);
    var links = $$('.filter a');
    links.forEach(function (link) {
      link.addEventListener('click', function (e) {
        if (e.ctrlKey || e.metaKey || e.shiftKey) return;
        e.preventDefault();
        var term = link.dataset.term;
        links.forEach(function (l) {
          l.classList.toggle('active', l === link);
          if (l === link) l.setAttribute('aria-current', 'true'); else l.removeAttribute('aria-current');
        });
        items.forEach(function (item) {
          item.hidden = term !== '*' && item.dataset.terms.split(' ').indexOf(term) < 0;
        });
        layout();
      });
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

  /* Lightbox */
  var zooms = $$('.zoom');
  if (zooms.length && window.HTMLDialogElement) {
    var box = document.createElement('dialog');
    box.className = 'lightbox';
    box.setAttribute('aria-label', '이미지 크게 보기');
    box.appendChild(document.createElement('img'));
    document.body.appendChild(box);
    box.addEventListener('click', function () { box.close(); });
    zooms.forEach(function (z) {
      z.addEventListener('click', function () {
        var img = $('img', z);
        box.firstChild.src = img.src;
        box.firstChild.alt = img.alt;
        box.showModal();
      });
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
      count.textContent = '검색어를 입력해 주세요.';
    } else {
      fetch(root + 'assets/search-index.json').then(function (r) {
        if (!r.ok) throw new Error(r.status);
        return r.json();
      }).then(function (index) {
        var words = query.toLowerCase().split(/\s+/);
        var found = index.filter(function (item) {
          var text = (item.title + ' ' + item.text).toLowerCase();
          return words.every(function (word) { return text.indexOf(word) >= 0; });
        });
        title.textContent = found.length + ' results for “' + query + '”';
        count.textContent = 'We have found ' + found.length + ' results with the word you searched.';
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
          more.textContent = 'Continue →';
          h.appendChild(a);
          text.appendChild(h);
          text.appendChild(more);
          row.appendChild(text);
          results.appendChild(row);
        });
      }).catch(function () {
        count.textContent = '검색 정보를 불러오지 못했습니다. 잠시 후 다시 시도해 주세요.';
      });
    }
  }
})();
