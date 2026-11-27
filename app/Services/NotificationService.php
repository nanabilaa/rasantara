<?php

namespace App\Services;

use App\Models\User;
use App\Models\FoodLog;
use App\Notifications\ActivityNotification;

class NotificationService
{
    public function notifyFollow(User $follower, User $followed): void
    {
        $this->send(
            $followed,
            $follower,
            'follow',
            $follower->name . ' mulai mengikuti kamu.',
            'user',
            $follower->id
        );
    }

    public function notifyLike(User $liker, FoodLog $foodLog): void
    {
        $this->send(
            $foodLog->user,
            $liker,
            'like',
            $liker->name . ' menyukai jurnal kulinermu.',
            'food_log',
            $foodLog->id
        );
    }

    public function notifyComment(User $commenter, FoodLog $foodLog): void
    {
        $this->send(
            $foodLog->user,
            $commenter,
            'comment',
            $commenter->name . ' mengomentari jurnal kulinermu.',
            'food_log',
            $foodLog->id
        );
    }

    private function send(
        User $recipient,
        User $actor,
        string $activity,
        string $message,
        ?string $targetType = null,
        ?int $targetId = null
    ): void {
        if ($recipient->is($actor)) {
            return;
        }

        $recipient->notify(
            new ActivityNotification(
                actor: $actor,
                activity: $activity,
                message: $message,
                targetType: $targetType,
                targetId: $targetId
            )
        );
    }
}


