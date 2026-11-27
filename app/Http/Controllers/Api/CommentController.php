<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Comment;
use App\Models\FoodLog;
use App\Services\CommentService;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;

class CommentController extends Controller
{
    public function __construct(
        protected CommentService $commentService
    ) {}

    // GET comments
    public function index(FoodLog $foodLog)
    {
        if (
            $foodLog->visibility === 'private'
            && $foodLog->user_id !== auth()->id()
        ) {
            abort(404);
        }

        $comments = $foodLog->comments()
            ->with('user:id,name,username')
            ->latest()
            ->paginate(20);

        return response()->json($comments);
    }

    // POST comment
    public function store(
        Request $request,
        FoodLog $foodLog
    ): JsonResponse {
        $validated = $request->validate([
            'content' => 'required|string|max:2000',
        ]);

        $comment = $this->commentService->create(
            $request->user(),
            $foodLog,
            $validated['content']
        );

        return response()->json([
            'message' => 'Komentar berhasil ditambahkan.',
            'data' => $comment->load('user:id,name,username'),
        ], 201);
    }

    // PUT comment
    public function update(
        Request $request,
        Comment $comment
    ): JsonResponse {
        $validated = $request->validate([
            'content' => 'required|string|max:2000',
        ]);

        $updated = $this->commentService->update(
            $request->user(),
            $comment,
            $validated['content']
        );

        return response()->json([
            'message' => 'Komentar berhasil diperbarui.',
            'data' => $updated->load('user:id,name,username'),
        ]);
    }

    // DELETE comment
    public function destroy(
        Request $request,
        Comment $comment
    ): JsonResponse {
        $this->commentService->delete(
            $request->user(),
            $comment
        );

        return response()->json([
            'message' => 'Komentar berhasil dihapus.',
        ]);
    }
}
