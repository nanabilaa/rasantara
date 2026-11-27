<?php


namespace App\Notifications;

use App\Models\User;
use Illuminate\Bus\Queueable;
use Illuminate\Notifications\Notification;

class ActivityNotification extends Notification
{
    use Queueable;

    public function __construct(
        public User $actor,
        public string $activity,
        public string $message,
        public ?string $targetType = null,
        public ?int $targetId = null,
    ) {}

    public function via(object $notifiable): array
    {
        return ['database'];
    }

    public function toDatabase(object $notifiable): array
    {
        return [
            'actor_id' => $this->actor->id,
            'actor_name' => $this->actor->name,
            'actor_username' => $this->actor->username,
            'activity' => $this->activity,
            'message' => $this->message,
            'target_type' => $this->targetType,
            'target_id' => $this->targetId,
        ];
    }
}


