from yt_dlp.extractor.twitter import TwitterIE
from yt_dlp.utils import ExtractorError, int_or_none, traverse_obj, url_or_none


class TwitterVxIE(TwitterIE, plugin_name='vx'):
    """Fall back to api.vxtwitter.com when X hides a tweet from logged-out requests.

    X answers guest-token requests for tweets marked sensitive with a bare
    TweetTombstone, so the built-in extractor finds no media. vxtwitter fetches
    those tweets with an authenticated session; its response is converted into
    the legacy status shape TwitterIE._real_extract already understands, which
    keeps titles, /video/N selection, playlists and archive ids unchanged.
    """

    _VX_API = 'https://api.vxtwitter.com/i/status/{}'

    def _extract_status(self, twid):
        try:
            status = super()._extract_status(twid)
        except ExtractorError as e:
            if not e.expected:
                raise
            self.report_warning(f'{e.orig_msg}; trying vxtwitter', twid)
            return self._vx_status(twid, e)
        if status.get('id_str') or status.get('full_text') or status.get('text'):
            return status
        self.report_warning('X returned no tweet data (likely marked sensitive); trying vxtwitter', twid)
        return self._vx_status(twid)

    def _vx_status(self, twid, original_error=None):
        data = self._download_json(
            self._VX_API.format(twid), twid, 'Downloading vxtwitter JSON', fatal=original_error is None)
        if not data or not data.get('tweetID'):
            if original_error:
                raise original_error
            raise ExtractorError('Tweet is unavailable, even through vxtwitter', expected=True)
        data = data.get('retweet') or data
        status = self._vx_to_legacy(data)
        if qrt := data.get('qrt'):
            status['quoted_status'] = self._vx_to_legacy(qrt)
        return status

    def _vx_to_legacy(self, data):
        media = []
        for item in traverse_obj(data, ('media_extended', lambda _, v: url_or_none(v['url']))):
            kind = item.get('type')
            entry = {
                'id_str': item.get('id_str'),
                'type': {'gif': 'animated_gif', 'image': 'photo'}.get(kind, kind),
                'media_url_https': item.get('thumbnail_url') or (item['url'] if kind == 'image' else None),
                'original_info': item.get('size') or {},
            }
            if kind in ('video', 'gif'):
                entry['video_info'] = {
                    'duration_millis': item.get('duration_millis'),
                    'variants': [{'content_type': 'video/mp4', 'url': item['url']}],
                }
            media.append(entry)

        return {
            'id_str': data.get('tweetID'),
            'full_text': data.get('text') or '',
            'created_at': data.get('date'),
            'possibly_sensitive': data.get('possibly_sensitive'),
            'favorite_count': int_or_none(data.get('likes')),
            'retweet_count': int_or_none(data.get('retweets')),
            'reply_count': int_or_none(data.get('replies')),
            'user': {
                'name': data.get('user_name'),
                'screen_name': data.get('user_screen_name'),
            },
            'entities': {'hashtags': [{'text': tag} for tag in data.get('hashtags') or []]},
            'extended_entities': {'media': media},
        }
