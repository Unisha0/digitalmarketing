"""Static storage that serves site photos and videos from S3/CloudFront when MEDIA_CDN_URL is set.

CSS, JS and icons keep coming from the app server (hashed by WhiteNoise). Files under
main/images/ and main/videos/ are not on the server at all in that mode, so their URLs
must never go through the manifest lookup.
"""
from urllib.parse import quote

from django.conf import settings
from django.contrib.staticfiles.storage import StaticFilesStorage
from whitenoise.storage import CompressedManifestStaticFilesStorage

MEDIA_PREFIXES = ('main/images/', 'main/videos/')


def cdn_url(name):
    base = getattr(settings, 'MEDIA_CDN_URL', '')
    if base and name.lstrip('/').startswith(MEDIA_PREFIXES):
        return base.rstrip('/') + '/' + quote(name.lstrip('/'))
    return None


class _CdnMediaMixin:
    def url(self, name, *args, **kwargs):
        return cdn_url(name) or super().url(name, *args, **kwargs)


class CdnMediaStaticStorage(_CdnMediaMixin, CompressedManifestStaticFilesStorage):
    pass


class CdnMediaDevStorage(_CdnMediaMixin, StaticFilesStorage):
    pass
