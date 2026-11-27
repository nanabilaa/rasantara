<?php


namespace Tests\Feature;

use App\Models\User;
use App\Notifications\ActivityNotification;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class NotificationTest extends TestCase
{
    use RefreshDatabase;

    public function test_user_can_view_their_notifications(): void
    {
        $user = User::factory()->create();

        $user->notify(new ActivityNotification(
            actor: User::factory()->create(),
            activity: 'follow',
            message: 'Mulai mengikuti kamu.'
        ));

        $this->actingAs($user, 'sanctum')
            ->getJson('/api/notifications')
            ->assertOk()
            ->assertJsonCount(1, 'data');
    }

    public function test_user_can_view_unread_count(): void
    {
        $user = User::factory()->create();

        $user->notify(new ActivityNotification(
            actor: User::factory()->create(),
            activity: 'follow',
            message: 'Mulai mengikuti kamu.'
        ));

        $this->actingAs($user, 'sanctum')
            ->getJson('/api/notifications/unread-count')
            ->assertOk()
            ->assertJson(['unread_count' => 1]);
    }

    public function test_user_can_mark_notification_as_read(): void
    {
        $user = User::factory()->create();

        $user->notify(new ActivityNotification(
            actor: User::factory()->create(),
            activity: 'follow',
            message: 'Mulai mengikuti kamu.'
        ));

        $notification = $user->notifications()->first();

        $this->actingAs($user, 'sanctum')
            ->patchJson("/api/notifications/{$notification->id}/read")
            ->assertOk();

        $this->assertNotNull($notification->fresh()->read_at);
    }

    public function test_user_can_mark_all_notifications_as_read(): void
    {
        $user = User::factory()->create();

        foreach (range(1, 3) as $i) {
            $user->notify(new ActivityNotification(
                actor: User::factory()->create(),
                activity: 'follow',
                message: 'Notifikasi ' . $i
            ));
        }

        $this->actingAs($user, 'sanctum')
            ->patchJson('/api/notifications/read-all')
            ->assertOk();

        $this->assertEquals(
            0,
            $user->unreadNotifications()->count()
        );
    }

    public function test_user_can_delete_their_notification(): void
    {
        $user = User::factory()->create();

        $user->notify(new ActivityNotification(
            actor: User::factory()->create(),
            activity: 'follow',
            message: 'Mulai mengikuti kamu.'
        ));

        $notification = $user->notifications()->first();

        $this->actingAs($user, 'sanctum')
            ->deleteJson("/api/notifications/{$notification->id}")
            ->assertOk();

        $this->assertDatabaseMissing('notifications', [
            'id' => $notification->id,
        ]);
    }

    public function test_user_cannot_access_another_users_notification(): void
    {
        $owner = User::factory()->create();
        $otherUser = User::factory()->create();

        $owner->notify(new ActivityNotification(
            actor: $otherUser,
            activity: 'follow',
            message: 'Mulai mengikuti kamu.'
        ));

        $notification = $owner->notifications()->first();

        $this->actingAs($otherUser, 'sanctum')
            ->patchJson("/api/notifications/{$notification->id}/read")
            ->assertNotFound();

        $this->actingAs($otherUser, 'sanctum')
            ->deleteJson("/api/notifications/{$notification->id}")
            ->assertNotFound();

        $this->assertNull($notification->fresh()->read_at);
    }

    public function test_notification_routes_require_authentication(): void
    {
        $this->getJson('/api/notifications')
            ->assertUnauthorized();

        $this->getJson('/api/notifications/unread-count')
            ->assertUnauthorized();

        $this->patchJson('/api/notifications/read-all')
            ->assertUnauthorized();
    }
}
