#!/usr/bin/env python3
"""Run with python3 scripts/test-site.py; standard library only."""
from html.parser import HTMLParser
from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[1]


class WebsitePaletteTests(unittest.TestCase):
    """Changing any CSS ink/fill pair below to low contrast must fail."""

    def test_website_palette_in_both_appearances(self):
        css = (ROOT / 'site/style.css').read_text()
        palettes = re.findall(r':root\s*\{([^}]+)\}', css)
        self.assertEqual(len(palettes), 2, 'Light and dark palettes are required')
        def luminance(color):
            channels = [int(color[i:i+2], 16) / 255 for i in (1, 3, 5)]
            linear = [c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4 for c in channels]
            return sum(c * w for c, w in zip(linear, (.2126, .7152, .0722)))
        for palette in palettes:
            colors = dict(re.findall(r'--([\w-]+):\s*(#[0-9a-fA-F]{6})', palette))
            for ink, background, minimum in [
                ('text', 'bg', 4.5), ('muted', 'bg', 4.5), ('link', 'bg', 4.5),
                ('text', 'surface', 4.5), ('muted', 'surface', 4.5), ('link', 'surface', 4.5),
                ('button-text', 'button', 4.5), ('button', 'bg', 3),
                ('border', 'bg', 3), ('border', 'surface', 3),
            ]:
                with self.subTest(ink=ink, background=background, palette=colors):
                    values = sorted([luminance(colors[ink]), luminance(colors[background])])
                    self.assertGreaterEqual((values[1] + .05) / (values[0] + .05), minimum)


class Document(HTMLParser):
    """Read actual elements once, keeping comments out of every link and outline check."""

    def __init__(self, html):
        super().__init__()
        self.tags = {}
        self.ids = set()
        self.title = ''
        self.in_title = False
        self.sections = {}
        self.current_section = None
        self.links = []
        self.assets = []
        self.feed(html)
        self.close()

    def named(self, tag):
        return self.tags.get(tag, [])

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        self.tags.setdefault(tag, []).append(attrs)
        if 'id' in attrs:
            identifier = attrs['id']
            if not identifier or identifier in self.ids:
                raise ValueError(f'Empty or duplicate id on <{tag}>: {identifier!r}')
            self.ids.add(identifier)
        if tag in ('a', 'link', 'img'):
            key = 'src' if tag == 'img' else 'href'
            target = (attrs.get(key) or '').strip()
            if not target:
                raise ValueError(f'Missing {key} on <{tag}>')
            (self.links if tag == 'a' else self.assets).append(target)
        if tag == 'title':
            self.in_title = True
        elif tag == 'h2':
            self.current_section = attrs.get('id')

    def handle_endtag(self, tag):
        if tag == 'title':
            self.in_title = False

    def handle_data(self, data):
        if self.in_title:
            self.title += data
        if self.current_section:
            self.sections.setdefault(self.current_section, []).append(data)

    def section_text(self, identifier):
        return ' '.join(''.join(self.sections[identifier]).split())


