import { Injectable, Logger, OnModuleInit } from '@nestjs/common';
import { mkdirSync } from 'node:fs';
import { writeFile } from 'node:fs/promises';
import { randomUUID } from 'node:crypto';
import { extname, join, resolve } from 'node:path';
import { ApiError } from '../common/filters/http-exception.filter';
import { MAX_UPLOAD_BYTES, type UploadedFile } from './uploads.service';

/** The formats a phone camera and a browser canvas produce. */
const EXTENSION: Record<string, string> = {
  'image/jpeg': '.jpg',
  'image/jpg': '.jpg',
  'image/png': '.png',
  'image/webp': '.webp',
  'image/heic': '.heic',
  'image/heif': '.heif',
};

/**
 * Where the photos live: `apps/Photos` (next to `apps/backend`, inside the
 * repo), overridable with `PHOTOS_DIR`.
 *
 * Deliberately outside `dist/`, so a rebuild cannot wipe user content.
 */
export function photosDirectory(): string {
  return resolve(process.env.PHOTOS_DIR ?? join(__dirname, '../../../Photos'));
}

/**
 * Local photo storage, the Cloudinary-free path.
 *
 * The bytes stay on this machine and the API serves them under `/photos`.
 * The EXIF/dHash probe still runs first, so the trust pipeline sees exactly
 * what a Cloudinary-backed deployment would give it.
 */
@Injectable()
export class LocalStorageService implements OnModuleInit {
  private readonly logger = new Logger(LocalStorageService.name);

  readonly directory = photosDirectory();
  readonly publicPrefix = '/photos';

  onModuleInit(): void {
    mkdirSync(this.directory, { recursive: true });
    this.logger.log(`Photos stored on disk: ${this.directory}`);
  }

  isConfigured(): boolean {
    return true;
  }

  /** Writes the original bytes; returns the path the API serves them from. */
  async save(file: UploadedFile): Promise<{ path: string; bytes: number }> {
    if (!file?.buffer || file.size === 0) {
      throw new ApiError(400, 'UPLOADS_EMPTY_FILE', 'No file was uploaded.');
    }
    if (file.size > MAX_UPLOAD_BYTES) {
      throw new ApiError(413, 'UPLOADS_FILE_TOO_LARGE', 'Each photo must stay under 10 MB.');
    }

    const extension =
      EXTENSION[file.mimetype?.toLowerCase() ?? ''] ?? safeExtension(file.originalname);
    const name = `${randomUUID()}${extension}`;

    await writeFile(join(this.directory, name), file.buffer);

    return { path: `${this.publicPrefix}/${name}`, bytes: file.size };
  }
}

function safeExtension(name: string): string {
  const extension = extname(name ?? '').toLowerCase();
  return /^\.[a-z0-9]{1,5}$/.test(extension) ? extension : '.jpg';
}
