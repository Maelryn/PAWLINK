import { NestFactory } from '@nestjs/core';
import { NestExpressApplication } from '@nestjs/platform-express';
import { existsSync, mkdirSync } from 'node:fs';
import { resolve } from 'node:path';
import { AppModule } from './app.module';
import { configureApp } from './setup';
import { photosDirectory } from './uploads/local-storage.service';

async function bootstrap(): Promise<void> {
  const app = await NestFactory.create<NestExpressApplication>(AppModule);

  // Photos stored on this machine are served by the API itself, so the mobile
  // client can use them as plain http(s) URLs in POST /cases.
  const photos = photosDirectory();
  mkdirSync(photos, { recursive: true });
  app.useStaticAssets(photos, { prefix: '/photos', index: false, maxAge: '7d' });

  // The seeded rows reference the web mock photos as `/mock/…`; serving the
  // same folder here keeps the demo pictures visible on the phone too.
  const mockPhotos = resolve(__dirname, '../../web/public/mock');
  if (existsSync(mockPhotos)) {
    app.useStaticAssets(mockPhotos, { prefix: '/mock', index: false, maxAge: '1d' });
  }

  const origins = (process.env.CORS_ORIGINS ?? 'http://localhost:3000')
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean);
  app.enableCors({ origin: origins, credentials: true });

  // §3.1 + §3.2: cookies, validation, error envelope, Swagger — shared with tests via setup.ts
  configureApp(app);

  app.enableShutdownHooks();

  const port = Number(process.env.PORT ?? 4000);
  await app.listen(port, '0.0.0.0');
  // eslint-disable-next-line no-console
  console.log(`PawLink API → http://localhost:${port}  ·  Swagger → http://localhost:${port}/docs`);
}

void bootstrap();
