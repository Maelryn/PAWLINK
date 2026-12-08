import { Controller, HttpCode, HttpStatus, Post, Req, UploadedFile, UseInterceptors } from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import {
  ApiBearerAuth,
  ApiBody,
  ApiConsumes,
  ApiCreatedResponse,
  ApiOkResponse,
  ApiOperation,
  ApiTags,
} from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import type { Request } from 'express';
import { CurrentUser } from '../common/decorators/auth.decorators';
import type { CloudinarySignature } from './cloudinary';
import { LocalStorageService } from './local-storage.service';
import { MAX_UPLOAD_BYTES, UploadsService, type ProbeResult, type UploadedFile as UploadedPhoto } from './uploads.service';

/**
 * `/uploads` — everything that touches the raw bytes of a photo.
 *
 * Both routes need a bearer token: they are the trust pipeline's only source of
 * truth, so an anonymous caller must not be able to mint probes or signatures.
 */
@ApiTags('uploads')
@ApiBearerAuth()
@Controller('uploads')
export class UploadsController {
  constructor(
    private readonly uploads: UploadsService,
    private readonly storage: LocalStorageService,
  ) {}

  @Post('probe')
  @UseInterceptors(FileInterceptor('file', { limits: { fileSize: MAX_UPLOAD_BYTES, files: 1 } }))
  @HttpCode(HttpStatus.OK)
  @Throttle({ default: { limit: 60, ttl: 60_000 } })
  @ApiConsumes('multipart/form-data')
  @ApiBody({
    schema: {
      type: 'object',
      required: ['file'],
      properties: { file: { type: 'string', format: 'binary' } },
    },
  })
  @ApiOperation({
    summary: 'Read EXIF and a perceptual hash from an original photo',
    description:
      'The server reads `GPSLatitude`/`GPSLongitude`, `DateTimeOriginal`, the camera ' +
      'identity and a 64-bit dHash from the file **before** it is uploaded to Cloudinary, ' +
      'and returns an opaque `probeId`. `POST /cases` takes those ids, so `photoGps`, ' +
      '`photoFresh` and `duplicate` are computed from what the server saw rather than from ' +
      'anything the client claims. A photo with no EXIF is not an error: `exif` comes back ' +
      'empty and the checks that depend on it turn `null`.',
  })
  @ApiOkResponse({ description: '`{ probeId, exif, dHash }` — keep the probeId for POST /cases.' })
  async probe(
    @CurrentUser() user: { sub: string },
    @UploadedFile() file: UploadedPhoto,
  ): Promise<ProbeResult> {
    return this.uploads.probe(user.sub, file);
  }

  @Post('photo')
  @UseInterceptors(FileInterceptor('file', { limits: { fileSize: MAX_UPLOAD_BYTES, files: 1 } }))
  @HttpCode(HttpStatus.CREATED)
  @Throttle({ default: { limit: 60, ttl: 60_000 } })
  @ApiConsumes('multipart/form-data')
  @ApiBody({
    schema: {
      type: 'object',
      required: ['file'],
      properties: { file: { type: 'string', format: 'binary' } },
    },
  })
  @ApiOperation({
    summary: 'Store a case photo on this machine (no Cloudinary)',
    description:
      'The Cloudinary-free path: reads EXIF + dHash like `/uploads/probe`, writes the original ' +
      'bytes under `apps/Photos` (PHOTOS_DIR), and answers the URL the API serves it from. ' +
      'Pass `url` to `POST /cases` as one of `photos`, and `probeId` in `probeIds`.',
  })
  @ApiCreatedResponse({ description: '`{ probeId, exif, dHash, path, url, bytes }`.' })
  async storePhoto(
    @CurrentUser() user: { sub: string },
    @UploadedFile() file: UploadedPhoto,
    @Req() req: Request,
  ): Promise<ProbeResult & { path: string; url: string; bytes: number }> {
    const probe = await this.uploads.probe(user.sub, file);
    const stored = await this.storage.save(file);
    // The client reached us at this host (10.0.2.2 from the emulator, the LAN
    // address from a phone): reuse it so the URL works from where it was sent.
    const origin = `${req.protocol}://${req.get('host')}`;
    return { ...probe, path: stored.path, url: `${origin}${stored.path}`, bytes: stored.bytes };
  }

  @Post('signature')
  @HttpCode(HttpStatus.CREATED)
  @Throttle({ default: { limit: 30, ttl: 60_000 } })
  @ApiOperation({
    summary: 'Cloudinary signed-upload parameters',
    description:
      'Authorises one direct browser → Cloudinary upload into the caller\'s own folder. ' +
      'The API secret never leaves the server. Without Cloudinary credentials this answers ' +
      '501 `UPLOADS_NOT_CONFIGURED` — the demo runs with no upload account.',
  })
  @ApiCreatedResponse({ description: 'Signed params for one upload.' })
  signature(@CurrentUser() user: { sub: string }): CloudinarySignature {
    return this.uploads.signatureFor(user.sub);
  }
}
