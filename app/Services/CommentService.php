<?php

namespace App\Services;

use App\Models\Comment;
use App\Models\FoodLog;
use App\Models\User;

class CommentService
{
    public function __construct(
        protected NotificationService $notificationService
    ) {}

    public function create(
        User $user,
        FoodLog $foodLog,
        string $content
    ): Comment {
        if (
            $foodLog->visibility === 'private'
            && $foodLog->user_id !== $user->id
        ) {
            abort(404);
        }

        $comment = $foodLog->comments()->create([
            'user_id' => $user->id,
            'content' => $content,
        ]);

        $this->notificationService->notifyComment(
            $user,
            $foodLog
        );

        return $comment;
    }

    public function update(
        User $user,
        Comment $comment,
        string $content
    ): Comment {
        if ($comment->user_id !== $user->id) {
            abort(403);
        }

        $comment->update([
            'content' => $content,
        ]);

        return $comment->fresh();
    }

    public function delete(
        User $user,
        Comment $comment
    ): void {
        if ($comment->user_id !== $user->id) {
            abort(403);
        }

        $comment->delete();
    }
}
