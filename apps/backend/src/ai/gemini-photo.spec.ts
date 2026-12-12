import { mkdtempSync, rmSync, writeFileSync } from 'fs';
import { tmpdir } from 'os';
import { join } from 'path';
import { loadPhotoPart } from './gemini.provider';

describe('loadPhotoPart', () => {
  const originalFetch = global.fetch;
  const originalPhotosDir = process.env.PHOTOS_DIR;
  let dir: string;

  beforeEach(() => {
    dir = mkdtempSync(join(tmpdir(), 'pawlink-photo-'));
    process.env.PHOTOS_DIR = dir;
  });

  afterEach(() => {
    global.fetch = originalFetch;
    if (originalPhotosDir === undefined) delete process.env.PHOTOS_DIR;
    else process.env.PHOTOS_DIR = originalPhotosDir;
    rmSync(dir, { recursive: true, force: true });
    jest.restoreAllMocks();
  });

  it('falls back to the locally stored photo when the URL fetch fails', async () => {
    // Emulator uploads come back as http://10.0.2.2:4000/photos/<file>, which
    // the backend host itself usually cannot reach — but it stored the file.
    writeFileSync(join(dir, 'stored-dog.jpg'), 'fakejpegbytes');
    global.fetch = jest.fn().mockRejectedValue(new Error('fetch failed')) as never;

    const part = await loadPhotoPart(
      'http://10.0.2.2:4000/photos/stored-dog.jpg',
    );

    expect(part).toEqual({
      inlineData: {
        mimeType: 'image/jpeg',
        data: Buffer.from('fakejpegbytes').toString('base64'),
      },
    });
  });

  it('uses the fetched bytes when the URL is reachable', async () => {
    global.fetch = jest.fn().mockResolvedValue({
      ok: true,
      headers: { get: () => 'image/png' },
      arrayBuffer: async () => new TextEncoder().encode('pngbytes') as never,
    }) as never;

    const part = await loadPhotoPart('https://example.com/photos/dog.png');

    expect(part).toEqual({
      inlineData: {
        mimeType: 'image/png',
        data: Buffer.from('pngbytes').toString('base64'),
      },
    });
  });

  it('returns null when the fetch fails and no local file exists', async () => {
    global.fetch = jest.fn().mockRejectedValue(new Error('fetch failed')) as never;

    const part = await loadPhotoPart(
      'http://10.0.2.2:4000/photos/missing-dog.jpg',
    );

    expect(part).toBeNull();
  });
});
