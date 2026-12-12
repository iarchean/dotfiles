import html
import re
from urllib.parse import urljoin, urlsplit

from yt_dlp.extractor.common import InfoExtractor
from yt_dlp.utils import ExtractorError


class JableIE(InfoExtractor):
    IE_NAME = 'jable'
    _VALID_URL = r'https?://(?:www\.)?jable\.tv/videos/(?P<id>[\w-]+)(?:[/?#]|$)'
    _ORIGIN = 'https://jable.tv'
    _PLAYLIST_RE = r'''\bhlsUrl\s*=\s*(?P<quote>["'])(?P<url>[^"'\r\n]+)(?P=quote)'''

    def _real_extract(self, url):
        video_id = self._match_id(url)
        webpage = self._download_webpage(url, video_id, impersonate=True)
        playlist = self._search_regex(self._PLAYLIST_RE, webpage, 'HLS URL', group='url')
        playlist = urljoin(url, html.unescape(
            re.sub(r'\\(?:u0026|x26)', '&', playlist.replace(r'\/', '/'), flags=re.I)))
        parsed = urlsplit(playlist)
        if parsed.scheme not in ('http', 'https') or not parsed.path.lower().endswith('.m3u8'):
            raise ExtractorError('The page did not expose a valid HLS playlist', expected=True)
        headers = {'Origin': self._ORIGIN, 'Referer': f'{self._ORIGIN}/'}
        formats, subtitles = self._extract_m3u8_formats_and_subtitles(
            playlist, video_id, 'mp4', headers=headers)
        title = self._og_search_title(webpage, default=None) or video_id.upper()
        title = re.sub(r'\s*[|｜\-–—]\s*Jable(?:\.TV)?\b.*$', '', title, flags=re.I).strip()
        return {
            'id': video_id,
            'title': title or video_id.upper(),
            'thumbnail': self._og_search_thumbnail(webpage, default=None),
            'formats': formats,
            'subtitles': subtitles,
            'http_headers': headers,
        }
