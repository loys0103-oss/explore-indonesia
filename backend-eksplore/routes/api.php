<?php

use App\Http\Controllers\Api\AktivitasController;
use App\Http\Controllers\Api\DestinasiController;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

// Destinasi: GET /api/destinasi, POST /api/destinasi,
// GET/PUT/PATCH/DELETE /api/destinasi/{destinasi}
Route::apiResource('destinasi', DestinasiController::class)
    ->parameters(['destinasi' => 'destinasi']);

// Aktivitas: GET /api/aktivitas, POST /api/aktivitas,
// GET/PUT/PATCH/DELETE /api/aktivitas/{aktivitas}
Route::apiResource('aktivitas', AktivitasController::class)
    ->parameters(['aktivitas' => 'aktivitas']);

Route::get('/user', function (Request $request) {
    return $request->user();
})->middleware('auth:sanctum');
