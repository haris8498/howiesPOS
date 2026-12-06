export interface JwtPayload {
  sub: string;
  username: string;
  role: string;
  tokenType?: 'access' | 'refresh';
}

export interface AuthenticatedUser {
  id: string;
  username: string;
  role: string;
  is_default: boolean;
}

export interface AuthLoginData {
  accessToken: string;
  refreshToken?: string;
  user: AuthenticatedUser;
}
