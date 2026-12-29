<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Remove only rows explicitly marked as module-generated samples.
        DB::table('payments')->where('is_demo', true)->delete();

        // The old local sample mapping is removed only when it has no remaining payments.
        DB::table('payment_customer_links')
            ->where('source', 'demo')
            ->whereNotIn('id', DB::table('payments')->select('payment_customer_link_id'))
            ->delete();

        Schema::table('payments', function (Blueprint $table) {
            $table->dropColumn('is_demo');
        });
    }

    public function down(): void
    {
        Schema::table('payments', function (Blueprint $table) {
            $table->boolean('is_demo')->default(false);
        });
    }
};
