import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Inject,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
  Req,
  Res,
} from "@nestjs/common";
import {
  ApiBearerAuth,
  ApiOkResponse,
  ApiOperation,
  ApiProduces,
  ApiTags,
} from "@nestjs/swagger";
import type { FastifyReply } from "fastify";
import type { AuthenticatedRequest } from "../../../platform/http/client-context.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import { ChatService } from "../application/chat.service.js";
import {
  ChatIdResponse,
  ChatMessagesResponse,
  ChatOkResponse,
  ChatPageQuery,
  ChatPreferencesRequest,
  ChatPreferencesResponse,
  ChatReceiptRequest,
  ChatRequestsResponse,
  InboxResponse,
  OpenChatRequest,
  OpenChatResponse,
  SendTextRequest,
  SendTextResponse,
  ThreadUpdatedResponse,
  UpdateThreadRequest,
} from "./dto/chat.dto.js";

@ApiTags("chat")
@ApiBearerAuth()
@Controller("chats")
export class ChatController {
  constructor(@Inject(ChatService) private readonly chats: ChatService) {}
  @Get()
  @ApiOperation({ operationId: "chatsList" })
  @ApiOkResponse({ type: InboxResponse })
  list(@Req() r: AuthenticatedRequest, @Query() q: ChatPageQuery) {
    return this.chats.list(r.principal.user, q.q, q.cursor);
  }
  @Post()
  @HttpCode(200)
  @ApiOperation({ operationId: "chatsOpen" })
  @ApiOkResponse({ type: OpenChatResponse })
  open(@Req() r: AuthenticatedRequest, @Body() b: OpenChatRequest) {
    return this.chats.open(r.principal.user, b.host_id.toLowerCase());
  }
  @Get("peer/:id")
  @ApiOperation({ operationId: "chatWithPeer" })
  @ApiOkResponse({ type: ChatIdResponse })
  peer(@Req() r: AuthenticatedRequest, @Param("id", ParseUUIDPipe) id: string) {
    return this.chats.withPeer(r.principal.user, id.toLowerCase());
  }
  @Get(":id/peer-photo")
  @ApiOperation({
    operationId: "chatGetPeerPhoto",
    summary: "Selected approved avatar of this conversation's peer",
  })
  @ApiProduces("image/webp")
  @ApiOkResponse({ schema: { type: "string", format: "binary" } })
  async peerPhoto(
    @Req() r: AuthenticatedRequest,
    @Param("id", ParseUUIDPipe) id: string,
    @Res() reply: FastifyReply,
  ) {
    const bytes = await this.chats.peerPhoto(
      r.principal.user,
      id.toLowerCase(),
    );
    return reply
      .header("Cache-Control", "private, no-store")
      .header("Content-Type", "image/webp")
      .header("X-Content-Type-Options", "nosniff")
      .send(bytes);
  }
  @Get(":id/messages")
  @ApiOperation({ operationId: "chatMessagesList" })
  @ApiOkResponse({ type: ChatMessagesResponse })
  messages(
    @Req() r: AuthenticatedRequest,
    @Param("id", ParseUUIDPipe) id: string,
    @Query() q: ChatPageQuery,
  ) {
    return this.chats.messages(r.principal.user, id.toLowerCase(), q.cursor);
  }
  @Post(":id/messages")
  @HttpCode(200)
  @ApiOperation({ operationId: "chatMessagesSend" })
  @ApiOkResponse({ type: SendTextResponse })
  send(
    @Req() r: AuthenticatedRequest,
    @Param("id", ParseUUIDPipe) id: string,
    @Body() b: SendTextRequest,
  ) {
    return this.chats.send(
      r.principal.user,
      id.toLowerCase(),
      b.client_msg_id.toLowerCase(),
      b.text,
      b.pricing_version,
    );
  }
  @Patch(":id")
  @ApiOperation({ operationId: "chatUpdate" })
  @ApiOkResponse({ type: ThreadUpdatedResponse })
  update(
    @Req() r: AuthenticatedRequest,
    @Param("id", ParseUUIDPipe) id: string,
    @Body() b: UpdateThreadRequest,
  ) {
    if (b.mute === undefined && b.clear !== true)
      throw new ApiError("VALIDATION_FAILED", 422);
    return this.chats.update(r.principal.user, id.toLowerCase(), b);
  }
  @Delete(":id")
  @ApiOperation({ operationId: "chatDelete" })
  @ApiOkResponse({ type: ThreadUpdatedResponse })
  remove(
    @Req() r: AuthenticatedRequest,
    @Param("id", ParseUUIDPipe) id: string,
  ) {
    return this.chats.update(r.principal.user, id.toLowerCase(), {}, true);
  }
  @Post(":id/read")
  @HttpCode(200)
  @ApiOperation({ operationId: "chatRead" })
  @ApiOkResponse({ type: ChatOkResponse })
  read(
    @Req() r: AuthenticatedRequest,
    @Param("id", ParseUUIDPipe) id: string,
    @Body() b: ChatReceiptRequest,
  ) {
    return this.chats.acknowledge(
      r.principal.user,
      id.toLowerCase(),
      b.up_to_message_id.toLowerCase(),
      true,
    );
  }
  @Post(":id/delivered")
  @HttpCode(200)
  @ApiOperation({ operationId: "chatDelivered" })
  @ApiOkResponse({ type: ChatOkResponse })
  delivered(
    @Req() r: AuthenticatedRequest,
    @Param("id", ParseUUIDPipe) id: string,
    @Body() b: ChatReceiptRequest,
  ) {
    return this.chats.acknowledge(
      r.principal.user,
      id.toLowerCase(),
      b.up_to_message_id.toLowerCase(),
      false,
    );
  }
}
@ApiTags("chat")
@ApiBearerAuth()
@Controller("host/chat-requests")
export class ChatRequestsController {
  constructor(@Inject(ChatService) private readonly chats: ChatService) {}
  @Get()
  @ApiOperation({ operationId: "chatRequestsList" })
  @ApiOkResponse({ type: ChatRequestsResponse })
  list(@Req() r: AuthenticatedRequest, @Query() q: ChatPageQuery) {
    return this.chats.requests(r.principal.user, q.cursor);
  }
  @Post(":id/accept")
  @HttpCode(200)
  @ApiOperation({ operationId: "chatRequestAccept" })
  @ApiOkResponse({ type: ChatIdResponse })
  accept(
    @Req() r: AuthenticatedRequest,
    @Param("id", ParseUUIDPipe) id: string,
  ) {
    return this.chats.answer(r.principal.user, id.toLowerCase(), true);
  }
  @Post(":id/decline")
  @HttpCode(200)
  @ApiOperation({ operationId: "chatRequestDecline" })
  @ApiOkResponse({ type: ChatIdResponse })
  decline(
    @Req() r: AuthenticatedRequest,
    @Param("id", ParseUUIDPipe) id: string,
  ) {
    return this.chats.answer(r.principal.user, id.toLowerCase(), false);
  }
}
@ApiTags("chat")
@ApiBearerAuth()
@Controller("host/chat-preferences")
export class ChatPreferencesController {
  constructor(@Inject(ChatService) private readonly chats: ChatService) {}
  @Get()
  @ApiOperation({ operationId: "chatPreferencesGet" })
  @ApiOkResponse({ type: ChatPreferencesResponse })
  get(@Req() r: AuthenticatedRequest) {
    return this.chats.preferences(r.principal.user);
  }
  @Patch()
  @ApiOperation({ operationId: "chatPreferencesUpdate" })
  @ApiOkResponse({ type: ChatPreferencesResponse })
  update(@Req() r: AuthenticatedRequest, @Body() b: ChatPreferencesRequest) {
    return this.chats.preferences(r.principal.user, b.accept_new_requests);
  }
}
