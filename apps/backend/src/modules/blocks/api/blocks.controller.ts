import { Body, Controller, Delete, Get, HttpCode, Inject, Param, ParseUUIDPipe, Post, Query, Req } from '@nestjs/common';
import { ApiBearerAuth, ApiNoContentResponse, ApiOkResponse, ApiOperation, ApiParam, ApiTags } from '@nestjs/swagger';
import { ApiError } from '../../../platform/http/api-exception.filter.js';
import type { AuthenticatedRequest } from '../../../platform/http/client-context.js';
import { BlocksService } from '../application/blocks.service.js';
import { BlockUserRequest } from './dto/block-user.request.js';
import { BlockUserResponse } from './dto/block-user.response.js';
import { ListBlocksRequest } from './dto/list-blocks.request.js';
import { ListBlocksResponse } from './dto/list-blocks.response.js';

const uuid = new ParseUUIDPipe({ exceptionFactory: () => new ApiError('VALIDATION_FAILED', 422) });

@ApiTags('blocks')
@ApiBearerAuth()
@Controller('blocks')
export class BlocksController {
  constructor(@Inject(BlocksService) private readonly blocks: BlocksService) {}

  @Post()
  @HttpCode(200)
  @ApiOperation({
    operationId: 'blocksCreate',
    description: 'Block an account. Repeating it is a success and keeps the original time. No report or reason is needed.',
  })
  @ApiOkResponse({ type: BlockUserResponse })
  create(@Body() body: BlockUserRequest, @Req() request: AuthenticatedRequest): Promise<BlockUserResponse> {
    return this.blocks.block(request.principal.user, body.user_id.toLowerCase());
  }

  @Get()
  @ApiOperation({ operationId: 'blocksList', description: 'The accounts the caller blocked, newest first.' })
  @ApiOkResponse({ type: ListBlocksResponse })
  list(@Query() query: ListBlocksRequest, @Req() request: AuthenticatedRequest): Promise<ListBlocksResponse> {
    return this.blocks.list(request.principal.user, query.cursor);
  }

  @Delete(':userId')
  @HttpCode(204)
  @ApiOperation({ operationId: 'blocksDelete', description: 'Lift a block. Lifting one that does not exist is a success.' })
  @ApiParam({ name: 'userId', type: String, format: 'uuid' })
  @ApiNoContentResponse()
  async remove(@Param('userId', uuid) userId: string, @Req() request: AuthenticatedRequest): Promise<void> {
    await this.blocks.unblock(request.principal.user, userId.toLowerCase());
  }
}
