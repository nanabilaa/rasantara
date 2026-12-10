<?php

namespace App\Http\Requests\FoodLog;

use Illuminate\Foundation\Http\FormRequest;

class StoreFoodLogRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'food_name' => [
                'required',
                'string',
                'max:255',
            ],
            'place_name' => [
                'nullable',
                'string',
                'max:255',
            ],
            'eaten_at' => [
                'required',
                'date',
            ],
            'rating' => [
                'required',
                'numeric',
                'min:1',
                'max:5',
            ],
            'review' => [
                'nullable',
                'string',
            ],
            'photo' => [
                'nullable',
                'image',
                'mimes:jpg,jpeg,png,webp',
                'max:5120',
            ],
            'visibility' => [
                'required',
                'in:public,private',
            ],
            'hashtags' => [
                'nullable',
                'array',
            ],
            'hashtags.*' => [
                'string',
                'max:50',
            ],
        ];
    }
}
