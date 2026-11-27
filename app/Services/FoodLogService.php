<?php

namespace App\Services;

use App\Models\FoodLog;
use App\Models\User;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Throwable;

class FoodLogService
{
    public function create(User $user, array $data): FoodLog
    {
        $photo = $data['photo'] ?? null;
        unset($data['photo']);

        if ($photo instanceof UploadedFile) {
            $data['photo_path'] = $photo->store(
                'food-logs',
                'local'
            );
        }

        try {
            return $user->foodLogs()->create($data);
        } catch (Throwable $exception) {
            if (! empty($data['photo_path'])) {
                Storage::disk('public')->delete(
                    $data['photo_path']
                );
            }

            throw $exception;
        }
    }

    public function update(
        FoodLog $foodLog,
        array $data
    ): FoodLog {
        $photo = $data['photo'] ?? null;
        unset($data['photo']);

        $oldPhoto = $foodLog->photo_path;
        $newPhoto = null;

        if ($photo instanceof UploadedFile) {
            $newPhoto = $photo->store(
                'food-logs',
                'local'
            );

            $data['photo_path'] = $newPhoto;
        }

        try {
            $foodLog->update($data);

            if ($newPhoto && $oldPhoto) {
                Storage::disk('public')->delete($oldPhoto);
            }

            return $foodLog->fresh();
        } catch (Throwable $exception) {
            if ($newPhoto) {
                Storage::disk('public')->delete($newPhoto);
            }

            throw $exception;
        }
    }

    public function delete(FoodLog $foodLog): void
    {
        $photo = $foodLog->photo_path;

        $foodLog->delete();

        if ($photo) {
            Storage::disk('public')->delete($photo);
        }
    }
}
