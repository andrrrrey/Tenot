import { Body, Controller, Get, Param, Patch, Query, Req } from '@nestjs/common';
import { ReviewStatus } from '@prisma/client';
import { AdminService } from './admin.service';
import { Roles } from '../auth/roles.decorator';

@Controller('admin')
@Roles('ADMIN')
export class AdminController {
  constructor(private service: AdminService) {}

  @Get('users')
  users(@Query('status') status?: string) {
    return this.service.getUsers(status);
  }

  @Patch('users/:id/block')
  blockUser(@Param('id') id: string, @Body('reason') reason: string, @Req() req: any) {
    return this.service.blockUser(+id, reason, req.user.userId);
  }

  @Patch('users/:id/unblock')
  unblockUser(@Param('id') id: string) {
    return this.service.unblockUser(+id);
  }

  @Patch('users/:id/flags')
  setUserFlags(@Param('id') id: string, @Body() body: { isPartner?: boolean; isVerifiedSeller?: boolean }) {
    return this.service.setUserFlags(+id, body ?? {});
  }

  @Get('users/:id/legal')
  userLegal(@Param('id') id: string) {
    return this.service.getUserLegal(+id);
  }

  @Patch('users/:id/role')
  setRole(@Param('id') id: string, @Body('role') role: 'USER' | 'ADMIN') {
    return this.service.setUserRole(+id, role);
  }

  @Get('listings')
  listings(
    @Query('search') search?: string,
    @Query('categoryId') categoryId?: string,
    @Query('userId') userId?: string,
    @Query('isActive') isActive?: string,
  ) {
    return this.service.getListings({
      search: search || undefined,
      categoryId: categoryId ? Number(categoryId) : undefined,
      userId: userId ? Number(userId) : undefined,
      isActive: isActive === 'true' ? true : isActive === 'false' ? false : undefined,
    });
  }

  @Patch('listings/:id/toggle')
  toggleListing(@Param('id') id: string, @Body('isActive') isActive: boolean) {
    return this.service.toggleListing(+id, isActive);
  }

  @Patch('listings/bulk-owner')
  bulkChangeOwner(@Body() body: { listingIds: number[]; userId: number }) {
    return this.service.bulkChangeOwner(body.listingIds, Number(body.userId));
  }

  @Patch('listings/:id/owner')
  changeOwner(@Param('id') id: string, @Body('userId') userId: number) {
    return this.service.changeListingOwner(+id, Number(userId));
  }

  @Get('stats')
  stats() {
    return this.service.getStats();
  }

  @Get('reviews')
  reviews(@Query('status') status?: string) {
    const validStatus = status && ['PENDING', 'APPROVED', 'REJECTED'].includes(status)
      ? (status as ReviewStatus)
      : undefined;
    return this.service.getReviews(validStatus);
  }

  @Patch('reviews/:id/approve')
  approveReview(@Param('id') id: string) {
    return this.service.approveReview(+id);
  }

  @Patch('reviews/:id/reject')
  rejectReview(@Param('id') id: string) {
    return this.service.rejectReview(+id);
  }
}
