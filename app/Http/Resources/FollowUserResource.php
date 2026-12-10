<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class FollowUserResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'username' => $this->username,
            'bio' => $this->bio,
            'avatar_url' => $this->avatar_path
                ? url("/api/users/{$this->id}/avatar").'?v='.urlencode((string) ($this->updated_at?->timestamp ?? ''))
                : null,
        ];
    }
}
