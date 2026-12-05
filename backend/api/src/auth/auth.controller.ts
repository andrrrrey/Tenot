import { Body, Controller, HttpCode, Post, Req } from '@nestjs/common';
import type { Request } from 'express';
import { AuthService } from './auth.service';
import { RegisterDto } from './dto.register';
import { PhoneRequestDto, PhoneVerifyDto } from './dto.phone';
import { clientDeviceId, clientIp } from './client-context';
import { OtpService } from './otp/otp.service';
import { Public } from './public.decorator';

@Controller('auth')
export class AuthController {
  constructor(private auth: AuthService, private otp: OtpService) {}

  @Public()
  @Post('register')
  register(@Body() dto: RegisterDto, @Req() req: Request) {
    return this.auth.register(dto, clientIp(req));
  }

  @Public()
  @Post('login')
  login(@Body() body: { email: string; password: string }, @Req() req: Request) {
    return this.auth.login(body.email, body.password, clientIp(req));
  }

  @Public()
  @Post('phone/request')
  @HttpCode(200)
  async requestPhoneCode(@Body() dto: PhoneRequestDto, @Req() req: Request) {
    // Номер из черного списка — SMS не отправляем
    await this.auth.assertPhoneNotBlocked(dto.phone);
    return this.otp.request(dto.phone, { ip: clientIp(req), deviceId: clientDeviceId(req, dto.deviceId) });
  }

  @Public()
  @Post('phone/verify')
  @HttpCode(200)
  async verifyPhoneCode(@Body() dto: PhoneVerifyDto, @Req() req: Request) {
    const phone = await this.otp.verify(dto.phone, dto.code);
    return this.auth.loginByPhone(phone, clientIp(req));
  }
}
