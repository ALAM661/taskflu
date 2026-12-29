<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('payment_customer_links', function (Blueprint $table) {
            $table->dropUnique('payment_customer_links_crm_customer_reference_unique');
            $table->string('crm_environment', 12)->nullable()->after('crm_customer_reference');
            $table->unique(
                ['crm_environment', 'crm_customer_reference'],
                'payment_customer_links_crm_identity_unique',
            );
        });
    }

    public function down(): void
    {
        Schema::table('payment_customer_links', function (Blueprint $table) {
            $table->dropUnique('payment_customer_links_crm_identity_unique');
            $table->dropColumn('crm_environment');
            $table->unique('crm_customer_reference');
        });
    }
};