class SiteTests(unittest.TestCase):
    """Removing a target or adding a remote asset/script must fail."""

    @classmethod
    def setUpClass(cls):
        cls.pages = {path: Document(path.read_text()) for path in (ROOT / 'site').rglob('*.html')}

    def test_links_must_have_destinations_and_skip_targets_must_be_unique(self):
        for html in ('<a href="">Jump</a>', '<img alt="">', '<link rel="stylesheet">',
                     '<main id="start"></main><p id="start">More</p>'):
            with self.subTest(html=html):
                with self.assertRaises(ValueError):
                    Document(html)
        page = Document('<!-- <a href="#missing">Jump</a> --><a href="#start">Go</a><main id="start"></main>')
        self.assertEqual(page.links, ['#start'])
        self.assertEqual(page.ids, {'start'})

    def test_the_accessibility_page_explains_the_fixed_speed_choices(self):
        speech = self.pages[ROOT / 'site/accessibility/index.html'].section_text('speech')
        self.assertIn('seven speeds', speech)
        self.assertIn('60% to 120%', speech)

    def test_get_attention_placement_follows_the_window(self):
        section = self.pages[ROOT / 'site/accessibility/index.html'].section_text('get-attention')
        self.assertIn('narrow windows', section)
        self.assertIn('wide windows', section)
        self.assertNotIn('on an iPad', section)

    def test_links_and_assets_remain_local_and_resolve(self):
        css = (ROOT / 'site/style.css').read_text()
        self.assertNotRegex(css, r'@import|url\(')
        for path, doc in self.pages.items():
            self.assertFalse(doc.named('script'), path)
            for link in doc.assets + doc.links:
                if link.startswith(('https:', 'mailto:')):
                    self.assertNotIn(link, doc.assets, 'No third-party assets')
                    continue
                target, _, anchor = link.partition('#')
                resolved = path.parent / target if target else path
                if resolved.is_dir():
                    resolved /= 'index.html'
                self.assertTrue(resolved.is_file(), link)
                if anchor:
                    self.assertIn(anchor, self.pages[resolved.resolve()].ids, link)

    def test_hero_download_stays_below_400_kib(self):
        """Replacing the optimized hero with the original large PNG fails."""
        image = self.pages[ROOT / "site/index.html"].named("img")[0]["src"]
        self.assertLess((ROOT / "site" / image).stat().st_size, 400 * 1024)

    def test_development_status_and_support_are_visible(self):
        html = (ROOT / 'site/index.html').read_text()
        self.assertIn('In development for iPhone and iPad.', html)
        self.assertRegex(html, r'href="mailto:[^"]+"')
        self.assertIn('This address is not for emergencies.', html)
        self.assertNotRegex(html.lower(), r'\b(free|paid)\b')

    def test_no_page_states_a_price(self):
        """docs/DECISIONS.md, "Price not decided": "free", "paid" or an
        amount such as $4.99 on any page fails."""
        for path in (ROOT / 'site').rglob('*.html'):
            with self.subTest(page=path.relative_to(ROOT)):
                self.assertNotRegex(path.read_text().lower(),
                                    r'\b(free|paid)\b|[$\u20ac\u00a3\u00a5]\s*\d|\b\d+([.,]\d+)?\s*(usd|eur|gbp)\b')

    def test_every_page_links_to_the_accessibility_page(self):
        """The App Store's Accessibility URL; dropping a page's link, or
        moving it out of a real href (data-href), fails."""
        target = ROOT / 'site/accessibility/index.html'
        self.assertTrue(target.is_file(), 'site/accessibility/index.html is missing')
        for path, doc in self.pages.items():
            resolved = set()
            for link in doc.links:
                # A link within the page is not a way to reach it.
                if link.startswith(('#', 'https:', 'mailto:')) or not link:
                    continue
                page = (path.parent / link.partition('#')[0]).resolve()
                resolved.add(page / 'index.html' if page.is_dir() else page)
            with self.subTest(page=path.relative_to(ROOT)):
                self.assertIn(target.resolve(), resolved)

    def test_every_page_is_one_titled_document_with_a_way_past_the_header(self):
        """A page without a language, a title, one h1, a main or a skip link
        fails, and so does one whose only skip link is inside a comment."""
        for path, doc in self.pages.items():
            skips = [a['href'][1:] for a in doc.named('a')
                     if 'skip' in (a.get('class') or '').split()
                     and (a.get('href') or '').startswith('#')]
            with self.subTest(page=path.relative_to(ROOT)):
                self.assertEqual([a.get('lang') for a in doc.named('html')], ['en'])
                self.assertEqual(len(doc.named('title')), 1)
                self.assertTrue(doc.title.strip(), 'no title')
                self.assertTrue(all('alt' in img for img in doc.named('img')), 'missing alt text')
                self.assertIn('viewport', [a.get('name') for a in doc.named('meta')])
                self.assertEqual(len(doc.named('h1')), 1)
                self.assertEqual(len(doc.named('main')), 1)
                self.assertEqual(len(skips), 1, 'no skip link')
                self.assertEqual(doc.named('main')[0].get('id'), skips[0])
                self.assertEqual(doc.named('main')[0].get('tabindex'), '-1')


if __name__ == '__main__':
    unittest.main()
