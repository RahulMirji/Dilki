import { Injectable } from '@nestjs/common';
@Injectable()
export class GetLivenessUseCase {
  execute() {
    return { status: 'ok' };
  }
}
