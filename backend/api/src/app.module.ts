import { Module } from '@nestjs/common';
import { APP_GUARD } from '@nestjs/core';
import { ConfigModule } from '@nestjs/config';
import { PrismaModule } from './prisma/prisma.module';
import { AuthModule } from './auth/auth.module';
import { JwtAuthGuard } from './auth/jwt-auth.guard';
import { RolesGuard } from './auth/roles.guard';
import { CategoriesModule } from './categories/categories.module';
import { ListingsModule } from './listings/listings.module';
import { ChatModule } from './chat/chat.module';
import { FavoritesModule } from './favorites/favorites.module';
import { AdminModule } from './admin/admin.module';
import { UsersModule } from './users/users.module';
import { CitiesModule } from './cities/cities.module';
import { CarMakesModule } from './car-makes/car-makes.module';
import { ReviewsModule } from './reviews/reviews.module';
import { SettingsModule } from './settings/settings.module';
import { TranslationModule } from './translation/translation.module';
import { AntiscrapeModule } from './antiscrape/antiscrape.module';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true }),
    PrismaModule,
    SettingsModule,
    AntiscrapeModule,
    TranslationModule,
    AuthModule,
    CategoriesModule,
    ListingsModule,
    ChatModule,
    FavoritesModule,
    AdminModule,
    UsersModule,
    CitiesModule,
    CarMakesModule,
    ReviewsModule,
  ],
  providers: [
    { provide: APP_GUARD, useClass: JwtAuthGuard },
    { provide: APP_GUARD, useClass: RolesGuard },
  ],
})
export class AppModule {}
