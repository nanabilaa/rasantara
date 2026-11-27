<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Validation\ValidationException;

class FollowService
{
    public function __construct(
        protected NotificationService $notificationService
    ) {}

    public function follow(User $follower, User $followed): bool
    {
        if ($follower->id === $followed->id) {
            throw ValidationException::withMessages([
                'user' => ['Pengguna tidak dapat mengikuti dirinya sendiri.'],
            ]);
        }

        $result = $follower->following()
            ->syncWithoutDetaching([$followed->id]);

        $created = count($result['attached']) > 0;

        if ($created) {
            $this->notificationService->notifyFollow(
                $follower,
                $followed
            );
        }

        return $created;
    }

    public function unfollow(User $follower, User $followed): bool
    {
        return $follower->following()
            ->detach($followed->id) > 0;
    }
}
