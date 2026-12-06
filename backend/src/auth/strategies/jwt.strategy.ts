import { Injectable, UnauthorizedException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { PassportStrategy } from '@nestjs/passport';
import { ExtractJwt, Strategy } from 'passport-jwt';
import { PrismaService } from '../../prisma/prisma.service';
import { AuthenticatedUser, JwtPayload } from '../interfaces/jwt-payload.interface';

@Injectable()
export class JwtStrategy extends PassportStrategy(Strategy, 'jwt') {
  constructor(
    configService: ConfigService,
    private readonly prisma: PrismaService,
  ) {
    const secret = configService.get<string>('JWT_SECRET');
    if (!secret) {
      throw new Error('JWT_SECRET environment variable is not set. Cannot start the application.');
    }
    super({
      jwtFromRequest: ExtractJwt.fromAuthHeaderAsBearerToken(),
      ignoreExpiration: false,
      secretOrKey: secret,
    });
  }

  async validate(payload: JwtPayload): Promise<AuthenticatedUser> {
    if (payload.tokenType === 'refresh') {
      throw new UnauthorizedException('Refresh token cannot be used for API access');
    }

    const user = await this.prisma.staffUser.findUnique({
      where: { id: payload.sub },
      select: {
        id: true,
        username: true,
        role: true,
        is_default: true,
        is_active: true,
      },
    });

    if (!user) {
      throw new UnauthorizedException('User no longer exists or session is invalid');
    }

    if (user.is_active === false) {
      throw new UnauthorizedException('User account is deactivated');
    }

    return {
      id: user.id,
      username: user.username,
      role: user.role,
      is_default: user.is_default,
    };
  }
}
