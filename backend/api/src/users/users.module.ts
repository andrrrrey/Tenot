import { Module } from '@nestjs/common';
import { UsersService } from './users.service';
import { UsersController } from './users.controller';
import { LegalService } from './legal/legal.service';

@Module({
  providers: [UsersService, LegalService],
  exports: [LegalService],
  controllers: [UsersController],
})
export class UsersModule {}
