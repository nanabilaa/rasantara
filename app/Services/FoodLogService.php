<?php

namespace App\Services;

use App\Models\FoodLog;
use App\Models\Hashtag;
use App\Models\User;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Throwable;

class FoodLogService
{
    public function create(User $user, array $data): FoodLog
    {
        $photo = $data['photo'] ?? null;
        $hashtags = $data['hashtags'] ?? [];
        unset($data['photo'], $data['hashtags']);

        if ($photo instanceof UploadedFile) {
            $data['photo_path'] = $photo->store(
                'food-logs',
                'local'
            );
        }

        try {
            $foodLog = $user->foodLogs()->create($data);
            $this->syncHashtags($foodLog, $hashtags, $data['review'] ?? null);

            return $foodLog;
        } catch (Throwable $exception) {
            if (! empty($data['photo_path'])) {
                Storage::disk('local')->delete(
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
        $hasHashtagsField = array_key_exists('hashtags', $data);
        $hashtags = $data['hashtags'] ?? [];
        unset($data['photo'], $data['hashtags']);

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

            if ($hasHashtagsField || array_key_exists('review', $data)) {
                $this->syncHashtags(
                    $foodLog,
                    $hasHashtagsField ? ($hashtags ?? []) : $foodLog->hashtags()->pluck('display_name')->all(),
                    $foodLog->review
                );
            }

            if ($newPhoto && $oldPhoto) {
                Storage::disk('local')->delete($oldPhoto);
            }

            return $foodLog->fresh();
        } catch (Throwable $exception) {
            if ($newPhoto) {
                Storage::disk('local')->delete($newPhoto);
            }

            throw $exception;
        }
    }

    protected function syncHashtags(FoodLog $foodLog, array $explicitTags, ?string $review): void
    {
        $collected = [];

        foreach ($explicitTags as $raw) {
            $clean = preg_replace('/[^A-Za-z0-9_]/', '', ltrim(trim((string) $raw), '#'));
            if ($clean !== '') {
                $collected[strtolower($clean)] = $clean;
            }
        }

        if ($review && preg_match_all('/#([A-Za-z0-9_]+)/', $review, $matches)) {
            foreach ($matches[1] as $tag) {
                $collected[strtolower($tag)] = $tag;
            }
        }

        $ids = [];
        foreach ($collected as $lower => $display) {
            $hashtag = Hashtag::firstOrCreate(
                ['name' => $lower],
                ['display_name' => $display]
            );
            $ids[] = $hashtag->id;
        }

        $foodLog->hashtags()->sync($ids);
    }

    public function delete(FoodLog $foodLog): void
    {
        $photo = $foodLog->photo_path;

        $foodLog->delete();

        if ($photo) {
            Storage::disk('local')->delete($photo);
        }
    }
}
